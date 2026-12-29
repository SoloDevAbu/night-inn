package com.solodevabu.ni_speech

import android.app.ActivityManager
import android.content.Context
import java.util.Locale

/** Runs whisper.cpp with the model that the app bundles. */
internal class WhisperEngine private constructor(private val handle: Long) : SpeechEngine {
    override fun transcribe(
        job: Long,
        samples: ShortArray,
        languageCode: String?,
    ): TranscriptionMessage {
        val answer = SpeechLibrary.transcribe(
            handle,
            job,
            samples,
            languageCode,
            fallback = Locale.getDefault().language,
            threads = threads(Runtime.getRuntime().availableProcessors()),
        )
        return answer?.let(::read) ?: TranscriptionMessage(problem = SpeechProblem.FAILED)
    }

    override fun close() = SpeechLibrary.release(handle)

    class Loader(private val context: Context, private val modelAsset: String) : SpeechEngines {
        override val isAvailable get() = SpeechLibrary.isAvailable

        override fun hasMemory(): Boolean {
            val memory = ActivityManager.MemoryInfo()
            context.getSystemService(ActivityManager::class.java).getMemoryInfo(memory)
            return !memory.lowMemory && memory.availMem >= NEEDED_BYTES
        }

        override fun load(): SpeechEngine? {
            val handle = SpeechLibrary.load(context.assets, modelAsset)
            return if (handle == 0L) null else WhisperEngine(handle)
        }

        override fun cancel(lastJob: Long) = SpeechLibrary.cancel(lastJob)
    }

    companion object {
        /** The path of the Flutter asset, which the app bundles. */
        const val ASSET = "assets/models/whisper/ggml-base-q5_1.bin"

        /** The model and its working memory take about 250 MB. The rest is for the app. */
        private const val NEEDED_BYTES = 400_000_000L

        /** The slow half of the cores would only hold up the fast ones. */
        fun threads(cores: Int) = (cores / 2).coerceIn(1, 4)

        /** Reads what speech_jni.cpp returns. The order is that of Outcome in transcriber.h. */
        fun read(answer: ByteArray): TranscriptionMessage = when (answer[0].toInt()) {
            0 -> {
                // The model can stop in the middle of a letter.
                val text = String(answer, 1, answer.size - 1, Charsets.UTF_8)
                    .replace("\uFFFD", "").trim()
                if (text.isEmpty()) {
                    TranscriptionMessage(problem = SpeechProblem.NO_SPEECH)
                } else {
                    TranscriptionMessage(text = text)
                }
            }
            1 -> TranscriptionMessage(problem = SpeechProblem.NO_SPEECH)
            2 -> TranscriptionMessage(problem = SpeechProblem.CANCELLED)
            else -> TranscriptionMessage(problem = SpeechProblem.FAILED)
        }
    }
}
