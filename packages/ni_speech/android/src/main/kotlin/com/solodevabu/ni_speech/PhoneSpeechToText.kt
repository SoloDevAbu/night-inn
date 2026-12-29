package com.solodevabu.ni_speech

import java.io.FileNotFoundException
import java.io.IOException
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/**
 * Handles clips one after another on [worker]. Keeps the model in memory for a moment after the
 * last one, because the app asks for the next clip only then. Called on the main thread, which
 * [scope] must use too.
 */
internal class PhoneSpeechToText(
    private val engines: SpeechEngines,
    private val worker: CoroutineDispatcher,
    private val scope: CoroutineScope,
) : SpeechHostApi {
    /** Lets requests through in the order they came. */
    private val turn = Mutex()
    private var requests = 0
    private var newestJob = 0L
    private var cancelledThrough = 0L

    /** Only for the request whose turn it is. */
    private var engine: SpeechEngine? = null

    override suspend fun transcribe(clipPath: String, languageCode: String?): TranscriptionMessage {
        val job = ++lastJob
        newestJob = job
        requests++
        return turn.withLock {
            try {
                if (job <= cancelledThrough) return@withLock problem(SpeechProblem.CANCELLED)
                val result = withContext(worker) { work(job, clipPath, languageCode) }
                // It may have finished just before it was cancelled.
                if (job <= cancelledThrough) problem(SpeechProblem.CANCELLED) else result
            } finally {
                requests--
                if (requests == 0) closeWhenIdle(job)
            }
        }
    }

    override suspend fun cancelAll() {
        cancelledThrough = lastJob
        // The library may not be loaded yet, if the first request has just come in.
        if (requests > 0 && engines.isAvailable) engines.cancel(lastJob)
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
        if (engine == null && !engines.hasMemory()) return problem(SpeechProblem.TOO_LITTLE_MEMORY)
        val engine = engine ?: engines.load()?.also { engine = it }
        return engine?.transcribe(job, samples, languageCode) ?: problem(SpeechProblem.FAILED)
    }

    /** Frees the memory, unless another request comes soon after [job]. */
    private fun closeWhenIdle(job: Long) {
        scope.launch {
            delay(IDLE_MS)
            turn.withLock {
                if (requests > 0 || job != newestJob) return@withLock
                withContext(worker) {
                    engine?.close()
                    engine = null
                }
            }
        }
    }

    private fun problem(problem: SpeechProblem) = TranscriptionMessage(problem = problem)

    companion object {
        const val IDLE_MS = 5_000L

        /** Shared, because the native side counts for all windows of the app. */
        private var lastJob = 0L
    }
}
