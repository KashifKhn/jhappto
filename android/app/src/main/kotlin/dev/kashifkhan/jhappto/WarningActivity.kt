package dev.kashifkhan.jhappto

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.WindowManager
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class WarningActivity : FlutterActivity() {

    override fun getDartEntrypointFunctionName(): String = "warningMain"

    companion object {
        private const val TAG = "WarningActivity"
        private const val CHANNEL = "dev.kashifkhan.jhappto/warning"
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val KEY_COOLDOWN = "flutter.jhappto_cooldown_until"
        private const val COOLDOWN_MS = 15 * 60 * 1000L
    }

    private lateinit var prefs: SharedPreferences

    // onBackPressed is never called once the app targets API 36, so the
    // deterrent's back trap has to be registered through the dispatcher.
    private val backTrap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        OnBackInvokedCallback { }
    } else {
        null
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            backTrap?.let {
                onBackInvokedDispatcher.registerOnBackInvokedCallback(
                    OnBackInvokedDispatcher.PRIORITY_DEFAULT,
                    it,
                )
            }
        }

        prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        Log.d(TAG, "WarningActivity for: ${intent.getStringExtra(JhapptoAccessibilityService.EXTRA_PACKAGE_NAME)}")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInterceptedApp" -> result.success(
                        mapOf(
                            "packageName" to (intent.getStringExtra(JhapptoAccessibilityService.EXTRA_PACKAGE_NAME) ?: ""),
                            "appName" to (intent.getStringExtra(JhapptoAccessibilityService.EXTRA_APP_NAME) ?: ""),
                        ),
                    )

                    "dismissWarning" -> {
                        goHome()
                        finish()
                        result.success(null)
                    }

                    "startCooldown" -> {
                        val until = System.currentTimeMillis() + COOLDOWN_MS
                        prefs.edit().putLong(KEY_COOLDOWN, until).apply()
                        finish()
                        result.success(until)
                    }

                    "sfxComplete" -> result.success(null)

                    else -> result.notImplemented()
                }
            }
    }

    // Finishing alone would return to the food app, which re-triggers the
    // intercept immediately. Send the user to the launcher instead.
    private fun goHome() {
        startActivity(
            Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            },
        )
    }

    override fun onDestroy() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            backTrap?.let { onBackInvokedDispatcher.unregisterOnBackInvokedCallback(it) }
        }
        super.onDestroy()
    }

    @Deprecated("Retained for devices below API 33, where the dispatcher is unavailable")
    override fun onBackPressed() {
    }
}
