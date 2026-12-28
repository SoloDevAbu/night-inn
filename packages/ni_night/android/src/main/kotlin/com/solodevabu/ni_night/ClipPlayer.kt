package com.solodevabu.ni_night

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import kotlinx.coroutines.CompletableDeferred

/** Plays one clip at a time. Call it on the main thread. */
internal class ClipPlayer(context: Context) {
    private val audioManager = context.getSystemService(AudioManager::class.java)
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()
    private val focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
        .setAudioAttributes(attributes)
        .setOnAudioFocusChangeListener { change ->
            if (change == AudioManager.AUDIOFOCUS_LOSS ||
                change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT
            ) {
                stop()
            }
        }
        .build()

    private class Playback(val soundId: String, val player: MediaPlayer) {
        val result = CompletableDeferred<ClipPlayback>()
    }

    private var playback: Playback? = null

    /** The sound that is playing, if any. */
    val soundId: String? get() = playback?.soundId

    suspend fun play(soundId: String, file: File): ClipPlayback {
        stop()
        val player = MediaPlayer()
        val current = Playback(soundId, player)
        playback = current
        player.setOnCompletionListener { end(current, ClipPlayback.FINISHED) }
        player.setOnErrorListener { _, _, _ ->
            end(current, ClipPlayback.FAILED)
            true
        }
        player.setOnPreparedListener { it.start() }
        try {
            player.setAudioAttributes(attributes)
            FileInputStream(file).use { player.setDataSource(it.fd) }
            audioManager.requestAudioFocus(focus)
            player.prepareAsync()
        } catch (_: IOException) {
            end(current, if (file.exists()) ClipPlayback.FAILED else ClipPlayback.MISSING)
        }
        return current.result.await()
    }

    fun stop() {
        playback?.let { end(it, ClipPlayback.STOPPED) }
    }

    private fun end(ended: Playback, result: ClipPlayback) {
        if (playback !== ended) return
        playback = null
        ended.player.release()
        audioManager.abandonAudioFocusRequest(focus)
        ended.result.complete(result)
    }
}
