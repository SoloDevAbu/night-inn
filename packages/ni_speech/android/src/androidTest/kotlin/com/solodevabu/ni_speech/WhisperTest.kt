package com.solodevabu.ni_speech

import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.delay
import kotlinx.coroutines.runBlocking

/** Lets the real model listen to real clips. */
class WhisperTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val clip = File(context.cacheDir, "clip.wav")
    private val speech = PhoneSpeechToText(
        // build.gradle.kts puts the app's model there for these tests.
        WhisperEngine.Loader(context, File(WhisperEngine.ASSET).name),
        Dispatchers.IO.limitedParallelism(1),
        CoroutineScope(Dispatchers.Main),
    )

    @AfterTest
    fun cleanUp() {
        clip.delete()
    }

    private fun use(sound: String) {
        instrumentation.context.assets.open("sounds/$sound.wav").use { from ->
            clip.outputStream().use { from.copyTo(it) }
        }
    }

    @Test
    fun hearsTheWordsAndTheLanguage() = runBlocking<Unit> {
        use("speech")
        val result = speech.transcribe(clip.path, languageCode = null)
        val text = assertNotNull(result.text, "${result.problem}").lowercase()
        assertTrue("fellow americans" in text, text)
        assertTrue("your country" in text, text)
    }

    @Test
    fun makesUpNoWordsForSnoring() = runBlocking<Unit> {
        use("snoring")
        assertEquals(
            TranscriptionMessage(problem = SpeechProblem.NO_SPEECH),
            speech.transcribe(clip.path, languageCode = null),
        )
    }

    @Test
    fun stopsInTheMiddleAndWorksAgain() = runBlocking<Unit> {
        use("speech")
        val running = async(start = CoroutineStart.UNDISPATCHED) { speech.transcribe(clip.path, "en") }
        delay(1_000)
        speech.cancelAll()
        assertEquals(TranscriptionMessage(problem = SpeechProblem.CANCELLED), running.await())
        assertNotNull(speech.transcribe(clip.path, "en").text)
    }
}
