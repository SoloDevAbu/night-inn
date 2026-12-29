package com.solodevabu.ni_media

import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.io.path.createTempDirectory
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith

class SoundtrackTest {
    private val folder = createTempDirectory().toFile()

    @AfterTest
    fun clean() {
        folder.deleteRecursively()
    }

    private fun wav(
        vararg samples: Short,
        rate: Int = 16_000,
        channels: Int = 1,
        extra: Boolean = false,
        declared: Int = samples.size * 2,
    ): File {
        val bytes = ByteBuffer.allocate(200).order(ByteOrder.LITTLE_ENDIAN)
        bytes.put("RIFF".toByteArray()).putInt(0).put("WAVE".toByteArray())
        bytes.put("fmt ".toByteArray()).putInt(16).putShort(1).putShort(channels.toShort())
        bytes.putInt(rate).putInt(rate * 2 * channels).putShort((2 * channels).toShort())
        bytes.putShort(16)
        if (extra) bytes.put("LIST".toByteArray()).putInt(3).put(ByteArray(4))
        bytes.put("data".toByteArray()).putInt(declared)
        samples.forEach(bytes::putShort)
        val file = File(folder, "clip.wav")
        file.writeBytes(bytes.array().copyOf(bytes.position()))
        return file
    }

    @Test
    fun `reads a clip and skips parts it does not know`() {
        assertContentEquals(shortArrayOf(1, -2, 300), Soundtrack.readWav(wav(1, -2, 300)))
        assertContentEquals(shortArrayOf(5, 6), Soundtrack.readWav(wav(5, 6, extra = true)))
    }

    @Test
    fun `refuses anything else`() {
        assertFailsWith<IOException> { Soundtrack.readWav(wav(1, rate = 44_100)) }
        assertFailsWith<IOException> { Soundtrack.readWav(wav(1, 2, channels = 2)) }
        assertFailsWith<IOException> { Soundtrack.readWav(wav(1, 2, declared = 100)) }
        assertFailsWith<IOException> { Soundtrack.readWav(wav(1, declared = -4)) }
        assertFailsWith<IOException> { Soundtrack.readWav(wav(1, declared = Int.MAX_VALUE)) }
        assertFailsWith<IOException> { Soundtrack.readWav(File(folder, "gone.wav")) }
        val text = File(folder, "text.wav").apply { writeText("hello") }
        assertFailsWith<IOException> { Soundtrack.readWav(text) }
    }

    @Test
    fun `starts each sound on time, with silence around it`() {
        val clip = wav(10, 20, 30)
        val track = Soundtrack.load(listOf(CueMessage(clip.path, 1)))
        assertContentEquals(ShortArray(16), track.read(0, 16))
        assertContentEquals(shortArrayOf(0, 0, 10), track.read(14, 3))
        assertContentEquals(shortArrayOf(20, 30, 0, 0), track.read(17, 4))
    }

    @Test
    fun `mixes sounds without wrapping around`() {
        val loud = Soundtrack.Cue(0, shortArrayOf(30_000, -30_000, 5))
        val later = Soundtrack.Cue(1, shortArrayOf(-30_000, 6))
        val twice = Soundtrack(listOf(loud, loud, later))
        assertEquals(
            listOf<Short>(Short.MAX_VALUE, Short.MIN_VALUE, 16),
            twice.read(0, 3).toList(),
        )
    }
}
