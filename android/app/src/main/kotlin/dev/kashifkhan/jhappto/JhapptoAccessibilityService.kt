package dev.kashifkhan.jhappto

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.provider.Settings
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import org.json.JSONArray

class JhapptoAccessibilityService : AccessibilityService() {

    companion object {
        private const val TAG = "JhapptoWatchdog"

        const val PREFS_NAME = "FlutterSharedPreferences"

        const val KEY_TARGET_PACKAGES = "flutter.jhappto_target_packages"
        const val KEY_COOLDOWN_UNTIL = "flutter.jhappto_cooldown_until"
        const val KEY_INTERCEPT_COUNT = "flutter.jhappto_intercept_count"

        const val DEBOUNCE_MS = 2_000L

        const val EXTRA_PACKAGE_NAME = "target_package_name"
        const val EXTRA_APP_NAME = "target_app_name"
    }

    private lateinit var prefs: SharedPreferences
    private var lastInterceptedPackage = ""
    private var lastInterceptTimestamp = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        Log.d(TAG, "watchdog connected")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        event ?: return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val pkg = event.packageName?.toString() ?: return
        if (pkg == applicationContext.packageName) return

        val now = System.currentTimeMillis()
        if (pkg == lastInterceptedPackage && (now - lastInterceptTimestamp) < DEBOUNCE_MS) return

        if (!isTargetPackage(pkg)) return
        if (isInCooldown()) {
            Log.d(TAG, "Cooldown active, passing $pkg")
            return
        }

        // An AccessibilityService is not itself exempt from background-activity-launch
        // restrictions; SYSTEM_ALERT_WINDOW is what grants the exemption.
        if (!Settings.canDrawOverlays(applicationContext)) {
            Log.w(TAG, "Overlay permission missing - launch would be blocked. Skipping $pkg")
            return
        }

        Log.d(TAG, "Intercepting: $pkg")
        lastInterceptedPackage = pkg
        lastInterceptTimestamp = now

        incrementInterceptCount()
        launchWarningActivity(pkg)
    }

    private fun isTargetPackage(pkg: String): Boolean {
        val raw = prefs.getString(KEY_TARGET_PACKAGES, null) ?: return false
        return try {
            val arr = JSONArray(raw)
            (0 until arr.length()).any { arr.getString(it) == pkg }
        } catch (_: Exception) {
            false
        }
    }

    private fun isInCooldown(): Boolean {
        val until = prefs.getLong(KEY_COOLDOWN_UNTIL, 0L)
        return System.currentTimeMillis() < until
    }

    private fun incrementInterceptCount() {
        val current = prefs.getLong(KEY_INTERCEPT_COUNT, 0L)
        prefs.edit().putLong(KEY_INTERCEPT_COUNT, current + 1).apply()
    }

    private fun launchWarningActivity(pkg: String) {
        val appName = resolveAppName(pkg)
        val intent = Intent(applicationContext, WarningActivity::class.java).apply {
            putExtra(EXTRA_PACKAGE_NAME, pkg)
            putExtra(EXTRA_APP_NAME, appName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        startActivity(intent)
    }

    private fun resolveAppName(pkg: String): String = try {
        val pm = applicationContext.packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    } catch (_: Exception) {
        pkg
    }

    override fun onInterrupt() {
        Log.d(TAG, "Watchdog interrupted")
    }
}
