package com.solodevabu.ni_night

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class SoundTrackerTest {
    private val rules = SoundRules(
        kind = SoundKind.SPEECH,
        startScore = 0.5f,
        keepScore = 0.3f,
        minHits = 2,
        maxPauseMs = 3 * HOP_MS,
        maxLengthMs = 20 * HOP_MS,
        maxClipMs = 6 * HOP_MS,
    )
    private val tracker = SoundTracker(rules)
    private var hops = 0

    /** Every sample of a hop holds the number of that hop, from 1. */
    private fun hear(score: Float): FoundSound? {
        hops++
        return tracker.add(ShortArray(HOP_SAMPLES) { hops.toShort() }, score, hops * HOP_MS)
    }

    private fun hopsIn(sound: FoundSound) =
        sound.audio.toList().chunked(HOP_SAMPLES).map { it.first().toInt() }

    @Test
    fun `a sound ends after a pause and its clip starts just before it`() {
        repeat(5) { assertNull(hear(0f)) }
        assertNull(hear(0.6f))
        assertNull(hear(0.9f))
        assertNull(hear(0f))
        assertNull(hear(0f))
        val sound = assertNotNull(hear(0f))

        // The window of the sixth hop also covers the fifth.
        assertEquals(4 * HOP_MS, sound.startMs)
        assertEquals(3 * HOP_MS, sound.durationMs)
        assertEquals(0.9f, sound.confidence)
        assertEquals(listOf(4, 5, 6, 7, 8), hopsIn(sound))
    }

    @Test
    fun `a short pause does not split a sound`() {
        listOf(0.6f, 0f, 0f, 0.4f, 0f).forEach { assertNull(hear(it)) }
        assertEquals(4 * HOP_MS, assertNotNull(tracker.finish()).durationMs)
    }

    @Test
    fun `a single hit is taken for a mistake`() {
        assertNull(hear(0.9f))
        repeat(10) { assertNull(hear(0f)) }
        assertNull(tracker.finish())
    }

    @Test
    fun `a doubtful score does not start a sound`() {
        repeat(10) { assertNull(hear(0.4f)) }
        assertNull(tracker.finish())
    }

    @Test
    fun `a long sound is split and its clip stays short`() {
        val sounds = (1..45).mapNotNull { hear(0.9f) }
        assertEquals(2, sounds.size)
        for (sound in sounds) {
            assertTrue(sound.durationMs <= rules.maxLengthMs)
            assertEquals(6, hopsIn(sound).size)
        }
        assertTrue(sounds[1].startMs >= sounds[0].startMs + sounds[0].durationMs)
    }

    @Test
    fun `sounds do not share audio`() {
        repeat(4) { hear(0.9f) }
        val first = hopsIn(assertNotNull(tracker.finish()))
        repeat(4) { hear(0.9f) }
        val second = hopsIn(assertNotNull(tracker.finish()))
        assertEquals(emptySet(), first.toSet().intersect(second.toSet()))
    }

    @Test
    fun `slow snoring counts as one sound`() {
        val snoring = SoundTracker(SoundRules.snoring)
        // A snore of about a second in every breath of about five.
        val found = (1..60).mapNotNull { hop ->
            snoring.add(ShortArray(HOP_SAMPLES), if (hop % 10 < 2) 0.6f else 0f, hop * HOP_MS)
        }
        assertEquals(emptyList(), found)
        val sound = assertNotNull(snoring.finish())
        assertTrue(sound.durationMs > 20_000)
        assertTrue(sound.audio.size <= SoundRules.snoring.maxClipMs * SAMPLE_RATE / 1000)
    }
}
