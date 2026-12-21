package dev.kashifkhan.jhappto

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.SurfaceTexture
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.Surface
import android.view.TextureView
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.Space
import android.widget.TextView
import java.io.File
import java.io.FileOutputStream
import kotlin.math.min

/**
 * Full-screen warning shown as a [WindowManager] overlay instead of an Activity.
 *
 * Android can silently block background activity launches: `startActivity`
 * returns normally, the intercept is counted, but the warning never appears.
 * A `TYPE_APPLICATION_OVERLAY` window (allowed by the SYSTEM_ALERT_WINDOW
 * permission the app already requires) is not subject to those restrictions.
 */
class WarningOverlay(
    private val service: AccessibilityService,
    val guardedPackage: String,
    private val appName: String,
) {
    companion object {
        private const val TAG = "WarningOverlay"
        private const val VIDEO_ASSET = "flutter_assets/assets/media/jhapad.mp4"
        private const val CACHE_NAME = "jhapad_overlay.mp4"
        private const val DEFAULT_COOLDOWN = 15
        private const val REVEAL_MS = 3_000L
    }

    private val handler = Handler(Looper.getMainLooper())
    private val windowManager =
        service.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val prefs = Prefs.get(service)

    private var root: FrameLayout? = null
    private var texture: TextureView? = null
    private var player: MediaPlayer? = null
    private var audioFocus: AudioFocusRequest? = null
    private var actions: View? = null
    private var hint: View? = null
    private var released = false

    val isReleased: Boolean
        get() = released

    private val soundEnabled = prefs.getBoolean(Prefs.SOUND_ENABLED, true)
    private val cooldownMinutes =
        prefs.getInt(Prefs.COOLDOWN_MINUTES, DEFAULT_COOLDOWN).coerceIn(1, 120)
    private val roastPack = prefs.getString(Prefs.ROAST_PACK, "classic") ?: "classic"

    fun show(): Boolean {
        val metrics = service.resources.displayMetrics
        val root = FrameLayout(service).apply {
            setBackgroundColor(0xFF1A0A08.toInt())
            isClickable = true
        }

        val texture = TextureView(service)
        root.addView(
            texture,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
        this.texture = texture

        val gradient = View(service).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(0x00000000, 0xF0000000.toInt()),
            )
        }
        root.addView(
            gradient,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                (metrics.heightPixels * 0.72f).toInt(),
                Gravity.BOTTOM,
            ),
        )

        val pill = TextView(service).apply {
            text = "∅  Intercepted: $appName"
            setTextColor(0xFFE8603C.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(8), dp(16), dp(8))
            background = roundedBg(0xCC000000.toInt(), 0x66E8603C.toInt(), dp(20))
        }
        val pillParams = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.WRAP_CONTENT,
            ViewGroup.LayoutParams.WRAP_CONTENT,
            Gravity.TOP or Gravity.CENTER_HORIZONTAL,
        ).apply { topMargin = dp(52) }
        root.addView(pill, pillParams)

        val column = LinearLayout(service).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.BOTTOM
            setPadding(dp(24), 0, dp(24), dp(40))
        }
        column.addView(Space(service), LinearLayout.LayoutParams(0, 0, 1f))

        val title = TextView(service).apply {
            text = "Cook it\nyourself!"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 44f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setShadowLayer(18f, 0f, 0f, Color.BLACK)
        }
        column.addView(title)

        val subtitle = TextView(service).apply {
            text = lineFor(guardedPackage, appName, roastPack)
            setTextColor(0xAAFFFFFF.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            gravity = Gravity.CENTER
            setPadding(0, dp(8), 0, 0)
            setShadowLayer(12f, 0f, 0f, Color.BLACK)
        }
        column.addView(subtitle)

        val hint = TextView(service).apply {
            text = "👆  Take a breath."
            setTextColor(0x66FFFFFF)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            gravity = Gravity.CENTER
            setPadding(0, dp(24), 0, 0)
        }
        column.addView(hint)
        this.hint = hint

        val actions = LinearLayout(service).apply {
            orientation = LinearLayout.VERTICAL
            visibility = View.INVISIBLE
            alpha = 0f
        }
        val dismiss = TextView(service).apply {
            text = "Okay, I'll cook 🍳"
            setTextColor(Color.BLACK)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            background = roundedBg(Color.WHITE, Color.WHITE, dp(14))
            isClickable = true
            setOnClickListener { dismissToHome() }
        }
        actions.addView(
            dismiss,
            LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(54),
            ).apply { topMargin = dp(24) },
        )
        val bypass = TextView(service).apply {
            text = "I'm desperate 🥺  ($cooldownMinutes-min bypass)"
            setTextColor(0xFF888888.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            gravity = Gravity.CENTER
            background = roundedBg(0x00000000, 0xFF2A2A2A.toInt(), dp(14))
            isClickable = true
            setOnClickListener { startCooldown() }
        }
        actions.addView(
            bypass,
            LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(48),
            ).apply { topMargin = dp(10) },
        )
        column.addView(actions)
        this.actions = actions

        root.addView(
            column,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_SYSTEM_ALERT
        }
        val params = WindowManager.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT,
            type,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            PixelFormat.OPAQUE,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }

        return try {
            windowManager.addView(root, params)
            this.root = root
            WarningVisibilityGuard.markVisible()
            startVideo(texture)
            handler.postDelayed({ revealActions() }, REVEAL_MS)
            true
        } catch (e: Exception) {
            Logs.w(TAG, "Could not add warning overlay: ${e.message}")
            release()
            false
        }
    }

    private fun startVideo(texture: TextureView) {
        texture.surfaceTextureListener = object : TextureView.SurfaceTextureListener {
            override fun onSurfaceTextureAvailable(
                surface: SurfaceTexture,
                width: Int,
                height: Int,
            ) {
                play(texture)
            }

            override fun onSurfaceTextureSizeChanged(
                surface: SurfaceTexture,
                width: Int,
                height: Int,
            ) {
            }

            override fun onSurfaceTextureDestroyed(surface: SurfaceTexture): Boolean {
                releasePlayer()
                return true
            }

            override fun onSurfaceTextureUpdated(surface: SurfaceTexture) {}
        }
        if (texture.isAvailable) {
            play(texture)
        }
    }

    private fun play(texture: TextureView) {
        if (released || player != null) return
        val surfaceTexture = texture.surfaceTexture ?: return
        try {
            val file = ensureCacheFile() ?: return
            val media = MediaPlayer()
            player = media
            media.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            media.setDataSource(file.absolutePath)
            media.isLooping = false
            media.setOnPreparedListener { prepared ->
                surfaceTexture.setDefaultBufferSize(
                    prepared.videoWidth,
                    prepared.videoHeight,
                )
                prepared.setSurface(Surface(surfaceTexture))
                fitCenter(texture)
                if (soundEnabled) {
                    requestAudioFocus()
                } else {
                    prepared.setVolume(0f, 0f)
                }
                prepared.start()
            }
            media.setOnCompletionListener { revealActions() }
            media.setOnErrorListener { _, what, extra ->
                Logs.w(TAG, "Video error $what/$extra")
                revealActions()
                true
            }
            media.prepareAsync()
        } catch (e: Exception) {
            Logs.w(TAG, "Could not play warning video: ${e.message}")
            revealActions()
        }
    }

    /**
     * Center the whole frame instead of cover-cropping it. The native overlay
     * previously combined a stretched TextureView with a second scale matrix,
     * which zoomed and shifted the clip.
     */
    private fun fitCenter(texture: TextureView) {
        val media = player ?: return
        val videoWidth = media.videoWidth
        val videoHeight = media.videoHeight
        if (videoWidth <= 0 || videoHeight <= 0) return
        val metrics = service.resources.displayMetrics
        val scale = min(
            metrics.widthPixels.toFloat() / videoWidth,
            metrics.heightPixels.toFloat() / videoHeight,
        )
        val width = (videoWidth * scale).toInt()
        val height = (videoHeight * scale).toInt()
        texture.layoutParams = FrameLayout.LayoutParams(width, height, Gravity.CENTER)
        texture.requestLayout()
    }

    private fun ensureCacheFile(): File? {
        val file = File(service.cacheDir, CACHE_NAME)
        if (file.exists() && file.length() > 0) return file
        return try {
            service.assets.open(VIDEO_ASSET).use { input ->
                FileOutputStream(file).use { output -> input.copyTo(output) }
            }
            file
        } catch (e: Exception) {
            Logs.w(TAG, "Could not extract warning video: ${e.message}")
            null
        }
    }

    private fun requestAudioFocus() {
        try {
            val manager = service.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build(),
                    )
                    .setOnAudioFocusChangeListener { }
                    .build()
                audioFocus = request
                manager.requestAudioFocus(request)
            } else {
                @Suppress("DEPRECATION")
                manager.requestAudioFocus(
                    null,
                    AudioManager.STREAM_ALARM,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
                )
            }
        } catch (_: Exception) {
        }
    }

    private fun revealActions() {
        if (released) return
        val actions = actions ?: return
        if (actions.visibility == View.VISIBLE) return
        hint?.visibility = View.GONE
        actions.visibility = View.VISIBLE
        actions.animate().alpha(1f).setDuration(250).start()
    }

    fun dismissToHome() {
        if (released) return
        val handled = service.performGlobalAction(AccessibilityService.GLOBAL_ACTION_HOME)
        Logs.d(TAG, "dismissToHome accessibilityHome=$handled")
        try {
            service.startActivity(
                Intent(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_HOME)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                },
            )
        } catch (e: Exception) {
            Logs.w(TAG, "Could not open launcher: ${e.message}")
        }
        // Keep the overlay visible for the launch, then let it go.
        handler.postDelayed({ release() }, 600)
    }

    fun startCooldown() {
        if (released) return
        val until = System.currentTimeMillis() + cooldownMinutes * 60_000L
        prefs.edit().putLong(Prefs.COOLDOWN_UNTIL, until).apply()
        release()
    }

    fun release() {
        if (released) return
        released = true
        handler.removeCallbacksAndMessages(null)
        releasePlayer()
        root?.let {
            try {
                windowManager.removeView(it)
            } catch (_: Exception) {
            }
        }
        root = null
        WarningVisibilityGuard.markHidden()
    }

    private fun releasePlayer() {
        try {
            player?.stop()
        } catch (_: Exception) {
        }
        try {
            player?.release()
        } catch (_: Exception) {
        }
        player = null
        audioFocus?.let {
            try {
                (service.getSystemService(Context.AUDIO_SERVICE) as AudioManager)
                    .abandonAudioFocusRequest(it)
            } catch (_: Exception) {
            }
        }
        audioFocus = null
    }

    private fun lineFor(packageName: String, appName: String, pack: String): String {
        roasts[packageName]?.let { return it }
        if (pack == "spicy") {
            val spicy = listOf(
                "Put the phone down. The kitchen is right there.",
                "$appName is a subscription to disappointment.",
                "Your card is crying. Cook something.",
                "Mom did not raise a delivery-app gremlin.",
                "The only thing you should be opening is the fridge.",
            )
            return spicy.random()
        }
        val classic = listOf(
            "Mom disapproves of $appName",
            "$appName can wait. The stove cannot.",
            "You do not need $appName. You need a pan.",
            "Mom saw you open $appName.",
            "That $appName order costs more than groceries.",
            "The delivery rider is not your mom. Cook it yourself.",
        )
        return classic.random()
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            service.resources.displayMetrics,
        ).toInt()

    private fun roundedBg(fill: Int, stroke: Int, radius: Int): GradientDrawable =
        GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = radius.toFloat()
            setColor(fill)
            setStroke(dp(1), stroke)
        }

    private val roasts = mapOf(
        "com.global.foodpanda.android" to "The panda called. Mom hung up.",
        "com.ubercab.eats" to "Uber Eats can wait. The stove cannot.",
        "com.dd.doordash" to "DoorDash? More like DoorClosed.",
        "com.talabat" to "Talabat is not a food group.",
        "in.swiggy.android" to "Swiggy will survive without your order.",
        "com.grabtaxi.passenger" to "Grab a pan instead.",
        "com.mcdonalds.app" to "The fries are not going anywhere.",
        "com.deliveroo.orderapp" to "Deliveroo is not your personal chef.",
    )
}
