package com.solodevabu.ni_speech

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.runBlocking

class UnsupportedSpeechToTextTest {
    private val host = UnsupportedSpeechToText()

    @Test
    fun `transcribing says that speech is unsupported`() = runBlocking<Unit> {
        val result = host.transcribe("/clips/1.wav", languageCode = null)

        assertEquals(TranscriptionMessage(problem = SpeechProblem.UNSUPPORTED), result)
    }
}
