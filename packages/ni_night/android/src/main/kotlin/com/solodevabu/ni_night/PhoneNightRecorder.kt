package com.solodevabu.ni_night

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings

/** Answers the Dart side. Called on the main thread. */
internal class PhoneNightRecorder(
    private val context: Context,
    private val permissions: MicrophonePermissions,
) : NightHostApi {
    private val engine = RecordingEngine.get(context)
    private val player = ClipPlayer(context)

    override suspend fun microphonePermission() = permissions.current()

    override suspend fun requestMicrophone() = permissions.request()

    override suspend fun canShowNotice() = NightRecordingService.canShowNotice(context)

    override suspend fun requestNotice(): Boolean {
        permissions.requestNotice()
        return canShowNotice()
    }

    override suspend fun openAppSettings() {
        context.startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", context.packageName, null),
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    override suspend fun start(plan: PlanMessage) = engine.start(plan)

    override suspend fun stop() = engine.stop()

    override suspend fun activeNight() = engine.activeNight

    override fun states() = engine.states

    override suspend fun report(nightId: String): ReportMessage? = engine.report(nightId)?.let {
        ReportMessage(
            nightId = it.nightId,
            startMs = it.startMs,
            missedMs = it.missedMs,
            endMs = it.endMs,
            end = it.end,
        )
    }

    override suspend fun sounds(nightId: String) = engine.sounds(nightId)

    override suspend fun playClip(soundId: String): ClipPlayback {
        val file = engine.clip(soundId)
        if (file == null) {
            player.stop()
            return ClipPlayback.MISSING
        }
        return player.play(soundId, file)
    }

    override suspend fun stopClip() = player.stop()

    override suspend fun deleteClip(soundId: String) {
        if (player.soundId == soundId) player.stop()
        engine.deleteClip(soundId)
    }

    override suspend fun deleteNight(nightId: String) {
        if (engine.sounds(nightId).any { it.id == player.soundId }) player.stop()
        engine.deleteNight(nightId)
    }

    override suspend fun deleteAll() {
        player.stop()
        engine.deleteAll()
    }

    /** The app's window is gone. Recording goes on, but nobody is listening to a clip. */
    fun detach() = player.stop()
}
