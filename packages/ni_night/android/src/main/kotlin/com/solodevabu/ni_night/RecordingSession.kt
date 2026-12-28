package com.solodevabu.ni_night

import java.io.IOException

internal interface Clock {
    /** What the phone's clock says. The user can change it. */
    fun wallMs(): Long

    /** Time that only goes forward, also while the phone sleeps. */
    fun steadyMs(): Long
}

/** Listens to one night, from the start until it is over or something ends it. */
internal class RecordingSession(
    private val plan: PlanMessage,
    private val store: NightStore,
    private val microphone: Microphone,
    private val classifier: SoundClassifier,
    private val clock: Clock,
    private val freeBytes: () -> Long,
    private val onState: (RecorderState) -> Unit,
) {
    val nightId: String get() = plan.nightId

    @Volatile
    private var isStopped = false

    // The steady clock decides, so that a changed clock cannot stretch the night.
    private val startedWallMs = clock.wallMs()
    private val startedSteadyMs = clock.steadyMs()

    private val trackers = listOf(SoundRules.snoring, SoundRules.speech).map(::SoundTracker)
    private var clipsLeft = emptyMap<SoundKind, Int>()

    private lateinit var report: NightStore.Report
    private var missedMs = 0L
    private var pausedAtMs: Long? = null

    /** Saves that the night has begun. Throws an [IOException] if it cannot. */
    fun begin() {
        report = store.begin(nightId, plan.untilMs, nowMs())
        missedMs = report.missedMs
        clipsLeft = CLIPS_PER_NIGHT.mapValues { (kind, most) -> most - store.clipCount(nightId, kind) }
    }

    /** Makes [run] return soon. */
    fun stop() {
        isStopped = true
        store.markStopped(nightId)
    }

    /** Blocks until recording is over. Leaves the microphone open, for the next night. */
    fun run() {
        val end = try {
            listen()
        } catch (_: IOException) {
            // Writing failed, and full storage is the only reason that private storage has.
            if (isStopped) RecordingEnd.STOPPED else RecordingEnd.STORAGE_FULL
        }
        val endMs = if (end == RecordingEnd.FINISHED) plan.untilMs else nowMs()
        addPause(endMs)
        try {
            store.finish(report.copy(missedMs = missedMs, aliveMs = endMs, endMs = endMs, end = end))
        } catch (_: IOException) {
            // Then the store works out how the night ended.
        }
    }

    private fun listen(): RecordingEnd {
        val window = ShortArray(WINDOW_SAMPLES)
        while (true) {
            if (isStopped) return endWith(RecordingEnd.STOPPED)
            if (nowMs() >= plan.untilMs) return endWith(RecordingEnd.FINISHED)

            val hop = ShortArray(HOP_SAMPLES)
            when (microphone.read(hop)) {
                MicrophoneRead.AUDIO -> {
                    resume()
                    window.copyInto(window, 0, HOP_SAMPLES)
                    hop.copyInto(window, HOP_SAMPLES)
                    detect(window, hop)
                }
                MicrophoneRead.TAKEN -> pause(window)
                MicrophoneRead.FORBIDDEN -> return endWith(RecordingEnd.PERMISSION_LOST)
            }
            if (nowMs() - report.aliveMs >= NightStore.ALIVE_EVERY_MS) {
                if (freeBytes() < KEEP_FREE_BYTES) return endWith(RecordingEnd.STORAGE_FULL)
                saveAlive()
            }
        }
    }

    private fun detect(window: ShortArray, hop: ShortArray) {
        // A night is mostly silent, and the detector costs battery.
        val scores = if (isSilent(window)) SILENCE else classifier.classify(window)
        for ((tracker, score) in trackers.zip(listOf(scores.snoring, scores.speech))) {
            tracker.add(hop, score, nowMs())?.let(::save)
        }
    }

    private fun save(sound: FoundSound) {
        val left = clipsLeft.getValue(sound.kind)
        store.add(nightId, sound, keepAudio = left > 0, plan.maxClipBytes)
        if (left > 0) clipsLeft = clipsLeft + (sound.kind to left - 1)
    }

    private fun endWith(end: RecordingEnd): RecordingEnd {
        finishSounds()
        return end
    }

    private fun finishSounds() = trackers.forEach { it.finish()?.let(::save) }

    private fun pause(window: ShortArray) {
        if (pausedAtMs != null) return
        pausedAtMs = nowMs()
        onState(RecorderState.PAUSED)
        // What comes later must not be joined to what came before.
        window.fill(0)
        finishSounds()
    }

    private fun resume() {
        if (pausedAtMs == null) return
        addPause(nowMs())
        onState(RecorderState.RECORDING)
    }

    private fun addPause(untilMs: Long) {
        val pausedAt = pausedAtMs ?: return
        pausedAtMs = null
        missedMs += (untilMs - pausedAt).coerceAtLeast(0)
    }

    private fun saveAlive() {
        val now = nowMs()
        val missedNow = pausedAtMs?.let { now - it } ?: 0
        report = report.copy(missedMs = missedMs + missedNow, aliveMs = now)
        store.save(report)
    }

    private fun nowMs() = startedWallMs + clock.steadyMs() - startedSteadyMs

    companion object {
        /** Recording stops before it fills up the phone. */
        const val KEEP_FREE_BYTES = 50_000_000L

        /** Someone who snores or talks all night, or a TV, does not need more. */
        val CLIPS_PER_NIGHT = mapOf(SoundKind.SNORING to 10, SoundKind.SPEECH to 60)

        private val SILENCE = Scores(0f, 0f)

        /** Mean square below which nobody can be heard, about -76 dB. */
        private const val SILENT_POWER = 25L

        private fun isSilent(window: ShortArray): Boolean =
            window.sumOf { it.toLong() * it } < SILENT_POWER * window.size
    }
}
