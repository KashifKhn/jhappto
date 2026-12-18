package dev.kashifkhan.jhappto

import android.accessibilityservice.AccessibilityService
import android.content.SharedPreferences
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

        const val EXTRA_PACKAGE_NAME = "target_package_name"
        const val EXTRA_APP_NAME = "target_app_name"
    }

    private lateinit var prefs: SharedPreferences
    private var overlay: WarningOverlay? = null
    private var lastInterceptedPackage = ""
    private var lastInterceptTimestamp = 0L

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
        Prefs.heartbeat(applicationContext)
        handler.removeCallbacks(heartbeat)
        handler.postDelayed(heartbeat, HEARTBEAT_MS)
        Logs.d(TAG, "watchdog connected")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val pkg = event.packageName?.toString() ?: return
        if (pkg == applicationContext.packageName) return

        // Home, Recents or another app must always escape the overlay.
        overlay?.let { current ->
            if (pkg != current.guardedPackage) {
                Logs.d(TAG, "Leaving warning overlay for $pkg")
                current.release()
                overlay = null
            } else {
                return
            }
        }

        val now = System.currentTimeMillis()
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
    }

    override fun onDestroy() {
        handler.removeCallbacks(heartbeat)
        overlay?.release()
        overlay = null
        super.onDestroy()
    }
}
