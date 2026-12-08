package dev.kashifkhan.jhappto

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * One place for the shared_preferences keys. Dart reads the bare key; Android
 * stores it with the platform plugin's `flutter.` prefix.
 *
 * Keep in sync with `lib/services/prefs_keys.dart`.
 */
object Prefs {
    const val FILE = "FlutterSharedPreferences"

    const val TARGET_PACKAGES = "flutter.jhappto_target_packages"
    const val COOLDOWN_UNTIL = "flutter.jhappto_cooldown_until"
    const val INTERCEPT_COUNT = "flutter.jhappto_intercept_count"
    const val FIRST_INSTALL_MS = "flutter.jhappto_first_install_ms"
    const val INTERCEPT_HISTORY = "flutter.jhappto_intercept_history"
    const val HEARTBEAT_MS = "flutter.jhappto_heartbeat_ms"

    const val DISCLOSURE_ACCEPTED = "flutter.jhappto_disclosure_accepted"
    const val SOUND_ENABLED = "flutter.jhappto_sound_enabled"
    const val VIDEO_ENABLED = "flutter.jhappto_video_enabled"
    const val INTENSITY = "flutter.jhappto_intensity"
    const val COOLDOWN_MINUTES = "flutter.jhappto_cooldown_minutes"
    const val NUDGE_ENABLED = "flutter.jhappto_nudge_enabled"
    const val NUDGE_HOUR = "flutter.jhappto_nudge_hour"
    const val NUDGE_MINUTE = "flutter.jhappto_nudge_minute"
    const val ROAST_PACK = "flutter.jhappto_roast_pack"
    const val CUSTOM_APP_NAMES = "flutter.jhappto_custom_app_names"

    private const val HISTORY_LIMIT = 500

    fun get(context: Context): SharedPreferences =
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun heartbeat(context: Context, now: Long = System.currentTimeMillis()) {
        get(context).edit().putLong(HEARTBEAT_MS, now).apply()
    }

    fun appendIntercept(context: Context, now: Long = System.currentTimeMillis()) {
        val prefs = get(context)
        val nextCount = prefs.getLong(INTERCEPT_COUNT, 0L) + 1L
        val history = historyOf(prefs)
        history.put(now)

        val trimmed = JSONArray()
        val start = if (history.length() > HISTORY_LIMIT) history.length() - HISTORY_LIMIT else 0
        for (i in start until history.length()) {
            trimmed.put(history.optLong(i, 0L))
        }

        prefs.edit()
            .putLong(INTERCEPT_COUNT, nextCount)
            .putString(INTERCEPT_HISTORY, trimmed.toString())
            .putLong(HEARTBEAT_MS, now)
            .apply()
    }

    /** Optional user-supplied label for manually added packages. */
    fun customAppName(context: Context, pkg: String): String? {
        val raw = get(context).getString(CUSTOM_APP_NAMES, null) ?: return null
        return try {
            JSONObject(raw).optString(pkg).takeIf { it.isNotBlank() }
        } catch (_: Exception) {
            null
        }
    }

    private fun historyOf(prefs: SharedPreferences): JSONArray {
        val raw = prefs.getString(INTERCEPT_HISTORY, null) ?: return JSONArray()
        return try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
    }
}
