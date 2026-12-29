package com.solodevabu.ni_speech

import java.io.File
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest

@OptIn(ExperimentalCoroutinesApi::class)
class PhoneSpeechToTextTest {
    private val clip = File.createTempFile("clip", ".wav").apply {
        writeBytes("RIFF".toByteArray() + ByteArray(40) + byteArrayOf(1, 0))
    }
    private val engines = FakeEngines()

    @AfterTest
    fun cleanUp() {
        clip.delete()
    }

    private class FakeEngines : SpeechEngines {
        override var isAvailable = true
        var hasMemory = true
        var canLoad = true
        var loaded = 0
        var closed = 0
        val languages = mutableListOf<String?>()
        var cancelled = 0L
        var whileWorking = {}

        override fun hasMemory() = hasMemory

        override fun load(): SpeechEngine? {
            if (!canLoad) return null
            loaded++
            return object : SpeechEngine {
                override fun transcribe(
                    job: Long,
                    samples: ShortArray,
                    languageCode: String?,
                ): TranscriptionMessage {
                    languages += languageCode
                    whileWorking()
                    return TranscriptionMessage(text = "$languageCode")
                }

                override fun close() {
                    closed++
                }
            }
        }

        override fun cancel(lastJob: Long) {
            if (!isAvailable) throw UnsatisfiedLinkError()
            cancelled = lastJob
        }
    }

    private fun TestScope.speech() = PhoneSpeechToText(
        engines,
        StandardTestDispatcher(testScheduler),
        backgroundScope,
    )

    private fun problem(problem: SpeechProblem) = TranscriptionMessage(problem = problem)

    @Test
    fun `handles clips in order and then frees the memory`() = runTest {
        val speech = speech()
        val results = listOf("a", "b", "c")
            .map { async(start = CoroutineStart.UNDISPATCHED) { speech.transcribe(clip.path, it) } }
            .awaitAll()
        assertEquals(listOf<String?>("a", "b", "c"), results.map { it.text })
        assertEquals(listOf<String?>("a", "b", "c"), engines.languages)
        assertEquals(1, engines.loaded)
        assertEquals(0, engines.closed)

        advanceTimeBy(PhoneSpeechToText.IDLE_MS + 1)
        assertEquals(1, engines.closed)
        speech.transcribe(clip.path, null)
        assertEquals(2, engines.loaded)
    }

    @Test
    fun `keeps the model between clips that are asked for one by one`() = runTest {
        val speech = speech()
        repeat(4) {
            speech.transcribe(clip.path, null)
            advanceTimeBy(PhoneSpeechToText.IDLE_MS - 1_000)
        }
        assertEquals(1, engines.loaded)
        assertEquals(0, engines.closed)
        advanceTimeBy(1_001)
        assertEquals(1, engines.closed)
    }

    @Test
    fun `can be cancelled on a phone that cannot run it`() = runTest {
        engines.isAvailable = false
        val speech = speech()
        val request = async(start = CoroutineStart.UNDISPATCHED) { speech.transcribe(clip.path, null) }
        speech.cancelAll()
        assertEquals(problem(SpeechProblem.CANCELLED), request.await())
    }

    @Test
    fun `cancels what runs and what waits, but nothing that comes later`() = runTest {
        val speech = speech()
        var later: TranscriptionMessage? = null
        engines.whileWorking = {
            engines.whileWorking = {}
            async(start = CoroutineStart.UNDISPATCHED) {
                speech.cancelAll()
                later = speech.transcribe(clip.path, "later")
            }
        }
        val results = List(2) {
            async(start = CoroutineStart.UNDISPATCHED) { speech.transcribe(clip.path, "early") }
        }.awaitAll()
        advanceUntilIdle()

        assertEquals(List(2) { problem(SpeechProblem.CANCELLED) }, results)
        assertTrue(engines.cancelled > 0)
        assertEquals("later", later?.text)
        assertEquals(listOf<String?>("early", "later"), engines.languages)
        assertEquals(1, engines.loaded)
    }

    @Test
    fun `says why there are no words`() = runTest {
        val speech = speech()
        assertEquals(
            problem(SpeechProblem.CLIP_MISSING),
            speech.transcribe("/no/such/clip.wav", null),
        )
        engines.hasMemory = false
        assertEquals(problem(SpeechProblem.TOO_LITTLE_MEMORY), speech.transcribe(clip.path, null))
        engines.hasMemory = true
        engines.canLoad = false
        assertEquals(problem(SpeechProblem.FAILED), speech.transcribe(clip.path, null))
        clip.writeText("text")
        assertEquals(problem(SpeechProblem.FAILED), speech.transcribe(clip.path, null))
        engines.isAvailable = false
        assertEquals(problem(SpeechProblem.UNSUPPORTED), speech.transcribe(clip.path, null))
        assertEquals(0, engines.loaded)
    }
}
