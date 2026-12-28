package com.solodevabu.ni_sounds

import kotlinx.coroutines.flow.flowOf

/** Refuses everything, so the app can tell the user instead of failing. */
internal class UnsupportedAmbientPlayer : SoundsHostApi {
    override suspend fun play(volumes: Map<AmbientSound, Double>, notice: AmbientNotice) =
        AmbientStart.UNSUPPORTED

    override suspend fun setSleepTimer(stopAfterMs: Long?) = Unit

    override suspend fun stop() = Unit

    override fun statuses() = flowOf(StatusMessage(AmbientState.STOPPED, volumes = emptyMap()))
}
