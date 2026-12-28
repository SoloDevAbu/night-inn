package com.solodevabu.ni_sounds

import android.annotation.SuppressLint
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.Process
import android.util.Log
import kotlin.concurrent.thread

/** Plays the mix on a thread of its own, which sleeps while nothing is heard. */
internal class SpeakerOutput private constructor(
    private var track: AudioTrack,
    private val wakeLock: PowerManager.WakeLock,
    private val onFailure: () -> Unit,
) : AmbientOutput {
    private val mixer = LoopMixer()

    /** Guards the mixer and the fields below. */
    private val lock = Object()
    private var paused = false
    private var released = false

    override fun setMix(mix: Map<AmbientLoop, Float>) = synchronized(lock) { mixer.setMix(mix) }

    override fun fadeOut(durationMs: Long) = synchronized(lock) { mixer.fadeOut(durationMs) }

    override fun cancelFade() = synchronized(lock) { mixer.cancelFade() }

    override fun pause() =
        synchronized(lock) {
            paused = true
            mixer.vanish()
        }

    override fun resume() =
        synchronized(lock) {
            paused = false
            mixer.appear()
            lock.notifyAll()
        }

    override fun release() =
        synchronized(lock) {
            released = true
            mixer.vanish()
            lock.notifyAll()
        }

    private fun start() {
        mixer.appear()
        thread(name = "ambient") {
            Process.setThreadPriority(Process.THREAD_PRIORITY_AUDIO)
            try {
                run()
            } catch (e: IllegalStateException) {
                // Such as an audio system that died and does not come back.
                Log.w(TAG, "Cannot play any more", e)
                Handler(Looper.getMainLooper()).post(onFailure)
            } finally {
                track.release()
                if (wakeLock.isHeld) wakeLock.release()
            }
        }
    }

    // Held while sounds play, which may be all night. Always given back above.
    @SuppressLint("WakelockTimeout")
    private fun run() {
        val block = ShortArray(BLOCK_FRAMES * 2)
        while (true) {
            wakeLock.acquire()
            track.play()
            while (true) {
                synchronized(lock) {
                    if (!mixer.isSilent || !(paused || released)) mixer.mix(block) else null
                } ?: break
                write(block)
            }
            // Lets the last samples out, or the fade would end in a click.
            track.stop()
            Thread.sleep(track.bufferSizeInFrames * 1000L / LoopMixer.SAMPLE_RATE)
            wakeLock.release()
            synchronized(lock) {
                while (paused && !released) lock.wait()
                if (released) return
            }
        }
    }

    private fun write(block: ShortArray) {
        val written = track.write(block, 0, block.size)
        if (written >= 0) return
        check(written == AudioTrack.ERROR_DEAD_OBJECT) { "Error $written" }
        // The audio system restarted, so the old track is useless.
        track.release()
        track = checkNotNull(createTrack()) { "No track after a restart" }
        track.play()
    }

    companion object {
        private const val TAG = "ni_sounds"
        private const val BLOCK_FRAMES = LoopMixer.SAMPLE_RATE / 10
        private const val BUFFER_BYTES = LoopMixer.SAMPLE_RATE * 3 / 10 * 4

        /** Null if this phone cannot play. [onFailure] is called on the main thread. */
        fun open(power: PowerManager, onFailure: () -> Unit): SpeakerOutput? {
            val track = createTrack() ?: return null
            val wakeLock =
                power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "NightInn:ambient").apply {
                    setReferenceCounted(false)
                }
            return SpeakerOutput(track, wakeLock, onFailure).apply { start() }
        }

        private fun createTrack(): AudioTrack? {
            val smallest =
                AudioTrack.getMinBufferSize(
                    LoopMixer.SAMPLE_RATE,
                    AudioFormat.CHANNEL_OUT_STEREO,
                    AudioFormat.ENCODING_PCM_16BIT,
                )
            return try {
                AudioTrack
                    .Builder()
                    .setAudioAttributes(ATTRIBUTES)
                    .setAudioFormat(
                        AudioFormat
                            .Builder()
                            .setSampleRate(LoopMixer.SAMPLE_RATE)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .build(),
                    ).setBufferSizeInBytes(maxOf(smallest, BUFFER_BYTES))
                    // Fewer wake-ups of the audio hardware through the night.
                    .setPerformanceMode(AudioTrack.PERFORMANCE_MODE_POWER_SAVING)
                    .build()
            } catch (e: UnsupportedOperationException) {
                Log.w(TAG, "Cannot open the speaker", e)
                null
            } catch (e: IllegalArgumentException) {
                Log.w(TAG, "Cannot open the speaker", e)
                null
            }
        }

        val ATTRIBUTES: AudioAttributes =
            AudioAttributes
                .Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build()
    }
}
