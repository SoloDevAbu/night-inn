package com.solodevabu.ni_night

import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class WavFileTest {
    private fun samplesOf(wav: ByteArray): List<Int> {
        val data = ByteBuffer.wrap(wav, WavFile.HEADER_BYTES, wav.size - WavFile.HEADER_BYTES)
            .order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
        return List(data.remaining()) { data.get().toInt() }
    }

    @Test
    fun `the header describes 16 kHz mono 16-bit audio`() {
        val wav = WavFile.encode(ShortArray(3) { 30_000 })
        val header = ByteBuffer.wrap(wav).order(ByteOrder.LITTLE_ENDIAN)
        fun text(at: Int) = String(wav, at, 4, Charsets.US_ASCII)
        assertEquals(listOf("RIFF", "WAVE", "fmt ", "data"), listOf(0, 8, 12, 36).map(::text))
        assertEquals(wav.size - 8, header.getInt(4))
        assertEquals(16, header.getInt(16))
        assertEquals(1, header.getShort(20), "PCM")
        assertEquals(1, header.getShort(22), "channels")
        assertEquals(16_000, header.getInt(24), "samples per second")
        assertEquals(32_000, header.getInt(28), "bytes per second")
        assertEquals(2, header.getShort(32), "bytes per sample")
        assertEquals(16, header.getShort(34), "bits per sample")
        assertEquals(6, header.getInt(40))
        assertEquals(44 + 6, wav.size)
    }

    @Test
    fun `quiet clips get louder without being cut off`() {
        assertEquals(listOf(12, -120), samplesOf(WavFile.encode(shortArrayOf(1, -10))))
        val loud = samplesOf(WavFile.encode(shortArrayOf(5_000, -10_000)))
        assertTrue(loud[1] in -22_001..-21_999)
        val full = shortArrayOf(Short.MIN_VALUE, Short.MAX_VALUE)
        assertEquals(full.map { it.toInt() }, samplesOf(WavFile.encode(full)))
    }

    @Test
    fun `silence stays silent`() {
        assertEquals(listOf(0, 0), samplesOf(WavFile.encode(ShortArray(2))))
        assertEquals(WavFile.HEADER_BYTES, WavFile.encode(ShortArray(0)).size)
    }
}
