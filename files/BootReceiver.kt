package dev.kashifkhan.jhappto

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        Log.d("JhapptoBootReceiver", "Boot completed. Accessibility active: ${isEnabled(context)}")
        // AccessibilityService re-enables itself automatically if user kept it on.
        // Nothing else needed — just log for debugging.
    }

    private fun isEnabled(ctx: Context): Boolean {
        val target = "${ctx.packageName}/.JhapptoAccessibilityService"
        val setting = Settings.Secure.getString(
            ctx.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return setting.split(":").any { it.equals(target, ignoreCase = true) }
    }
}
