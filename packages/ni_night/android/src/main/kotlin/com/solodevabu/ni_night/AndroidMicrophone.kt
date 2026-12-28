package com.solodevabu.ni_night

import android.Manifest.permission.RECORD_AUDIO
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioRecordingConfiguration
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock

/** Use from one thread at a time. */
internal class AndroidMicrophone(private val context: Context) : Microphone {
    private val audioManager = context.getSystemService(AudioManager::class.java)
    private var record: AudioRecord? = null

    /**
     * Since Android 10, an app that loses the microphone to another one goes on reading, but hears
     * only silence.
     */
    @Volatile
    private var isSilenced = false

    private val silenceWatcher = object : AudioManager.AudioRecordingCallback() {
        override fun onRecordingConfigChanged(configs: MutableList<AudioRecordingConfiguration>) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
            val session = record?.audioSessionId ?: return
            isSilenced = configs.any { it.clientAudioSessionId == session && it.isClientSilenced }
        }
    }

    // Checked with isAllowed.
    @SuppressLint("MissingPermission")
    override fun open(): Boolean {
        if (record != null) return true
        if (!isAllowed() || isInCall()) return false
        val smallest = AudioRecord.getMinBufferSize(SAMPLE_RATE, CHANNEL, ENCODING)
        if (smallest <= 0) return false
        val opened = try {
            AudioRecord(
                // Without the noise reduction that calls use, which removes snoring.
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                SAMPLE_RATE,
                CHANNEL,
                ENCODING,
                maxOf(smallest, BUFFER_BYTES),
            )
        } catch (_: IllegalArgumentException) {
            return false
        } catch (_: SecurityException) {
            return false
        }
        if (opened.state == AudioRecord.STATE_INITIALIZED) {
            try {
                opened.startRecording()
            } catch (_: IllegalStateException) {
                // Checked below.
            }
        }
        if (opened.recordingState != AudioRecord.RECORDSTATE_RECORDING) {
            opened.release()
            return false
        }
        isSilenced = false
        record = opened
        audioManager.registerAudioRecordingCallback(silenceWatcher, Handler(Looper.getMainLooper()))
        // The watcher hears only of changes from now on.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            opened.activeRecordingConfiguration?.isClientSilenced == true
        ) {
            isSilenced = true
        }
        return true
    }

    override fun read(buffer: ShortArray): MicrophoneRead {
        if (record == null) {
            if (!isAllowed()) return MicrophoneRead.FORBIDDEN
            if (!open()) {
                SystemClock.sleep(RETRY_MS)
                return MicrophoneRead.TAKEN
            }
        }
        val record = checkNotNull(record)
        var filled = 0
        var emptyReads = 0
        while (filled < buffer.size) {
            // Not a blocking read, which could wait forever and keep the night from ending.
            val count =
                record.read(buffer, filled, buffer.size - filled, AudioRecord.READ_NON_BLOCKING)
            // Before Android 10, nothing else keeps a call out of the clips. It also frees the
            // microphone for the call.
            if (isInCall()) {
                close()
                return MicrophoneRead.TAKEN
            }
            if (count > 0) {
                filled += count
                emptyReads = 0
            }
            if (count < 0 || emptyReads++ >= MAX_EMPTY_READS) {
                close()
                return MicrophoneRead.TAKEN
            }
            if (filled < buffer.size) SystemClock.sleep(POLL_MS)
        }
        return if (isSilenced) MicrophoneRead.TAKEN else MicrophoneRead.AUDIO
    }

    override fun close() {
        val record = record ?: return
        this.record = null
        audioManager.unregisterAudioRecordingCallback(silenceWatcher)
        record.release()
    }

    private fun isInCall() = when (audioManager.mode) {
        AudioManager.MODE_IN_CALL, AudioManager.MODE_IN_COMMUNICATION -> true
        else -> false
    }

    private fun isAllowed() =
        context.checkSelfPermission(RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    private companion object {
        const val CHANNEL = AudioFormat.CHANNEL_IN_MONO
        const val ENCODING = AudioFormat.ENCODING_PCM_16BIT

        /** Four seconds, so that nothing is lost while the phone is busy. */
        const val BUFFER_BYTES = 4 * SAMPLE_RATE * Short.SIZE_BYTES
        const val POLL_MS = 200L
        const val MAX_EMPTY_READS = 15
        const val RETRY_MS = 2_000L
    }
}
