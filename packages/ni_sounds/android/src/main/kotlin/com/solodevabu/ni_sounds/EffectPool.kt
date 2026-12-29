package com.solodevabu.ni_sounds

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.util.Log
import io.flutter.FlutterInjector
import java.io.IOException

/**
 * Plays the short sounds of the game. It never takes the speaker from another
 * app, so music goes on. Used on the main thread.
 */
internal class EffectPool(private val context: Context) : EffectsHostApi {
    private val audio = context.getSystemService(AudioManager::class.java)
    private var pool: SoundPool? = null

    /** The number that the pool gave to each file. */
    private val numbers = mutableMapOf<String, Int>()
    private val loaded = mutableSetOf<Int>()

    override fun prepare(assets: List<String>) {
        val pool = pool ?: create().also { pool = it }
        for (asset in assets) {
            if (asset in numbers) continue
            try {
                context.assets.openFd(FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)).use {
                    numbers[asset] = pool.load(it, 1)
                }
            } catch (e: IOException) {
                // The game goes on without this sound.
                Log.w("ni_sounds", "Cannot read $asset", e)
            }
        }
    }

    private fun create(): SoundPool {
        val pool =
            SoundPool
                .Builder()
                .setMaxStreams(MAX_AT_ONCE)
                .setAudioAttributes(
                    AudioAttributes
                        .Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                ).build()
        pool.setOnLoadCompleteListener { from, number, status ->
            // An answer of an earlier pool says nothing about this one.
            if (status == 0 && from === this.pool) loaded += number
        }
        return pool
    }

    override fun play(asset: String): Boolean {
        val pool = pool ?: return false
        val number = numbers[asset] ?: return false
        if (number !in loaded || mustBeQuiet()) return false
        return pool.play(number, 1f, 1f, 1, 0, 1f) != 0
    }

    override fun release() {
        pool?.release()
        pool = null
        numbers.clear()
        loaded.clear()
    }

    /**
     * The app itself asks for no sounds at night. This also covers what it may
     * not know yet, or cannot know, such as the alarm of another app.
     */
    private fun mustBeQuiet() =
        mustBeQuiet(
            ringerMode = audio.ringerMode,
            audioMode = audio.mode,
            isRecording = audio.activeRecordingConfigurations.isNotEmpty(),
            playing = audio.activePlaybackConfigurations.map { it.audioAttributes.usage },
        )

    companion object {
        private const val MAX_AT_ONCE = 3

        /** [playing] is what each sound that plays now is for. */
        fun mustBeQuiet(ringerMode: Int, audioMode: Int, isRecording: Boolean, playing: List<Int>) =
            ringerMode != AudioManager.RINGER_MODE_NORMAL ||
                audioMode != AudioManager.MODE_NORMAL ||
                isRecording ||
                AudioAttributes.USAGE_ALARM in playing
    }
}
