package com.solodevabu.ni_sounds

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

internal interface AmbientClock {
    /** Never jumps, so the timer survives a change of the phone's clock. */
    fun elapsedMs(): Long

    fun wallMs(): Long
}

internal interface LoopLibrary {
    /** Null if this phone cannot decode the sound. */
    suspend fun load(sound: AmbientSound): AmbientLoop?

    /** Frees the memory. */
    fun forget()
}

/** What the player needs from Android. */
internal interface AmbientPhone {
    /** Returns false if something more important has the speaker, such as a call. */
    fun takeSpeaker(onChange: (SpeakerChange) -> Unit): Boolean

    fun giveSpeakerBack()

    /** Null if this phone cannot play. [onFailure] says that it no longer can. */
    fun openOutput(onFailure: () -> Unit): AmbientOutput?

    /** Returns false if Android does not let the service start now. */
    fun startService(): Boolean

    fun stopService()
}

internal enum class SpeakerChange { LOST, LOST_FOR_A_MOMENT, BACK }

internal interface AmbientOutput {
    /** Glides to these loudness factors from 0 to 1. A loop that is left out goes silent. */
    fun setMix(mix: Map<AmbientLoop, Float>)

    fun pause()

    fun resume()

    fun fadeOut(durationMs: Long)

    fun cancelFade()

    /** Goes quiet and frees everything. */
    fun release()
}

/** Decides what plays and until when. Runs on the main thread. */
internal class AmbientController(
    private val scope: CoroutineScope,
    private val loops: LoopLibrary,
    private val phone: AmbientPhone,
    private val clock: AmbientClock,
) : SoundsHostApi {
    /** From the start of the sounds until they stop. */
    class Session(val output: AmbientOutput) {
        var volumes: Map<AmbientSound, Double> = emptyMap()
        var paused = false
        var stopsAt: StopTime? = null
        var timer: Job? = null
    }

    class StopTime(val elapsedMs: Long, val wallMs: Long)

    var session: Session? = null
        private set

    /** The words for the notice that Android shows. */
    val notice = MutableStateFlow(AmbientNotice("", "", ""))

    private val status = MutableStateFlow(STOPPED)

    /** Loading takes a moment, and calls must not overtake each other meanwhile. */
    private val calls = Mutex()

    override suspend fun play(volumes: Map<AmbientSound, Double>, notice: AmbientNotice): AmbientStart {
        // Read before waiting, because a slider sends many calls in a row.
        val playing = session
        calls.withLock {
            val mix = mutableMapOf<AmbientLoop, Float>()
            for ((sound, volume) in volumes) {
                if (volume <= 0) continue
                val loop = loops.load(sound) ?: return AmbientStart.UNSUPPORTED.also { forgetIfStopped() }
                // Ears hear loudness on a curve, so half the slider sounds half as loud.
                mix[loop] = (volume * volume).toFloat()
            }
            if (playing != null && session !== playing) {
                // The timer, a lost speaker or the notice's button ended the sounds
                // while this waited. A changed mix must not bring them back.
                forgetIfStopped()
                return AmbientStart.PLAYING
            }
            // The words come first, because the service reads them when it starts.
            this.notice.value = notice
            val session =
                session ?: when (val start = start()) {
                    AmbientStart.PLAYING -> checkNotNull(session)
                    else -> return start.also { forgetIfStopped() }
                }
            session.volumes = volumes.toMap()
            session.output.setMix(mix)
            report()
            return AmbientStart.PLAYING
        }
    }

    private fun start(): AmbientStart {
        if (!phone.takeSpeaker(::onSpeakerChange)) return AmbientStart.AUDIO_BUSY
        var opened: Session? = null
        val output = phone.openOutput(onFailure = { opened?.let(::end) })
        if (output == null) {
            phone.giveSpeakerBack()
            return AmbientStart.UNSUPPORTED
        }
        session = Session(output).also { opened = it }
        if (!phone.startService()) {
            end()
            return AmbientStart.APP_HIDDEN
        }
        return AmbientStart.PLAYING
    }

    override suspend fun setSleepTimer(stopAfterMs: Long?) {
        calls.withLock {
            val session = session ?: return
            session.output.cancelFade()
            session.stopsAt = stopAfterMs?.let { StopTime(clock.elapsedMs() + it, clock.wallMs() + it) }
            startTimer(session)
            report()
        }
    }

    private fun startTimer(session: Session) {
        session.timer?.cancel()
        session.timer = session.stopsAt?.let { scope.launch { runTimer(session, it) } }
    }

    private suspend fun runTimer(session: Session, stopsAt: StopTime) {
        delay(stopsAt.elapsedMs - FADE_MS - clock.elapsedMs())
        session.output.fadeOut(stopsAt.elapsedMs - clock.elapsedMs())
        delay(stopsAt.elapsedMs - clock.elapsedMs())
        end(session)
    }

    override suspend fun stop() = calls.withLock { end() }

    override fun statuses(): StateFlow<StatusMessage> = status

    /** Stops [ended], unless something new is playing by now. */
    fun end(ended: Session? = session) {
        if (ended == null || ended !== session) return
        session = null
        ended.timer?.cancel()
        ended.output.release()
        phone.giveSpeakerBack()
        phone.stopService()
        loops.forget()
        report()
    }

    private fun onSpeakerChange(change: SpeakerChange) {
        val session = session ?: return
        when (change) {
            SpeakerChange.LOST -> end()
            SpeakerChange.LOST_FOR_A_MOMENT -> {
                session.paused = true
                session.output.pause()
                report()
            }
            SpeakerChange.BACK -> if (session.paused) resume(session)
        }
    }

    private fun resume(session: Session) {
        val stopsAt = session.stopsAt
        if (stopsAt != null && stopsAt.elapsedMs <= clock.elapsedMs()) return end()
        session.paused = false
        session.output.resume()
        // The phone may have slept while nothing played. Waiting stands still
        // then, but the time to stop does not, so the wait starts again.
        startTimer(session)
        report()
    }

    private fun forgetIfStopped() {
        if (session == null) loops.forget()
    }

    private fun report() {
        status.value =
            session?.let {
                StatusMessage(
                    if (it.paused) AmbientState.PAUSED else AmbientState.PLAYING,
                    it.volumes,
                    it.stopsAt?.wallMs,
                )
            } ?: STOPPED
    }

    companion object {
        /** Long enough that the end does not wake a light sleeper. */
        const val FADE_MS = 30_000L

        private val STOPPED = StatusMessage(AmbientState.STOPPED, volumes = emptyMap())
    }
}
