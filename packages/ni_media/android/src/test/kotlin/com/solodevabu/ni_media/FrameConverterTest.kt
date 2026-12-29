package com.solodevabu.ni_media

import java.nio.ByteBuffer
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals

class FrameConverterTest {
    private val red = listOf(255, 0, 0, 255)
    private val green = listOf(0, 255, 0, 255)
    private val black = listOf(0, 0, 0, 255)
    private val white = listOf(255, 255, 255, 255)

    private fun frameOf(vararg pixels: List<Int>) =
        pixels.flatMap { it }.map { it.toByte() }.toByteArray()

    private fun ByteBuffer.at(index: Int) = get(index).toInt() and 0xFF

    private fun ByteBuffer.numbers() = List(capacity()) { at(it) }

    @Test
    fun `uses the limited BT 709 colors`() {
        val y = ByteBuffer.allocate(16)
        val u = ByteBuffer.allocate(4)
        val v = ByteBuffer.allocate(4)
        FrameConverter(2, 2, 2).convert(
            frameOf(red, green, black, white),
            Plane(y, 4, 1),
            Plane(u, 2, 1),
            Plane(v, 2, 1),
        )
        assertEquals(
            listOf(63, 63, 173, 173, 63, 63, 173, 173, 16, 16, 235, 235, 16, 16, 235, 235),
            y.numbers(),
        )
        assertEquals(listOf(102, 42, 128, 128), u.numbers())
        assertEquals(listOf(240, 26, 128, 128), v.numbers())
    }

    /** Most phones put the colors into one buffer in turn, with room at the end of each row. */
    @Test
    fun `fits colors that share a buffer, and leaves the gaps alone`() {
        val y = ByteBuffer.allocate(2 * 6)
        val both = ByteBuffer.wrap(ByteArray(6) { 7 })
        both.position(1)
        val second = both.slice()
        both.position(0)
        FrameConverter(2, 1, 2).convert(
            frameOf(red, green),
            Plane(y, 6, 1),
            Plane(both.duplicate(), 6, 2),
            Plane(second, 6, 2),
        )
        assertEquals(listOf(102, 240, 42, 26, 7, 7), both.numbers())
        assertEquals(listOf(63, 63, 173, 173, 0, 0, 63, 63, 173, 173, 0, 0), y.numbers())
    }

    @Test
    fun `takes an odd scale`() {
        val y = ByteBuffer.allocate(36)
        val u = ByteBuffer.allocate(9)
        FrameConverter(2, 2, 3).convert(
            frameOf(red, green, black, white),
            Plane(y, 6, 1),
            Plane(u, 3, 1),
            Plane(ByteBuffer.allocate(9), 3, 1),
        )
        assertContentEquals(
            intArrayOf(63, 63, 63, 173, 173, 173),
            IntArray(6) { y.at(it) },
        )
        assertEquals(listOf(102, 102, 42), List(3) { u.at(it) })
        assertEquals(16, y.at(18))
    }
}
