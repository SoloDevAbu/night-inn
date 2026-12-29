package com.solodevabu.ni_speech

import java.io.File
import java.io.FileNotFoundException
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith

class ClipFileTest {
    private val file = File.createTempFile("clip", ".wav")

    @AfterTest
    fun cleanUp() {
        file.delete()
    }

    private fun write(audio: ByteArray) =
        file.writeBytes("RIFF".toByteArray() + ByteArray(40) + audio)

    @Test
    fun `reads the samples after the header`() {
        write(byteArrayOf(1, 0, 0xFF.toByte(), 0xFF.toByte(), 0, 0x80.toByte()))
        assertContentEquals(shortArrayOf(1, -1, Short.MIN_VALUE), ClipFile.read(file.path))
    }

    @Test
    fun `reads no more than the model hears at a time`() {
        write(ByteArray(2 * 16_000 * 40))
        assertEquals(30 * 16_000, ClipFile.read(file.path).size)
    }

    @Test
    fun `refuses what is not a clip`() {
        file.writeBytes(ByteArray(100))
        assertFailsWith<IllegalArgumentException> { ClipFile.read(file.path) }
        file.writeBytes("RIFF".toByteArray())
        assertFailsWith<IllegalArgumentException> { ClipFile.read(file.path) }
        assertFailsWith<FileNotFoundException> { ClipFile.read("/no/such/clip.wav") }
    }
}
