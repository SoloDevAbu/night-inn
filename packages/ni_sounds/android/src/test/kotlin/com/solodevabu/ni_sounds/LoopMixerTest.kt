package com.solodevabu.ni_sounds

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class LoopMixerTest {
    private val rate = LoopMixer.SAMPLE_RATE
    private val mixer = LoopMixer()

    private fun steady(level: Int) = AmbientLoop(ShortArray(2_000) { level.toShort() })

    /** Lets time pass and returns the last sample. */
    private fun LoopMixer.after(ms: Int): Int = ShortArray(rate / 1000 * ms * 2).also(::mix).last().toInt()

    @Test
    fun `adds the sounds up at their own volume`() {
        mixer.setMix(mapOf(steady(10_000) to 0.5f, steady(8_000) to 0.25f))
        mixer.appear()
        assertEquals(7_000, mixer.after(2_000))
    }

    @Test
    fun `clips instead of wrapping around`() {
        mixer.setMix(mapOf(steady(30_000) to 1f, steady(30_001) to 1f))
        mixer.appear()
        assertEquals(Short.MAX_VALUE.toInt(), mixer.after(2_000))
    }

    @Test
    fun `keeps the loop's order, ear by ear, across its end`() {
        val loop = AmbientLoop(ShortArray(6) { (it * 100).toShort() })
        mixer.setMix(mapOf(loop to 1f))
        mixer.appear()
        // Whole rounds, so the next sample is the first of the loop.
        mixer.mix(ShortArray(6 * rate))
        val out = ShortArray(14).also(mixer::mix)
        assertContentEquals(shortArrayOf(0, 100, 200, 300, 400, 500, 0, 100, 200, 300, 400, 500, 0, 100), out)
    }

    @Test
    fun `no change is ever sudden`() {
        val first = steady(20_000)
        val second = steady(10_000)
        var last = 0
        fun assertSmooth(ms: Int) {
            val out = ShortArray(rate / 1000 * ms * 2).also(mixer::mix)
            for (i in out.indices step 2) {
                assertTrue(abs(out[i] - last) < 20, "Jumps from $last to ${out[i]}")
                last = out[i].toInt()
            }
        }
        mixer.setMix(mapOf(first to 1f))
        mixer.appear()
        assertSmooth(2_000)
        mixer.setMix(mapOf(second to 1f))
        assertSmooth(500)
        assertEquals(10_000, last)
        mixer.vanish()
        assertSmooth(100)
        mixer.appear()
        assertSmooth(2_000)
        mixer.fadeOut(1_000)
        assertSmooth(500)
        mixer.cancelFade()
        assertSmooth(2_000)
        assertEquals(10_000, last)
        mixer.vanish()
        assertSmooth(400)
        assertTrue(mixer.isSilent)
    }

    @Test
    fun `the timer fades to silence in the time it was given`() {
        mixer.setMix(mapOf(steady(20_000) to 1f))
        mixer.appear()
        mixer.after(2_000)
        mixer.fadeOut(30_000)
        assertTrue(mixer.after(15_000) in 4_500..5_500)
        assertTrue(mixer.after(13_000) > 0)
        assertEquals(0, mixer.after(3_000))
        assertFalse(mixer.isSilent, "The player itself is still on")
    }

    @Test
    fun `a decoded file repeats without a seam, whatever the decoder left out`() {
        // Whole waves in one second, as in a file with sound from the other end.
        fun wave(frame: Int) = (10_000 * sin(2 * PI * 50 * frame / rate)).roundToInt().toShort()
        for (missing in listOf(0, 1, 700, 2_048)) {
            val file = ShortArray((rate + rate / 2 - missing) * 2) { wave(it / 2 + missing - rate / 4) }
            val loop = LoopSource.cutLoop(file)
            assertEquals(rate, loop.frames)
            for (frame in 0 until rate) {
                val next = (frame + 1) % rate
                val step = abs(loop.samples[next * 2] - loop.samples[frame * 2])
                assertTrue(step <= 100, "Jumps by $step at $frame with $missing missing")
            }
        }
    }

    @Test
    fun `refuses a file that is too short to repeat`() {
        assertFailsWith<IllegalStateException> { LoopSource.cutLoop(ShortArray(rate)) }
    }
}
