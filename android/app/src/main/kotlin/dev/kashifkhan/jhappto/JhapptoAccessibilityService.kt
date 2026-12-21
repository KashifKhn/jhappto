package dev.kashifkhan.jhappto

import android.accessibilityservice.AccessibilityService
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import org.json.JSONArray

class JhapptoAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "JhapptoWatchdog"

        const val DEBOUNCE_MS = 2_000L
        private const val HEARTBEAT_MS = 30_000L
        private const val LAUNCH_GRACE_MS = 1_000L
        private const val ESCAPE_GRACE_MS = 1_200L

        const val EXTRA_PACKAGE_NAME = "target_package_name"
        const val EXTRA_APP_NAME = "target_app_name"

        private const val GUARD_CHANNEL_ID = "jhappto_guard"
        private const val GUARD_NOTIFICATION_ID = 7202
        private const val GUARD_TITLE = "jhappto is protecting you"
        private const val GUARD_TEXT = "Watching your guarded apps in the background"
    }

    private lateinit var prefs: SharedPreferences
    private var overlay: WarningOverlay? = null
    private var overlayShownAt = 0L
    private var suppressPackage = ""
    private var suppressUntil = 0L
    private var lastInterceptedPackage = ""
    private var lastInterceptTimestamp = 0L

    private val homePackages: Set<String> by lazy {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        packageManager.queryIntentActivities(intent, 0)
            .mapNotNull { it.activityInfo?.packageName }
            .toSet()
    }

    private val handler = Handler(Looper.getMainLooper())
    private val heartbeat = object : Runnable {
        override fun run() {
            Prefs.heartbeat(applicationContext)
            handler.postDelayed(this, HEARTBEAT_MS)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        prefs = Prefs.get(applicationContext)
        startGuardForeground()
        Prefs.heartbeat(applicationContext)
        handler.removeCallbacks(heartbeat)
        handler.postDelayed(heartbeat, HEARTBEAT_MS)
        Logs.d(TAG, "watchdog connected")
    }

    /**
     * Promotes the watchdog to a low-importance foreground service so Android
     * and OEM battery managers keep the process alive after jhappto is swiped
     * out of recents. The guarded-app list is read from prefs on every event,
     * so interception keeps working while the UI is closed.
     */
    private fun startGuardForeground() {
        try {
            val manager = getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    GUARD_CHANNEL_ID,
                    "Background protection",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Keeps jhappto watching guarded apps while the app is closed."
                }
                manager.createNotificationChannel(channel)
            }

            val open = PendingIntent.getActivity(
                this,
                2,
                Intent(this, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, GUARD_CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }

            val notification = builder
                .setSmallIcon(R.drawable.ic_stat_guard)
                .setContentTitle(GUARD_TITLE)
                .setContentText(GUARD_TEXT)
                .setColor(0xFFE84B2B.toInt())
                .setOngoing(true)
                .setShowWhen(false)
                .setContentIntent(open)
                .build()

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    GUARD_NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
                )
            } else {
                startForeground(GUARD_NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            Logs.w(TAG, "Could not start guard foreground: ${e.message}")
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val pkg = event.packageName?.toString() ?: return
        if (pkg == applicationContext.packageName) return

        val now = System.currentTimeMillis()

        // Home, Recents or another app must always escape the overlay.
        val activeOverlay = overlay
        if (activeOverlay != null) {
            if (activeOverlay.isReleased) {
                overlay = null
                overlayShownAt = 0L
            } else if (pkg != activeOverlay.guardedPackage) {
                // Launching a target from the home screen emits a launcher
                // window event shortly after the target event. Do not let that
                // transition tear down the warning we just showed.
                if (pkg in homePackages && now - overlayShownAt < LAUNCH_GRACE_MS) {
                    Logs.d(TAG, "Ignoring home transition event for $pkg")
                    return
                }
                Logs.d(TAG, "Leaving warning overlay for $pkg")
                // A paused target app can emit a trailing window event right
                // after escape; do not let it re-open the warning immediately.
                suppressPackage = activeOverlay.guardedPackage
                suppressUntil = now + ESCAPE_GRACE_MS
                activeOverlay.release()
                overlay = null
                overlayShownAt = 0L
                lastInterceptedPackage = ""
                lastInterceptTimestamp = 0L
            } else {
                return
            }
        }

        if (pkg == suppressPackage && now < suppressUntil) {
            Logs.d(TAG, "Suppressing post-escape event for $pkg")
            return
        }

        if (WarningVisibilityGuard.isBlocking(now)) {
            Logs.d(TAG, "Warning already showing; ignoring $pkg")
            return
        }
        if (pkg == lastInterceptedPackage && (now - lastInterceptTimestamp) < DEBOUNCE_MS) return

        if (!isTargetPackage(pkg)) return

        // Never intercept before the user has accepted the standalone
        // Accessibility disclosure, even if permissions were granted manually.
        if (!prefs.getBoolean(Prefs.DISCLOSURE_ACCEPTED, false)) {
            Logs.w(TAG, "Disclosure not accepted - refusing to intercept $pkg")
            return
        }

        if (isInCooldown()) {
            Logs.d(TAG, "Cooldown active, passing $pkg")
            return
        }

        // An AccessibilityService is not itself exempt from background-activity-launch
        // restrictions; SYSTEM_ALERT_WINDOW is what grants the exemption.
        if (!Settings.canDrawOverlays(applicationContext)) {
            Logs.w(TAG, "Overlay permission missing - launch would be blocked. Skipping $pkg")
            return
        }

        if (!showWarning(pkg)) {
            // Do not count an intercept we could not show; otherwise the user's
            // stats inflate while nothing happens on screen.
            Logs.w(TAG, "Warning overlay failed for $pkg")
            return
        }

        Logs.d(TAG, "Intercepting: $pkg")
        lastInterceptedPackage = pkg
        lastInterceptTimestamp = now
        overlayShownAt = now
        suppressPackage = ""
        suppressUntil = 0L
        Prefs.appendIntercept(applicationContext, now)
    }

    private fun isTargetPackage(pkg: String): Boolean {
        val raw = prefs.getString(Prefs.TARGET_PACKAGES, null) ?: return false
        return try {
            val arr = JSONArray(raw)
            (0 until arr.length()).any { arr.getString(it) == pkg }
        } catch (_: Exception) {
            false
        }
    }

    private fun isInCooldown(): Boolean {
        val until = prefs.getLong(Prefs.COOLDOWN_UNTIL, 0L)
        return System.currentTimeMillis() < until
    }

    private fun showWarning(pkg: String): Boolean {
        overlay?.release()
        overlay = null
        val appName = resolveAppName(pkg)
        return try {
            val warning = WarningOverlay(this, pkg, appName)
            if (!warning.show()) {
                warning.release()
                false
            } else {
                overlay = warning
                true
            }
        } catch (e: Exception) {
            Logs.w(TAG, "Could not show warning overlay: ${e.message}")
            false
        }
    }

    private fun resolveAppName(pkg: String): String {
        Prefs.customAppName(applicationContext, pkg)?.let { return it }
        return try {
            val pm = applicationContext.packageManager
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (_: Exception) {
            pkg
        }
    }

    override fun onInterrupt() {
        Logs.d(TAG, "Watchdog interrupted")
        overlay?.release()
        overlay = null
        overlayShownAt = 0L
    }

    override fun onDestroy() {
        handler.removeCallbacks(heartbeat)
        overlay?.release()
        overlay = null
        overlayShownAt = 0L
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }
}
