package com.solodevabu.ni_widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.util.TypedValue
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** Pixel art and the part of it that must stay in view. */
internal class ScenePicture(
    val bitmap: Bitmap,
    val focusLeft: Int,
    val focusTop: Int,
    val focusWidth: Int,
    val focusHeight: Int,
)

internal class WidgetScene(
    val title: String,
    val message: String,
    val label: String,
    val picture: ScenePicture,
)

/**
 * Draws the widget as one picture. Android would blur the art when it enlarges it, and gives a
 * widget no way to use the app's own fonts.
 */
internal class WidgetPainter(
    context: Context,
    private val font: (String) -> Typeface = { appFont(context, it) },
) {
    private val metrics = context.resources.displayMetrics

    /** One art pixel of the sign, in whole device pixels. As in PixelMetrics. */
    private val unit = max(1, (2 * metrics.density).roundToInt())

    fun paint(scene: WidgetScene, width: Int, height: Int): Bitmap {
        val shrink = shrinkFor(width, height)
        if (shrink > 1) {
            return Bitmap.createScaledBitmap(
                paintFull(scene, width, height),
                max(1, width / shrink),
                max(1, height / shrink),
                false,
            )
        }
        return paintFull(scene, width, height)
    }

    /**
     * Android refuses a widget whose pictures hold more than one and a half screens. There is one
     * for upright and one for sideways, and more on a phone that folds.
     */
    private fun shrinkFor(width: Int, height: Int): Int {
        val most = metrics.widthPixels.toLong() * metrics.heightPixels * 2 / 5
        var shrink = 1
        while (width.toLong() * height / (shrink * shrink) > most) shrink++
        return shrink
    }

    private fun paintFull(scene: WidgetScene, width: Int, height: Int): Bitmap {
        val result = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(result)
        val inset = unit * 6
        val textWidth = max(1, width - 2 * inset)

        val titlePaint = pen("Jersey10-Regular.ttf", TITLE_SP, JERSEY_DOTS_PER_EM, LAMP)
        val messagePaint = pen("VT323-Regular.ttf", MESSAGE_SP, VT323_DOTS_PER_EM, STAR)
        val message =
            StaticLayout.Builder.obtain(
                    scene.message,
                    0,
                    scene.message.length,
                    messagePaint,
                    textWidth,
                )
                .setAlignment(Layout.Alignment.ALIGN_NORMAL)
                .setIncludePad(false)
                .setMaxLines(2)
                .setEllipsize(TextUtils.TruncateAt.END)
                .build()
        val titleHeight = titlePaint.fontMetricsInt.run { descent - ascent }
        val padding = unit * 3
        val messageOnly = message.height + 2 * padding + unit
        // On a low widget or with large text, the inn matters more than its name.
        val showsTitle = messageOnly + titleHeight <= height / 2
        val signHeight = min(height, messageOnly + if (showsTitle) titleHeight else 0)
        val signTop = height - signHeight

        drawPicture(canvas, scene.picture, width, max(1, signTop))

        val fill = Paint()
        fun rect(top: Int, bottom: Int, color: Int) {
            fill.color = color
            canvas.drawRect(0f, top.toFloat(), width.toFloat(), bottom.toFloat(), fill)
        }
        rect(signTop, height, PANEL)
        rect(signTop, signTop + unit, PANEL_LIGHT)

        var y = signTop + unit + padding
        if (showsTitle) {
            val title =
                TextUtils.ellipsize(
                    scene.title,
                    titlePaint,
                    textWidth.toFloat(),
                    TextUtils.TruncateAt.END,
                )
            canvas.drawText(
                title,
                0,
                title.length,
                inset.toFloat(),
                (y - titlePaint.fontMetricsInt.ascent).toFloat(),
                titlePaint,
            )
            y += titleHeight
        }
        canvas.save()
        canvas.translate(inset.toFloat(), y.toFloat())
        message.draw(canvas)
        canvas.restore()
        return result
    }

    /** Fills the space from the top with whole art pixels. */
    private fun drawPicture(canvas: Canvas, picture: ScenePicture, width: Int, height: Int) {
        val art = picture.bitmap
        val fits = min(width / picture.focusWidth, height / picture.focusHeight)
        val covers = max(ceilDiv(width, art.width), ceilDiv(height, art.height))
        val scale = maxOf(1, fits, covers)
        val columns = min(art.width, ceilDiv(width, scale))
        val rows = min(art.height, ceilDiv(height, scale))
        val left =
            (picture.focusLeft + (picture.focusWidth - columns) / 2)
                .coerceIn(0, art.width - columns)
        // If not all of it fits, the ground floor stays.
        val focusBottom = picture.focusTop + picture.focusHeight
        val top =
            (if (rows < picture.focusHeight) focusBottom - rows
                else picture.focusTop + (picture.focusHeight - rows) / 2)
                .coerceIn(0, art.height - rows)
        canvas.save()
        canvas.clipRect(0, 0, width, height)
        canvas.drawBitmap(
            art,
            Rect(left, top, left + columns, top + rows),
            Rect(0, height - rows * scale, columns * scale, height),
            Paint().apply { isFilterBitmap = false },
        )
        canvas.restore()
    }

    /**
     * Follows the user's text size, rounded so that each dot of the font covers whole device
     * pixels, like PixelText. Letters that the font lacks come from the phone.
     */
    private fun pen(file: String, sizeSp: Float, dotsPerEm: Float, ink: Int) =
        TextPaint().apply {
            val wanted = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, sizeSp, metrics)
            textSize = max(1, (wanted / dotsPerEm).roundToInt()) * dotsPerEm
            typeface = font(file)
            isAntiAlias = false
            color = ink
        }

    private fun ceilDiv(a: Int, b: Int) = (a + b - 1) / b

    private companion object {
        const val TITLE_SP = 20f
        const val MESSAGE_SP = 20f

        // Units per em divided by units per dot, as in PixelTextStyle.
        const val JERSEY_DOTS_PER_EM = 1400f / 75f
        const val VT323_DOTS_PER_EM = 1000f / 80f

        // From NightPalette.
        const val LAMP = 0xFFFFC857.toInt()
        const val STAR = 0xFFE8E4FF.toInt()
        const val PANEL = 0xFF2A2350.toInt()
        const val PANEL_LIGHT = 0xFF5A4C8E.toInt()
    }
}

private fun appFont(context: Context, file: String): Typeface =
    try {
        Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/$file")
    } catch (_: RuntimeException) {
        // A plain font is better than no widget. The device tests of this plugin run without the app.
        Typeface.MONOSPACE
    }
