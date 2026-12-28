package com.solodevabu.ni_alarm

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator

/** How loud the alarm is, from 0 to 1, after it has rung for [elapsedMs]. */
internal fun loudness(elapsedMs: Long, rampMs: Long, inCall: Boolean): Float {
    val risen = if (rampMs <= 0) 1f else (elapsedMs.toFloat() / rampMs).coerceIn(0f, 1f)
    // Ears hear the first steps most, so those are the smallest.
    val volume = risen * risen
    return if (inCall) minOf(volume, IN_CALL_LOUDNESS) else volume
}

/** Loud enough to notice during a phone call, soft enough not to hurt. */
private const val IN_CALL_LOUDNESS = 0.1f

/** Plays the melody on the alarm volume, softly at first, and then vibrates as well. */
internal class Ringer(
    private val context: Context,
    private val rampMs: Long,
    private val vibrate: Boolean,
) {
    private val handler = Handler(Looper.getMainLooper())
    private val audio = context.getSystemService(AudioManager::class.java)
    @Suppress("DEPRECATION") // VibratorManager needs Android 12.
    private val vibrator = context.getSystemService(Vibrator::class.java)
    private val attributes =
        AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
    // Pauses the rain, or whatever else is playing.
    private val focus =
        AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(attributes)
            .setOnAudioFocusChangeListener {} // The alarm rings on, whoever else wants to play.
            .build()
    private val tick = Runnable { adjust() }
    private var player: MediaPlayer? = null
    private var startedAt = 0L
    private var isVibrating = false

    fun start() {
        startedAt = SystemClock.elapsedRealtime()
        audio.requestAudioFocus(focus)
        play(melody())
        adjust()
    }

    fun stop() {
        handler.removeCallbacks(tick)
        player?.release()
        player = null
        vibrator?.cancel()
        audio.abandonAudioFocusRequest(focus)
    }

    private fun melody(): Uri =
        Uri.parse("android.resource://${context.packageName}/${R.raw.ni_alarm_melody}")

    /** Falls back to the phone's own alarm sound, and then to vibrating alone. */
    private fun play(sound: Uri?) {
        player?.release()
        player = null
        val fallBack = {
            if (sound == melody()) {
                play(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM))
            } else {
                player?.release()
                player = null
                vibrateNow()
            }
        }
        if (sound == null) return fallBack()
        val next = MediaPlayer()
        player = next
        try {
            next.setAudioAttributes(attributes)
            next.setDataSource(context, sound)
            next.isLooping = true
            next.setOnErrorListener { _, _, _ ->
                fallBack()
                true
            }
            next.prepare()
            next.setVolume(0f, 0f)
            next.start()
        } catch (_: Exception) {
            // Whatever is wrong with a sound, the alarm has to go on without it.
            fallBack()
        }
    }

    private fun adjust() {
        val elapsed = SystemClock.elapsedRealtime() - startedAt
        val inCall = audio.mode != AudioManager.MODE_NORMAL
        val volume = loudness(elapsed, rampMs, inCall)
        player?.setVolume(volume, volume)
        val isRising = elapsed < rampMs
        // The soft sound alone would not wake anybody who fell asleep on the phone.
        if (!isRising && (vibrate || inCall)) vibrateNow()
        handler.postDelayed(tick, if (isRising) RISING_TICK_MS else STEADY_TICK_MS)
    }

    private fun vibrateNow() {
        if (isVibrating) return
        isVibrating = true
        val effect = VibrationEffect.createWaveform(longArrayOf(0, 400, 1600), 0)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val asAlarm = VibrationAttributes.createForUsage(VibrationAttributes.USAGE_ALARM)
            vibrator?.vibrate(effect, asAlarm)
        } else {
            @Suppress("DEPRECATION") vibrator?.vibrate(effect, attributes)
        }
    }

    private companion object {
        const val RISING_TICK_MS = 200L
        const val STEADY_TICK_MS = 1_000L
    }
}
