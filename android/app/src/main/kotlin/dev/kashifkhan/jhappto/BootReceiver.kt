package dev.kashifkhan.jhappto

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** AlarmManager forgets repeating alarms across reboots; re-arm the nudge. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            return
        }
        val prefs = Prefs.get(context)
        if (!prefs.getBoolean(Prefs.NUDGE_ENABLED, false)) return
        val hour = prefs.getInt(Prefs.NUDGE_HOUR, 20).coerceIn(0, 23)
        val minute = prefs.getInt(Prefs.NUDGE_MINUTE, 0).coerceIn(0, 59)
        NudgeReceiver.schedule(context, hour, minute)
    }
}
