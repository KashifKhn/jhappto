package dev.kashifkhan.jhappto

import android.content.Intent
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import android.telephony.TelephonyManager
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val PERMISSIONS_CHANNEL = "dev.kashifkhan.jhappto/permissions"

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

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expectedService =
            "$packageName/${JhapptoAccessibilityService::class.java.name}"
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
}
