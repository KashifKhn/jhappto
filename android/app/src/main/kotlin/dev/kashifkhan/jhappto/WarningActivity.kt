package dev.kashifkhan.jhappto

import android.content.Intent
import android.os.Build
import android.os.Bundle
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
        const val EXTRA_TEST_MODE = "warning_test_mode"
        private const val DEFAULT_COOLDOWN_MINUTES = 15
    }

    // onBackPressed is never called once the app targets API 36, so the
    // deterrent's back trap has to be registered through the dispatcher.
    private val backTrap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        OnBackInvokedCallback { }
    } else {
        null
    }

    private val isTestMode: Boolean
        get() = intent?.getBooleanExtra(EXTRA_TEST_MODE, false) ?: false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WarningVisibilityGuard.markVisible()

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

        Logs.d(TAG, "WarningActivity for: ${intent?.getStringExtra(JhapptoAccessibilityService.EXTRA_PACKAGE_NAME)}")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInterceptedApp" -> result.success(
                        mapOf(
                            "packageName" to (intent?.getStringExtra(JhapptoAccessibilityService.EXTRA_PACKAGE_NAME) ?: ""),
                            "appName" to (intent?.getStringExtra(JhapptoAccessibilityService.EXTRA_APP_NAME) ?: ""),
                            "isTest" to isTestMode.toString(),
                        ),
                    )

                    "dismissWarning" -> {
                        if (isTestMode) {
                            finish()
                        } else {
                            goHome()
                            finish()
                        }
                        result.success(null)
                    }

                    "startCooldown" -> {
                        if (isTestMode) {
                            finish()
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        val minutes = (call.argument<Int>("minutes") ?: DEFAULT_COOLDOWN_MINUTES)
                            .coerceIn(1, 120)
                        val until = System.currentTimeMillis() + minutes * 60_000L
                        Prefs.get(this).edit().putLong(Prefs.COOLDOWN_UNTIL, until).apply()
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
        try {
            startActivity(
                Intent(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_HOME)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                },
            )
        } catch (e: Exception) {
            Logs.w(TAG, "Could not open launcher: ${e.message}")
        }
    }

    override fun onStop() {
        // Home/Recents must always escape. Once the warning is no longer the
        // visible screen, let the watchdog intercept again.
        WarningVisibilityGuard.markHidden()
        super.onStop()
    }

    override fun onDestroy() {
        WarningVisibilityGuard.markHidden()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            backTrap?.let { onBackInvokedDispatcher.unregisterOnBackInvokedCallback(it) }
        }
        super.onDestroy()
    }

    @Deprecated("Retained for devices below API 33, where the dispatcher is unavailable")
    override fun onBackPressed() {
    }
}
