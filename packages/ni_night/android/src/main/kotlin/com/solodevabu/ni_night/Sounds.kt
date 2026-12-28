package com.solodevabu.ni_night

/** The detector and the clips use 16,000 samples a second, in mono. */
internal const val SAMPLE_RATE = 16_000

/** What the detector looks at in one go: 0.975 seconds. */
internal const val WINDOW_SAMPLES = 15_600

/** The detector runs once for each hop, so every sound falls into two windows. */
internal const val HOP_SAMPLES = WINDOW_SAMPLES / 2

internal const val HOP_MS = HOP_SAMPLES * 1000L / SAMPLE_RATE

/** How sure the detector is of each kind of sound, from 0 to 1. */
internal data class Scores(val snoring: Float, val speech: Float)

/** Finds sounds in [WINDOW_SAMPLES] samples. */
internal fun interface SoundClassifier {
    fun classify(window: ShortArray): Scores
}

/** A sound that is over. [audio] is the part of it that may be kept as a clip. */
internal class FoundSound(
    val kind: SoundKind,
    val startMs: Long,
    val durationMs: Long,
    val confidence: Float,
    val audio: ShortArray,
)
