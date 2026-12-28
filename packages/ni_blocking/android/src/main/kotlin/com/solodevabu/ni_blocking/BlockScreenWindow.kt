package com.solodevabu.ni_blocking

import android.content.Context
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.StateListDrawable
import android.os.Build
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import java.io.IOException
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * The block screen, over all other apps. Drawn with Android's own views, so it works while Flutter is
 * not running or has crashed.
 */
internal class BlockScreenWindow(
    private val context: Context,
    private val onClose: () -> Unit,
    private val onUnlock: () -> Unit,
) {
    private val windows = context.getSystemService(WindowManager::class.java)

    // Read each time, because the user can change the display size during the night.
    private val density
        get() = context.resources.displayMetrics.density

    /** Pixels in one art pixel: about 2 dp, as in lib/design/pixel_metrics.dart. */
    private val unit
        get() = max(1, (2 * density).roundToInt())

    private val chunky by lazy { font("Jersey10-Regular.ttf") }
    private val plain by lazy { font("VT323-Regular.ttf") }
    private var view: View? = null

    /** Returns false if Android did not allow it. */
    fun show(screen: BlockScreen): Boolean {
        if (view != null) return true
        val next = build(screen)
        try {
            windows.addView(next, layout(screen.title))
        } catch (error: RuntimeException) {
            // The permission was taken away just now, or the phone refuses more windows.
            Log.w("NiBlocking", "No block screen: ${error.javaClass.simpleName}")
            return false
        }
        view = next
        return true
    }

    fun hide() {
        view?.let(windows::removeViewImmediate)
        view = null
    }

    private fun layout(title: String) =
        WindowManager.LayoutParams(
                MATCH_PARENT,
                MATCH_PARENT,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.OPAQUE,
            )
            .apply {
                // Read out by screen readers.
                this.title = title
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    fitInsetsTypes = 0
                    layoutInDisplayCutoutMode =
                        WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
                }
            }

    /** The words scroll if they have to. The buttons always stay in view. */
    private fun build(screen: BlockScreen): View {
        val words = column(top = 24)
        val roomy = context.resources.configuration.screenHeightDp >= ROOMY_HEIGHT_DP
        if (roomy) screen.imageAsset?.let(::picture)?.let { words.addView(it, row(gap = 0)) }
        words.addView(
            text(TextView(context), screen.title, chunky, CHUNKY_DOTS, TITLE_SP, STAR).apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) isAccessibilityHeading = true
            },
            row(gap = 24),
        )
        words.addView(
            text(TextView(context), screen.message, plain, PLAIN_DOTS, BODY_SP, STAR),
            row(gap = 8),
        )
        val buttons = column(top = 8)
        buttons.addView(
            button(screen.closeLabel, OUTLINE, LAMP, MOON, LAMP_SHADE, onClose),
            row(gap = 0),
        )
        buttons.addView(
            button(screen.unlockLabel, STAR, WALL, STAR_DIM, WALL_SHADE, onUnlock),
            row(gap = 16),
        )
        val scroller =
            ScrollView(context).apply {
                isFillViewport = true
                addView(centered(words), FrameLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
            }
        return Root(context).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(SKY)
            addView(scroller, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
            addView(centered(buttons), LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        }
    }

    private fun column(top: Int) =
        LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24), dp(top), dp(24), dp(24))
        }

    private fun centered(content: View) =
        FrameLayout(context).apply {
            val width = min(dp(MAX_WIDTH_DP), context.resources.displayMetrics.widthPixels)
            addView(content, FrameLayout.LayoutParams(width, WRAP_CONTENT, Gravity.CENTER))
        }

    /** Keeps clear of the system bars. Back closes the screen. */
    private inner class Root(context: Context) : LinearLayout(context) {
        /** Android 16 calls this instead of sending the back key. Older versions send the key. */
        private val onBack =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                OnBackInvokedCallback { onClose() }
            } else {
                null
            }

        override fun onAttachedToWindow() {
            super.onAttachedToWindow()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && onBack != null) {
                findOnBackInvokedDispatcher()
                    ?.registerOnBackInvokedCallback(
                        OnBackInvokedDispatcher.PRIORITY_DEFAULT,
                        onBack,
                    )
            }
        }

        override fun onDetachedFromWindow() {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && onBack != null) {
                findOnBackInvokedDispatcher()?.unregisterOnBackInvokedCallback(onBack)
            }
            super.onDetachedFromWindow()
        }

        override fun dispatchKeyEvent(event: KeyEvent): Boolean {
            if (event.keyCode != KeyEvent.KEYCODE_BACK) return super.dispatchKeyEvent(event)
            if (event.action == KeyEvent.ACTION_UP && !event.isCanceled) onClose()
            return true
        }

        override fun onApplyWindowInsets(insets: WindowInsets): WindowInsets {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val bars =
                    insets.getInsets(
                        WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout()
                    )
                setPadding(bars.left, bars.top, bars.right, bars.bottom)
            }
            return insets
        }
    }

    private fun picture(asset: String): View? {
        val image =
            try {
                context.assets.open("flutter_assets/$asset").use {
                    BitmapFactory.decodeStream(
                        it,
                        null,
                        BitmapFactory.Options().apply { inScaled = false },
                    )
                }
            } catch (_: IOException) {
                null
            }
        if (image == null) return null // The words are enough.
        val sharp =
            BitmapDrawable(context.resources, image).apply {
                isFilterBitmap = false
                setAntiAlias(false)
            }
        // One pixel of the picture is one art pixel, so it is never blurred or uneven.
        return ImageView(context).apply {
            setImageDrawable(Scaled(sharp, image.width * unit, image.height * unit))
            scaleType = ImageView.ScaleType.CENTER
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        }
    }

    private fun button(
        label: String,
        ink: Int,
        fill: Int,
        light: Int,
        shade: Int,
        onClick: () -> Unit,
    ): Button =
        text(Button(context, null, 0, 0), label, chunky, CHUNKY_DOTS, LABEL_SP, ink).apply {
            isClickable = true
            isFocusable = true
            minimumHeight = dp(48)
            minHeight = dp(48)
            setPadding(dp(16), 4 * unit, dp(16), 4 * unit)
            val raised = Frame(unit, fill, light, shade, OUTLINE)
            background =
                StateListDrawable().apply {
                    addState(
                        intArrayOf(android.R.attr.state_pressed),
                        Frame(unit, fill, fill, fill, OUTLINE),
                    )
                    addState(
                        intArrayOf(android.R.attr.state_focused),
                        Frame(unit, fill, light, shade, STAR),
                    )
                    addState(intArrayOf(), raised)
                }
            setOnClickListener { onClick() }
        }

    private fun <T : TextView> text(
        view: T,
        words: String,
        font: Typeface,
        dotsPerEm: Float,
        sp: Float,
        ink: Int,
    ): T {
        view.text = words
        view.typeface = font
        // Each dot of the font covers whole pixels, as in lib/design/pixel_text.dart.
        val wanted =
            TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_SP,
                sp,
                context.resources.displayMetrics,
            )
        val pixelsPerDot = max(1, (wanted / dotsPerEm).roundToInt())
        view.setTextSize(TypedValue.COMPLEX_UNIT_PX, pixelsPerDot * dotsPerEm)
        view.setTextColor(ink)
        view.gravity = Gravity.CENTER
        view.isAllCaps = false
        // Smooth edges would blur the dots of the pixel fonts.
        view.paint.isAntiAlias = false
        return view
    }

    private fun font(file: String): Typeface =
        try {
            Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/$file")
        } catch (_: RuntimeException) {
            Typeface.MONOSPACE // Readable words matter more than their looks.
        }

    private fun row(gap: Int) =
        LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = dp(gap) }

    private fun dp(value: Int) = (value * density).roundToInt()

    // From lib/design/night_palette.dart, which only Flutter can read.
    private companion object {
        val SKY = Color.parseColor("#141230")
        val STAR = Color.parseColor("#E8E4FF")
        val STAR_DIM = Color.parseColor("#7A71B0")
        val MOON = Color.parseColor("#FFF1C2")
        val LAMP = Color.parseColor("#FFC857")
        val LAMP_SHADE = Color.parseColor("#B87328")
        val WALL = Color.parseColor("#4B3B72")
        val WALL_SHADE = Color.parseColor("#3A2D5C")
        val OUTLINE = Color.parseColor("#0D0B20")
        const val CHUNKY_DOTS = 1400f / 75
        const val PLAIN_DOTS = 1000f / 80
        const val TITLE_SP = 28f
        const val LABEL_SP = 20f
        const val BODY_SP = 20f
        const val MAX_WIDTH_DP = 360

        /** Below this, as on a phone on its side, the words need the room of the picture. */
        const val ROOMY_HEIGHT_DP = 480
    }
}

