package com.solodevabu.ni_night

import kotlinx.coroutines.flow.flowOf

/** Refuses everything, so the app can tell the user instead of failing. */
internal class UnsupportedNightRecorder : NightHostApi {
    override suspend fun microphonePermission() = MicrophonePermission.DENIED

    override suspend fun requestMicrophone() = MicrophonePermission.DENIED

    override suspend fun start(plan: PlanMessage) = RecordingStart.UNSUPPORTED

    override suspend fun stop() = Unit

    override suspend fun activeNight(): String? = null

    override fun states() = flowOf(RecorderState.IDLE)

    override suspend fun report(nightId: String): ReportMessage? = null

    override suspend fun sounds(nightId: String) = emptyList<SoundMessage>()

    override suspend fun playClip(soundId: String) = ClipPlayback.UNSUPPORTED

    override suspend fun stopClip() = Unit

    override suspend fun deleteClip(soundId: String) = Unit

    override suspend fun deleteNight(nightId: String) = Unit

    override suspend fun deleteAll() = Unit
}
