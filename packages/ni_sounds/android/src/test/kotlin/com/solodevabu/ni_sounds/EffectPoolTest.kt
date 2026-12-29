package com.solodevabu.ni_sounds

import android.media.AudioAttributes
import android.media.AudioManager
import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class EffectPoolTest {
    private fun mustBeQuiet(
        ringerMode: Int = AudioManager.RINGER_MODE_NORMAL,
        audioMode: Int = AudioManager.MODE_NORMAL,
        isRecording: Boolean = false,
        playing: List<Int> = emptyList(),
    ) = EffectPool.mustBeQuiet(ringerMode, audioMode, isRecording, playing)

    @Test
    fun `plays on an ordinary evening, also over music`() {
        assertFalse(mustBeQuiet())
        assertFalse(mustBeQuiet(playing = listOf(AudioAttributes.USAGE_MEDIA, AudioAttributes.USAGE_GAME)))
    }

    @Test
    fun `follows the silent switch of the phone`() {
        assertTrue(mustBeQuiet(ringerMode = AudioManager.RINGER_MODE_SILENT))
        assertTrue(mustBeQuiet(ringerMode = AudioManager.RINGER_MODE_VIBRATE))
    }

    @Test
    fun `keeps out of calls, recordings and alarms`() {
        assertTrue(mustBeQuiet(audioMode = AudioManager.MODE_IN_CALL))
        assertTrue(mustBeQuiet(audioMode = AudioManager.MODE_RINGTONE))
        assertTrue(mustBeQuiet(isRecording = true))
        assertTrue(mustBeQuiet(playing = listOf(AudioAttributes.USAGE_MEDIA, AudioAttributes.USAGE_ALARM)))
    }
}