/** A drawable at a fixed size. */
private class Scaled(private val picture: Drawable, private val wide: Int, private val high: Int) :
    Drawable() {
    override fun getIntrinsicWidth() = wide

    override fun getIntrinsicHeight() = high

    override fun draw(canvas: Canvas) {
        picture.bounds = bounds
        picture.draw(canvas)
    }

    override fun setAlpha(alpha: Int) = picture.setAlpha(alpha)

    override fun setColorFilter(filter: ColorFilter?) = picture.setColorFilter(filter)

    @Deprecated("Still abstract in Drawable")
    override fun getOpacity() = PixelFormat.TRANSLUCENT
}

/** The raised frame of a button, in whole art pixels with cut corners. */
private class Frame(
    private val unit: Int,
    private val fill: Int,
    private val light: Int,
    private val shade: Int,
    private val outline: Int,
) : Drawable() {
    private val paint = Paint().apply { isAntiAlias = false }

    override fun draw(canvas: Canvas) {
        val (l, t, r, b) = listOf(bounds.left, bounds.top, bounds.right, bounds.bottom)
        fun box(color: Int, left: Int, top: Int, right: Int, bottom: Int) {
            paint.color = color
            canvas.drawRect(
                left.toFloat(),
                top.toFloat(),
                right.toFloat(),
                bottom.toFloat(),
                paint,
            )
        }
        box(outline, l + unit, t, r - unit, b)
        box(outline, l, t + unit, r, b - unit)
        box(fill, l + unit, t + unit, r - unit, b - unit)
        box(light, l + unit, t + unit, r - unit, t + 2 * unit)
        box(shade, l + unit, b - 3 * unit, r - unit, b - unit)
    }

    override fun setAlpha(alpha: Int) = Unit

    override fun setColorFilter(filter: ColorFilter?) = Unit

    @Deprecated("Still abstract in Drawable")
    override fun getOpacity() = PixelFormat.TRANSLUCENT
}
