package com.solodevabu.ni_night

import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import java.util.Random
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Plays a night to the real model, faster than in real life. */
class DetectorTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val root = File(context.cacheDir, "detector")
    private val classifier = YamnetClassifier.load(context.assets, TEST_MODEL)

    @AfterTest
    fun cleanUp() {
        classifier.close()
        root.deleteRecursively()
    }

    private fun hiss(seconds: Int): ShortArray {
        val random = Random(1)
        return ShortArray(seconds * SAMPLE_RATE) { (random.nextGaussian() * 30).toInt().toShort() }
    }

    private fun record(audio: ShortArray): List<SoundMessage> {
        var position = 0
        val microphone = object : Microphone {
            override fun open() = true

            override fun read(buffer: ShortArray): MicrophoneRead {
                audio.copyInto(buffer, 0, position, position + buffer.size)
                position += buffer.size
                return MicrophoneRead.AUDIO
            }

            override fun close() = Unit
        }
        val store = NightStore(File(root, "ni_night"), File(root, "recordings"))
        val session = RecordingSession(
            plan = PlanMessage(
                nightId = "night",
                untilMs = audio.size / HOP_SAMPLES * HOP_MS,
                maxClipBytes = 10_000_000,
                notice = RecordingNotice("", "", ""),
            ),
            store = store,
            microphone = microphone,
            classifier = classifier,
            clock = object : Clock {
                override fun wallMs() = position * 1000L / SAMPLE_RATE

                override fun steadyMs() = wallMs()
            },
            freeBytes = { Long.MAX_VALUE },
            onState = {},
        )
        session.begin()
        session.run()
        return store.sounds("night")
    }

    @Test
    fun tellsSnoringFromTalking() {
        val snoring = loadTestSound("snoring")
        val talking = loadTestSound("talking")
        val sounds = record(hiss(10) + snoring + hiss(20) + talking + hiss(10))

        assertEquals(listOf(SoundKind.SNORING, SoundKind.SPEECH), sounds.map { it.kind })
        val (snore, talk) = sounds
        assertTrue(snore.startMs in 9_000..12_000, "Snoring at ${snore.startMs}")
        assertTrue(talk.startMs in 40_500..43_500, "Talking at ${talk.startMs}")
        assertTrue(talk.durationMs in 4_000..8_000, "Talked for ${talk.durationMs}")
        for (sound in sounds) assertTrue(File(sound.clipPath!!).length() > 2 * SAMPLE_RATE)
    }

    @Test
    fun hearsNothingInAQuietRoom() {
        assertEquals(emptyList(), record(hiss(60)))
    }
}
