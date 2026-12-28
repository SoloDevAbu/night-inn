package com.solodevabu.ni_night

import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.abs
import kotlin.math.roundToInt

/** Writes the format that NightSound.clipPath promises: 16 kHz mono 16-bit PCM. */
internal object WavFile {
    const val HEADER_BYTES = 44

    fun encode(audio: ShortArray): ByteArray {
        val gain = gainFor(audio)
        val dataBytes = audio.size * Short.SIZE_BYTES
        val file = ByteBuffer.allocate(HEADER_BYTES + dataBytes).order(ByteOrder.LITTLE_ENDIAN)
        file.put("RIFF".toByteArray()).putInt(HEADER_BYTES - 8 + dataBytes)
        file.put("WAVEfmt ".toByteArray()).putInt(16)
        file.putShort(1).putShort(1)
        file.putInt(SAMPLE_RATE).putInt(SAMPLE_RATE * Short.SIZE_BYTES)
        file.putShort(Short.SIZE_BYTES.toShort()).putShort(Short.SIZE_BITS.toShort())
        file.put("data".toByteArray()).putInt(dataBytes)
        for (sample in audio) file.putShort((sample * gain).roundToInt().toShort())
        return file.array()
    }

    /** A mumble from across the room is hard to hear, so quiet clips are made louder. */
    private fun gainFor(audio: ShortArray): Float {
        val peak = audio.maxOfOrNull { abs(it.toInt()) } ?: return 1f
        return if (peak == 0) 1f else (LOUD_ENOUGH / peak).coerceIn(1f, MOST_GAIN)
    }

    private const val LOUD_ENOUGH = 22_000f
    private const val MOST_GAIN = 12f
}
