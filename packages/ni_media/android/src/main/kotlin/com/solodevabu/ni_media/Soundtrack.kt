package com.solodevabu.ni_media

import java.io.DataInputStream
import java.io.EOFException
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** The sounds of a video, mixed when they are needed. Silence where there are none. */
internal class Soundtrack(private val cues: List<Cue>) {
    /** [audio] starts at the sample [start]. */
    class Cue(val start: Long, val audio: ShortArray)

    /** [count] samples from the sample [from] on. */
    fun read(from: Long, count: Int): ShortArray {
        val mix = IntArray(count)
        for (cue in cues) {
            val first = maxOf(from, cue.start)
            val last = minOf(from + count, cue.start + cue.audio.size)
            for (sample in first until last) {
                mix[(sample - from).toInt()] += cue.audio[(sample - cue.start).toInt()].toInt()
            }
        }
        return ShortArray(count) {
            mix[it].coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
        }
    }

    companion object {
        /** What NightSound.clipPath in ni_night promises, together with mono and 16 bits. */
        const val SAMPLE_RATE = 16_000

        fun load(cues: List<CueMessage>) = Soundtrack(
            cues.map { Cue(it.startMs * SAMPLE_RATE / 1000, readWav(File(it.path))) },
        )

        /** Throws an [IOException] for any other format, or if the file is gone. */
        fun readWav(file: File): ShortArray = try {
            DataInputStream(file.inputStream().buffered()).use(::readWav)
        } catch (_: EOFException) {
            throw IOException("The WAV file ends too early")
        }

        private fun readWav(input: DataInputStream): ShortArray {
            fun bytes(count: Int) = ByteArray(count).also(input::readFully)
            fun numbers(count: Int) = ByteBuffer.wrap(bytes(count)).order(ByteOrder.LITTLE_ENDIAN)
            fun check(isFine: Boolean) {
                if (!isFine) throw IOException("Not a 16 kHz mono 16-bit WAV file")
            }

            check(String(bytes(4)) == "RIFF")
            bytes(4)
            check(String(bytes(4)) == "WAVE")
            var hasFormat = false
            while (true) {
                val name = String(bytes(4))
                val size = numbers(4).int
                check(size in 0..MOST_BYTES)
                val body = numbers(size)
                when (name) {
                    "fmt " -> {
                        check(size >= 16)
                        val isPcm = body.getShort(0).toInt() == 1
                        val isMono = body.getShort(2).toInt() == 1
                        check(isPcm && isMono && body.getInt(4) == SAMPLE_RATE)
                        check(body.getShort(14).toInt() == Short.SIZE_BITS)
                        hasFormat = true
                    }
                    "data" -> {
                        check(hasFormat)
                        return ShortArray(size / Short.SIZE_BYTES).also(body.asShortBuffer()::get)
                    }
                }
                // Parts have an even length in the file.
                if (size % 2 == 1) bytes(1)
            }
        }

        /** Far more than a clip has, and little enough to keep in memory. */
        private const val MOST_BYTES = 10_000_000
    }
}
