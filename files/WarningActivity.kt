package dev.kashifkhan.jhappto

import android.content.Context
import android.content.SharedPreferences
import android.media.AudioManager
import android.os.Bundle
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class WarningActivity : FlutterActivity() {

    // Boot this activity into warningMain() instead of main()
    override fun getDartEntrypointFunctionName(): String = "warningMain"


    companion object {
        private const val TAG     = "WarningActivity"
        private const val CHANNEL = "dev.kashifkhan.jhappto/warning"
        private const val PREFS_NAME       = "FlutterSharedPreferences"
        private const val KEY_COOLDOWN     = "flutter.jhappto_cooldown_until"
        private const val COOLDOWN_MS      = 15 * 60 * 1000L
    }

    private lateinit var audio: AudioManager
    private lateinit var prefs: SharedPreferences
    private var originalVolume = -1

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Keep screen on + show over lock screen
        window.addFlags(
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        )

        prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        spikeVolume()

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
                            "appName"     to (intent.getStringExtra(JhapptoAccessibilityService.EXTRA_APP_NAME)     ?: "")
                        )
                    )

                    "dismissWarning" -> {
                        restoreVolume()
                        finish()
                        result.success(null)
                    }

                    "startCooldown" -> {
                        val until = System.currentTimeMillis() + COOLDOWN_MS
                        prefs.edit().putLong(KEY_COOLDOWN, until).apply()
                        restoreVolume()
                        finish()
                        result.success(until)
                    }

                    "sfxComplete" -> {
                        restoreVolume()
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun spikeVolume() {
        try {
            originalVolume = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
            audio.setStreamVolume(
                AudioManager.STREAM_MUSIC,
                audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC),
                AudioManager.FLAG_SHOW_UI
            )
        } catch (e: Exception) {
            Log.e(TAG, "Volume spike failed: ${e.message}")
        }
    }

    private fun restoreVolume() {
        if (originalVolume < 0) return
        try {
            audio.setStreamVolume(AudioManager.STREAM_MUSIC, originalVolume, 0)
            originalVolume = -1
        } catch (e: Exception) {
            Log.e(TAG, "Volume restore failed: ${e.message}")
        }
    }

    override fun onDestroy() { restoreVolume(); super.onDestroy() }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() { /* block — user must use on-screen buttons */ }
}
