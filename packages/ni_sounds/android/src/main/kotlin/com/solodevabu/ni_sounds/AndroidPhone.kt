package com.solodevabu.ni_sounds

import android.content.Context
import android.content.Intent
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.PowerManager
import android.util.Log

internal class AndroidPhone(private val context: Context) : AmbientPhone {
    private val audio = context.getSystemService(AudioManager::class.java)
    private var focus: AudioFocusRequest? = null

    override fun takeSpeaker(onChange: (SpeakerChange) -> Unit): Boolean {
        // Android itself turns the sounds down for a short notification.
        val request =
            AudioFocusRequest
                .Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(SpeakerOutput.ATTRIBUTES)
                .setOnAudioFocusChangeListener { change ->
                    when (change) {
                        AudioManager.AUDIOFOCUS_GAIN -> onChange(SpeakerChange.BACK)
                        AudioManager.AUDIOFOCUS_LOSS -> onChange(SpeakerChange.LOST)
                        AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> onChange(SpeakerChange.LOST_FOR_A_MOMENT)
                    }
                }.build()
        if (audio.requestAudioFocus(request) != AudioManager.AUDIOFOCUS_REQUEST_GRANTED) return false
        focus = request
        return true
    }

    override fun giveSpeakerBack() {
        focus?.let(audio::abandonAudioFocusRequest)
        focus = null
    }

    override fun openOutput(onFailure: () -> Unit): AmbientOutput? =
        SpeakerOutput.open(context.getSystemService(PowerManager::class.java), onFailure)

    /**
     * An ordinary start, which works while the app is on screen. The service then
     * moves to the foreground by itself. With startForegroundService, Android
     * would crash the app if the user stopped the sounds before that.
     */
    override fun startService(): Boolean =
        try {
            context.startService(intent()) != null
        } catch (e: IllegalStateException) {
            Log.w("ni_sounds", "Android refused the service", e)
            false
        }

    override fun stopService() {
        context.stopService(intent())
    }

    private fun intent() = Intent(context, AmbientService::class.java)
}
