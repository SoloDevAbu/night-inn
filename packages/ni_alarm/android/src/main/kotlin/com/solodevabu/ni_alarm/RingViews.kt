package com.solodevabu.ni_alarm

import android.content.Context
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.graphics.drawable.StateListDrawable
import android.util.TypedValue
import android.view.View
import android.widget.Button
import android.widget.TextView
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** Size of one art pixel in controls, in whole device pixels. As in PixelMetrics. */
internal fun Context.controlUnit(): Int = max(1, (2 * resources.displayMetrics.density).roundToInt())

internal class DawnView(context: Context) : View(context) {
    private val paint = Paint()
    var step = 0
        set(value) {
            if (field == value) return
            field = value
            invalidate()
        }

    init {
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    override fun onDraw(canvas: Canvas) {
        val unit = max(1, min(width / DawnScene.WIDTH, height / DawnScene.HEIGHT))
        // From the bottom up, so that the inn stands on the ground below this view.
        val rows = (height + unit - 1) / unit
        val columns = (width + unit - 1) / unit
        canvas.translate(0f, (height - rows * unit).toFloat())
        DawnScene.paint(pen(canvas, paint, unit), columns, rows, step)
    }
}

private fun pen(canvas: Canvas, paint: Paint, unit: Int) = PixelPen { x, y, width, height, color ->
    paint.color = color
    canvas.drawRect(
        (x * unit).toFloat(),
        (y * unit).toFloat(),
        ((x + width) * unit).toFloat(),
        ((y + height) * unit).toFloat(),
        paint,
    )
}

/** The colors of a button. */
internal enum class ButtonLook(val fill: Int, val light: Int, val shade: Int, val ink: Int) {
    PRIMARY(Palette.LAMP, Palette.MOON, Palette.ACTION_SHADE, Palette.OUTLINE),
    SECONDARY(Palette.WALL, Palette.STAR_DIM, Palette.WALL_SHADE, Palette.STAR),
}

/** A raised box like PixelButton draws in the app. */
private class FrameDrawable(
    private val unit: Int,
    private val look: ButtonLook,
    private val outline: Int,
    private val isPressed: Boolean,
) : Drawable() {
    private val paint = Paint()

    override fun draw(canvas: Canvas) {
        val columns = bounds.width() / unit
        val rows = bounds.height() / unit
        val top = if (isPressed) LIP else 0
        val lip = LIP - top
        canvas.save()
        canvas.translate(bounds.left.toFloat(), bounds.top.toFloat())
        val pen = pen(canvas, paint, unit)
        pen.rect(1, top, columns - 2, rows - top, outline)
        pen.rect(0, top + 1, columns, rows - top - 2, outline)
        pen.rect(1, top + 1, columns - 2, rows - top - 2, look.shade)
        pen.rect(1, top + 1, columns - 2, rows - top - 3 - lip, look.fill)
        pen.rect(1, top + 1, columns - 2, 1, look.light)
        canvas.restore()
    }

    override fun setAlpha(alpha: Int) = Unit

    override fun setColorFilter(filter: ColorFilter?) = Unit

    @Deprecated("The base class still requires it")
    override fun getOpacity() = PixelFormat.TRANSLUCENT

    private companion object {
        const val LIP = 2
    }
}

internal fun pixelButton(context: Context, look: ButtonLook, font: Typeface, onClick: () -> Unit) =
    Button(context).apply {
        val unit = context.controlUnit()
        background =
            StateListDrawable().apply {
                val pressed = intArrayOf(android.R.attr.state_pressed)
                val focused = intArrayOf(android.R.attr.state_focused)
                addState(pressed, FrameDrawable(unit, look, Palette.OUTLINE, isPressed = true))
                addState(focused, FrameDrawable(unit, look, Palette.STAR, isPressed = false))
                addState(intArrayOf(), FrameDrawable(unit, look, Palette.OUTLINE, isPressed = false))
            }
        // The shadow and capitals of the phone's own buttons do not belong here.
        stateListAnimator = null
        isAllCaps = false
        minHeight = (64 * context.resources.displayMetrics.density).roundToInt()
        setPadding(unit * 8, unit * 4, unit * 8, unit * 6)
        setPixelFont(font, 28f)
        setTextColor(look.ink)
        setOnClickListener { onClick() }
    }

/** Rounds the size so that each dot of the font covers whole device pixels, like PixelText. */
internal fun TextView.setPixelFont(font: Typeface, sizeSp: Float) {
    val wanted =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_SP,
            sizeSp,
            context.resources.displayMetrics,
        )
    val dots = max(1, (wanted / JERSEY_DOTS_PER_EM).roundToInt())
    setTextSize(TypedValue.COMPLEX_UNIT_PX, dots * JERSEY_DOTS_PER_EM)
    typeface = font
    paint.isAntiAlias = false
}

private const val JERSEY_DOTS_PER_EM = 1400f / 75f
