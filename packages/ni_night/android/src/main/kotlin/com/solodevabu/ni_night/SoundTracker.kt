package com.solodevabu.ni_night

import kotlin.math.min

/** When a run of scores counts as one sound. */
internal data class SoundRules(
    val kind: SoundKind,
    /** A sound starts with a score of at least this. */
    val startScore: Float,
    /** Then this is enough for it to go on. */
    val keepScore: Float,
    /** Fewer hits are taken for a mistake. A short noise has two, one in each window. */
    val minHits: Int,
    /** A longer pause ends the sound. */
    val maxPauseMs: Long,
    /** A longer sound is split, so that little is lost if the phone turns off. */
    val maxLengthMs: Long,
    val maxClipMs: Long,
) {
    companion object {
        /** A snorer breathes in between, so one sound is many snores. */
        val snoring = SoundRules(
            kind = SoundKind.SNORING,
            startScore = 0.3f,
            keepScore = 0.2f,
            minHits = 4,
            maxPauseMs = 10_000,
            maxLengthMs = 600_000,
            maxClipMs = 12_000,
        )

        val speech = SoundRules(
            kind = SoundKind.SPEECH,
            startScore = 0.5f,
            keepScore = 0.3f,
            minHits = 2,
            maxPauseMs = 2_000,
            maxLengthMs = 30_000,
            maxClipMs = 30_000,
        )
    }
}

/** Turns the scores of one kind of sound into sounds with a clip. */
internal class SoundTracker(private val rules: SoundRules) {
    private class Sound(val startMs: Long, val clip: ArrayList<ShortArray>) {
        var lastHitMs = startMs
        var hopsUntilLastHit = clip.size
        var hits = 0
        var confidence = 0f
    }

    /** The newest audio, so that a clip starts just before its sound does. */
    private val recent = ArrayDeque<ShortArray>()
    private var sound: Sound? = null
    private val maxClipHops = (rules.maxClipMs / HOP_MS).toInt()

    /**
     * Takes the next [hop] of audio, which ended at [endMs], and the [score] of the window that ends
     * with it. Returns a sound if one is over now.
     */
    fun add(hop: ShortArray, score: Float, endMs: Long): FoundSound? {
        recent.addLast(hop)
        if (recent.size > HOPS_BEFORE) recent.removeFirst()

        var current = sound
        if (current == null) {
            if (score < rules.startScore) return null
            current = Sound(endMs - HOP_MS * min(recent.size, HOPS_IN_WINDOW), ArrayList(recent))
            sound = current
        } else if (current.clip.size < maxClipHops) {
            current.clip.add(hop)
        }
        if (score >= rules.keepScore) {
            current.hits++
            current.lastHitMs = endMs
            current.hopsUntilLastHit = current.clip.size
            current.confidence = maxOf(current.confidence, score)
        }
        val isOver = endMs - current.lastHitMs >= rules.maxPauseMs ||
            endMs - current.startMs >= rules.maxLengthMs
        return if (isOver) finish() else null
    }

    /** Ends the sound that is going on, because no more audio follows. */
    fun finish(): FoundSound? {
        val ended = sound ?: return null
        sound = null
        recent.clear()
        if (ended.hits < rules.minHits) return null
        // One more hop, so that the last word does not end too sharply.
        val hops = ended.clip.take(ended.hopsUntilLastHit + 1)
        val audio = ShortArray(hops.sumOf { it.size })
        var position = 0
        for (hop in hops) {
            hop.copyInto(audio, position)
            position += hop.size
        }
        return FoundSound(
            kind = rules.kind,
            startMs = ended.startMs,
            durationMs = ended.lastHitMs - ended.startMs,
            confidence = ended.confidence.coerceIn(0f, 1f),
            audio = audio,
        )
    }

    private companion object {
        const val HOPS_IN_WINDOW = 2
        const val HOPS_BEFORE = 3
    }
}
