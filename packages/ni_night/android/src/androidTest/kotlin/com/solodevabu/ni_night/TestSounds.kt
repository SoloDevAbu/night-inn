package com.solodevabu.ni_night

import androidx.test.platform.app.InstrumentationRegistry
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Where build.gradle.kts puts the app's model for these tests. */
internal const val TEST_MODEL = "yamnet.tflite"

/** Artificial sounds from tool/make_test_sounds.py. */
internal fun loadTestSound(name: String): ShortArray {
    val assets = InstrumentationRegistry.getInstrumentation().context.assets
    val wav = assets.open("sounds/$name.wav").use { it.readBytes() }
    val samples = ByteBuffer.wrap(wav, WavFile.HEADER_BYTES, wav.size - WavFile.HEADER_BYTES)
        .order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
    return ShortArray(samples.remaining()).also(samples::get)
}
