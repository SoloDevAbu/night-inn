package com.solodevabu.ni_sounds

import kotlin.math.abs
import kotlin.math.roundToInt

/** Stereo samples, left and right in turn, whose end flows into their start. */
internal class AmbientLoop(val samples: ShortArray) {
    val frames get() = samples.size / 2
}

/** Moves from one value to another in a straight line, so nothing ever clicks. */
internal class Ramp(var value: Float) {
    private var target = value
    private var step = 0f

    val isDone get() = value == target

    fun moveTo(target: Float, frames: Long) {
        this.target = target
        step = abs(target - value) / frames.coerceAtLeast(1)
    }

    fun next(): Float {
        if (value < target) {
            value = (value + step).coerceAtMost(target)
        } else if (value > target) {
            value = (value - step).coerceAtLeast(target)
        }
        return value
    }
}

/** Adds the loops together. Not safe to use from two threads at once. */
internal class LoopMixer {
    private class Voice(val loop: AmbientLoop) {
        var frame = 0
        val gain = Ramp(0f)
    }

    private val voices = mutableListOf<Voice>()

    /** Follows starting, pausing and stopping. */
    private val presence = Ramp(0f)

    /** Follows the sleep timer. */
    private val timer = Ramp(1f)

    val isSilent get() = presence.isDone && presence.value == 0f

    fun setMix(mix: Map<AmbientLoop, Float>) {
        for (loop in mix.keys) {
            if (voices.none { it.loop === loop }) voices += Voice(loop)
        }
        for (voice in voices) voice.gain.moveTo(mix[voice.loop] ?: 0f, frames(GLIDE_MS))
    }

    fun appear() = presence.moveTo(1f, frames(APPEAR_MS))

    fun vanish() = presence.moveTo(0f, frames(VANISH_MS))

    fun fadeOut(durationMs: Long) = timer.moveTo(0f, frames(durationMs))

    fun cancelFade() = timer.moveTo(1f, frames(APPEAR_MS))

    /** Fills [out] with the next samples. */
    fun mix(out: ShortArray) {
        for (i in out.indices step 2) {
            var left = 0f
            var right = 0f
            for (index in voices.indices) {
                val voice = voices[index]
                val gain = voice.gain.next()
                left += voice.loop.samples[voice.frame * 2] * gain
                right += voice.loop.samples[voice.frame * 2 + 1] * gain
                voice.frame = (voice.frame + 1) % voice.loop.frames
            }
            // Squared, because a straight line seems to end suddenly.
            val fade = timer.next()
            val gain = presence.next() * fade * fade
            out[i] = toSample(left * gain)
            out[i + 1] = toSample(right * gain)
        }
        voices.removeAll { it.gain.isDone && it.gain.value == 0f }
    }

    private fun toSample(value: Float): Short =
        value.roundToInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()

    private fun frames(ms: Long) = ms * SAMPLE_RATE / 1000

    companion object {
        const val SAMPLE_RATE = 32_000

        private const val GLIDE_MS = 200L
        private const val APPEAR_MS = 1_500L
        private const val VANISH_MS = 300L
    }
}
