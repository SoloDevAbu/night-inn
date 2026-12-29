package com.solodevabu.ni_speech

import kotlin.test.Test
import kotlin.test.assertEquals

class WhisperEngineTest {
    private fun read(outcome: Int, text: ByteArray = byteArrayOf()) =
        WhisperEngine.read(byteArrayOf(outcome.toByte()) + text)

    @Test
    fun `reads words in any script`() {
        val words = "चाय, crème 🍲"
        assertEquals(TranscriptionMessage(text = words), read(0, words.toByteArray()))
    }

    @Test
    fun `drops half a letter at the end`() {
        val cut = "Tea ☕".toByteArray().dropLast(1).toByteArray()
        assertEquals(TranscriptionMessage(text = "Tea"), read(0, cut))
        assertEquals(
            TranscriptionMessage(problem = SpeechProblem.NO_SPEECH),
            read(0, byteArrayOf(0xE2.toByte())),
        )
    }

    @Test
    fun `knows every other outcome`() {
        val expected = listOf<SpeechProblem?>(
            SpeechProblem.NO_SPEECH,
            SpeechProblem.CANCELLED,
            SpeechProblem.FAILED,
        )
        assertEquals(expected, (1..3).map { read(it).problem })
    }

    @Test
    fun `leaves half of the cores to the rest of the phone`() {
        assertEquals(listOf(1, 1, 2, 4, 4), listOf(1, 2, 4, 8, 12).map(WhisperEngine::threads))
    }
}
