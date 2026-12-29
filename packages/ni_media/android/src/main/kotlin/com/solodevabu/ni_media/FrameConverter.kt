package com.solodevabu.ni_media

import java.nio.ByteBuffer

/** One of the three planes of a picture that a video encoder takes. */
internal class Plane(val buffer: ByteBuffer, val rowStride: Int, val pixelStride: Int)

/**
 * Turns frames of RGBA art pixels into the enlarged pictures that video encoders want: brightness
 * for every pixel, and color for every two by two pixels, in the BT.709 colors of HD video.
 *
 * With an even [scale] no two art pixels share a color, so the edges stay as sharp as they were.
 */
internal class FrameConverter(
    private val width: Int,
    private val height: Int,
    private val scale: Int,
) {
    private val pixels = width * height
    private val luma = ByteArray(pixels)
    private val blue = ByteArray(pixels)
    private val red = ByteArray(pixels)

    fun convert(rgba: ByteArray, y: Plane, u: Plane, v: Plane) {
        for (i in 0 until pixels) {
            val r = rgba[4 * i].toInt() and 0xFF
            val g = rgba[4 * i + 1].toInt() and 0xFF
            val b = rgba[4 * i + 2].toInt() and 0xFF
            luma[i] = (16 + ((11966 * r + 40254 * g + 4064 * b + HALF) shr 16)).toByte()
            blue[i] = (128 + ((-6596 * r - 22189 * g + 28784 * b + HALF) shr 16)).toByte()
            red[i] = (128 + ((28784 * r - 26145 * g - 2639 * b + HALF) shr 16)).toByte()
        }
        fill(y, luma, 1)
        fill(u, blue, 2)
        fill(v, red, 2)
    }

    /** Enlarges [values] into [plane], which has a value for every [step] video pixels. */
    private fun fill(plane: Plane, values: ByteArray, step: Int) {
        val columns = width * scale / step
        val rows = height * scale / step
        val stride = plane.pixelStride
        // The last value has no gap behind it, and the buffer may end there.
        val line = ByteArray((columns - 1) * stride + 1)
        val buffer = plane.buffer.duplicate()
        var drawn = -1
        for (row in 0 until rows) {
            val start = row * plane.rowStride
            val from = row * step / scale * width
            if (stride > 1) {
                // The other color can be in the gaps, and must stay.
                buffer.position(start)
                buffer.get(line)
            }
            // Without gaps, every row of the same art pixels is the same.
            if (stride > 1 || from != drawn) {
                for (column in 0 until columns) {
                    line[column * stride] = values[from + column * step / scale]
                }
                drawn = from
            }
            buffer.position(start)
            buffer.put(line)
        }
    }

    private companion object {
        const val HALF = 1 shl 15
    }
}
