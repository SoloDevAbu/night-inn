package com.solodevabu.ni_speech

import java.io.File
import java.io.FileNotFoundException
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Reads the format that NightSound.clipPath in ni_night promises: 16 kHz mono 16-bit PCM. */
internal object ClipFile {
    private const val HEADER_BYTES = 44

    /** The model hears 30 seconds at a time, and clips are not longer. */
    private const val MOST_SAMPLES = 30 * 16_000

    /**
     * Throws [FileNotFoundException] if the clip is gone, and another IOException or
     * [IllegalArgumentException] if it cannot be read.
     */
    fun read(path: String): ShortArray {
        val most = HEADER_BYTES + MOST_SAMPLES * Short.SIZE_BYTES
        val bytes = File(path).inputStream().use { file ->
            val buffer = ByteArray(most)
            var size = 0
            while (size < most) {
                val count = file.read(buffer, size, most - size)
                if (count < 0) break
                size += count
            }
            buffer.copyOf(size)
        }
        require(bytes.size >= HEADER_BYTES && String(bytes, 0, 4, Charsets.US_ASCII) == "RIFF") {
            "Not a clip"
        }
        val samples = ByteBuffer.wrap(bytes, HEADER_BYTES, bytes.size - HEADER_BYTES)
            .order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
        return ShortArray(samples.remaining()).also(samples::get)
    }
}
