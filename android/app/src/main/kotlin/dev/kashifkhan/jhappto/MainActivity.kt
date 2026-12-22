package dev.kashifkhan.jhappto

import android.Manifest
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.telephony.TelephonyManager
import android.text.TextUtils
import android.view.accessibility.AccessibilityManager
import androidx.core.content.FileProvider
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val PERMISSIONS_CHANNEL = "dev.kashifkhan.jhappto/permissions"
        private const val NOTIFICATION_REQUEST_CODE = 4310

        // Must stay in sync with the <queries> block in AndroidManifest.xml.
        // Packages absent from that block are invisible to PackageManager.
        val KNOWN_FOOD_APPS = listOf(
            "br.com.brainweb.ifood",
            "com.application.zomato",
            "com.bigbasket.mobileapp",
            "com.bykea.pk",
            "com.careem.acma",
            "com.chipotle.ordering",
            "com.coupang.mobile",
            "com.dd.doordash",
            "com.deliveroo.orderapp",
            "com.dominospizza",
            "com.dunkinbrands.otgo",
            "com.emn8.mobilem8.nativeapp.bk",
            "com.fineapp.yogiyo",
            "com.getir",
            "com.global.foodpanda.android",
            "com.glovo",
            "com.gojek.app",
            "com.grability.rappi",
            "com.grabtaxi.passenger",
            "com.grofers.customerapp",
            "com.grubhub.android",
            "com.instacart.client",
            "com.justeat.app.ie",
            "com.justeat.app.uk",
            "com.kfc.de.mobileapp",
            "com.kfc.it.mobileapp",
            "com.kfc.malaysia",
            "com.kfc.sa",
            "com.kfc.us.mobile",
            "com.littlecaesars.android",
            "com.mcdonalds.app",
            "com.mcdonalds.mobileapp",
            "com.noon.buyerapp",
            "com.papajohns.android",
            "com.pedidosya",
            "com.pizzahut.android",
            "com.sampleapp",
            "com.sankuai.meituan",
            "com.shakeshack.android",
            "com.shopee.id",
            "com.shopee.my",
            "com.shopee.ph",
            "com.shopee.th",
            "com.starbucks.mobilecard",
            "com.subway.mobile.subwayapp03",
            "com.tacobell.ordering",
            "com.takeaway.android",
            "com.talabat",
            "com.timhortons.android",
            "com.trycaviar.customer",
            "com.ubercab.eats",
            "com.wendys.nutritiontool",
            "com.wolt.android",
            "com.yum.kfc",
            "com.zeptoconsumerapp",
            "in.swiggy.android",
            "uk.co.dominos.android",
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSIONS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    "isAccessibilityEnabled" ->
                        result.success(isAccessibilityServiceEnabled())

                    "openAccessibilitySettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("SETTINGS_ERROR", e.message, null)
                        }
                    }

                    "canDrawOverlays" ->
                        result.success(Settings.canDrawOverlays(applicationContext))

                    "openOverlaySettings" -> {
                        try {
                            startActivity(
                                Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName"),
                                ),
                            )
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("SETTINGS_ERROR", e.message, null)
                        }
                    }

                    "getKnownFoodApps" -> result.success(installedFoodApps())

                    "getCountryCode" -> result.success(detectCountry())

                    "getAppVersion" -> {
                        try {
                            val info = packageManager.getPackageInfo(packageName, 0)
                            val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                info.longVersionCode
                            } else {
                                @Suppress("DEPRECATION")
                                info.versionCode.toLong()
                            }
                            result.success("${info.versionName} ($code)")
                        } catch (_: Exception) {
                            result.success(null)
                        }
                    }

                    "triggerTestWarning" -> {
                        try {
                            startActivity(
                                Intent(this, WarningActivity::class.java).apply {
                                    putExtra(JhapptoAccessibilityService.EXTRA_PACKAGE_NAME, "com.example.test")
                                    putExtra(JhapptoAccessibilityService.EXTRA_APP_NAME, "Test Takeaway")
                                    putExtra(WarningActivity.EXTRA_TEST_MODE, true)
                                    addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
                                },
                            )
                            result.success(null)
                        } catch (e: Exception) {
                            Logs.w("MainActivity", "triggerTestWarning failed: ${e.message}")
                            result.error("LAUNCH_ERROR", e.message, null)
                        }
                    }

                    "isIgnoringBatteryOptimizations" -> result.success(isIgnoringBattery())

                    "openBatteryOptimizationSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        } catch (_: Exception) {
                            startActivity(
                                Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    Uri.parse("package:$packageName"),
                                ),
                            )
                        }
                        result.success(null)
                    }

                    "requestIgnoreBatteryOptimizations" -> {
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                                !isIgnoringBattery()
                            ) {
                                startActivity(
                                    Intent(
                                        Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                        Uri.parse("package:$packageName"),
                                    ),
                                )
                            }
                        } catch (_: Exception) {
                            try {
                                startActivity(
                                    Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
                                )
                            } catch (_: Exception) {
                                startActivity(
                                    Intent(
                                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                        Uri.parse("package:$packageName"),
                                    ),
                                )
                            }
                        }
                        result.success(null)
                    }

                    "canPostNotifications" -> result.success(canPostNotifications())

                    "requestPostNotifications" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                            !canPostNotifications()
                        ) {
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                NOTIFICATION_REQUEST_CODE,
                            )
                        }
                        result.success(canPostNotifications())
                    }

                    "openNotificationSettings" -> {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                            )
                        } catch (_: Exception) {
                            startActivity(
                                Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    Uri.parse("package:$packageName"),
                                ),
                            )
                        }
                        result.success(null)
                    }

                    "setDailyNudge" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val hour = (call.argument<Int>("hour") ?: 20).coerceIn(0, 23)
                        val minute = (call.argument<Int>("minute") ?: 0).coerceIn(0, 59)
                        Prefs.get(this).edit()
                            .putBoolean(Prefs.NUDGE_ENABLED, enabled)
                            .putInt(Prefs.NUDGE_HOUR, hour)
                            .putInt(Prefs.NUDGE_MINUTE, minute)
                            .apply()
                        if (enabled) {
                            NudgeReceiver.schedule(this, hour, minute)
                        } else {
                            NudgeReceiver.cancel(this)
                        }
                        result.success(true)
                    }

                    "shareText" -> {
                        val text = call.argument<String>("text").orEmpty()
                        try {
                            startActivity(
                                Intent.createChooser(
                                    Intent(Intent.ACTION_SEND).apply {
                                        type = "text/plain"
                                        putExtra(Intent.EXTRA_TEXT, text)
                                    },
                                    "Share your stats",
                                ),
                            )
                        } catch (_: Exception) {
                            // No share target installed.
                        }
                        result.success(null)
                    }

                    "shareFile" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.success(false)
                        } else {
                            try {
                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "$packageName.fileprovider",
                                    File(path),
                                )
                                val send = Intent(Intent.ACTION_SEND).apply {
                                    type = "image/png"
                                    putExtra(Intent.EXTRA_STREAM, uri)
                                    clipData = ClipData.newRawUri("jhappto-stats", uri)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                val chooser = Intent.createChooser(send, "Share your stats").apply {
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                startActivity(chooser)
                                result.success(true)
                            } catch (e: Exception) {
                                Logs.w("MainActivity", "shareFile failed: ${e.message}")
                                result.success(false)
                            }
                        }
                    }

                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrBlank()) {
                            result.success(null)
                        } else {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                            } catch (_: Exception) {
                                // No browser installed.
                            }
                            result.success(null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    // Entirely offline. SIM country beats locale: a user in Pakistan running an
    // en-US phone should still see PKR.
    private fun detectCountry(): String {
        val tm = getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        val sim = tm?.simCountryIso
        if (!sim.isNullOrBlank()) {
            return sim.uppercase()
        }
        val network = tm?.networkCountryIso
        if (!network.isNullOrBlank()) {
            return network.uppercase()
        }
        val locales = resources.configuration.locales
        val country = if (locales.isEmpty) "" else locales[0].country
        return country.uppercase()
    }

    private fun installedFoodApps(): List<Map<String, String>> {
        val pm = packageManager
        return KNOWN_FOOD_APPS.mapNotNull { pkg ->
            try {
                val info = pm.getApplicationInfo(pkg, 0)
                mapOf(
                    "packageName" to pkg,
                    "appName" to pm.getApplicationLabel(info).toString(),
                )
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }
        }
    }

    // AccessibilityManager is authoritative; the Settings.Secure string is a
    // fallback for OEMs that report a partial list.
    private fun isAccessibilityServiceEnabled(): Boolean {
        val manager = getSystemService(Context.ACCESSIBILITY_SERVICE) as? AccessibilityManager
        val expectedName = JhapptoAccessibilityService::class.java.name
        val enabled = manager?.getEnabledAccessibilityServiceList(
            AccessibilityServiceInfo.FEEDBACK_ALL_MASK,
        )
        if (enabled != null) {
            val match = enabled.any { service ->
                val info = service.resolveInfo?.serviceInfo ?: return@any false
                info.packageName == packageName &&
                    (info.name == expectedName || info.name.endsWith(".JhapptoAccessibilityService"))
            }
            if (match) return true
        }

        val expectedService = "$packageName/$expectedName"
        val settingValue = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false

        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(settingValue)
        while (splitter.hasNext()) {
            if (splitter.next().equals(expectedService, ignoreCase = true)) return true
        }
        return false
    }

    private fun isIgnoringBattery(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return true
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun canPostNotifications(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
    }
}
