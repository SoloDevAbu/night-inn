package com.solodevabu.ni_speech

import java.io.FileNotFoundException
import java.io.IOException
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/**
 * Handles clips one after another on [worker], and keeps the model in memory only while there are
 * any. Called on the main thread.
 */
internal class PhoneSpeechToText(
    private val engines: SpeechEngines,
    private val worker: CoroutineDispatcher,
) : SpeechHostApi {
    /** Lets requests through in the order they came. */
    private val turn = Mutex()
    private var requests = 0
    private var cancelledThrough = 0L

    /** Only for the request whose turn it is. */
    private var engine: SpeechEngine? = null

    override suspend fun transcribe(clipPath: String, languageCode: String?): TranscriptionMessage {
        val job = ++lastJob
        requests++
        return turn.withLock {
            try {
                if (job <= cancelledThrough) return@withLock problem(SpeechProblem.CANCELLED)
                val result = withContext(worker) { work(job, clipPath, languageCode) }
                // It may have finished just before it was cancelled.
                if (job <= cancelledThrough) problem(SpeechProblem.CANCELLED) else result
            } finally {
                requests--
                if (requests == 0) withContext(worker) { closeEngine() }
            }
        }
    }

    override suspend fun cancelAll() {
        cancelledThrough = lastJob
        if (requests > 0) engines.cancel(lastJob)
    }

    private fun work(job: Long, clipPath: String, languageCode: String?): TranscriptionMessage {
        if (!engines.isAvailable) return problem(SpeechProblem.UNSUPPORTED)
        val samples = try {
            ClipFile.read(clipPath)
        } catch (_: FileNotFoundException) {
            return problem(SpeechProblem.CLIP_MISSING)
        } catch (_: IOException) {
            return problem(SpeechProblem.FAILED)
        } catch (_: IllegalArgumentException) {
            return problem(SpeechProblem.FAILED)
        }
        val engine = engine ?: engines.load()?.also { engine = it }
        return engine?.transcribe(job, samples, languageCode) ?: problem(SpeechProblem.FAILED)
    }

    private fun closeEngine() {
        engine?.close()
        engine = null
    }

    private fun problem(problem: SpeechProblem) = TranscriptionMessage(problem = problem)

    private companion object {
        /** Shared, because the native side counts for all windows of the app. */
        var lastJob = 0L
    }
}
