package com.solodevabu.ni_speech

/** Holds the model, which takes much memory, until it is closed. For one thread at a time. */
internal interface SpeechEngine : AutoCloseable {
    /** Jobs have rising numbers, starting at 1. */
    fun transcribe(job: Long, samples: ShortArray, languageCode: String?): TranscriptionMessage
}

internal interface SpeechEngines {
    val isAvailable: Boolean

    /** Whether there is room for the model now. */
    fun hasMemory(): Boolean

    /** Returns null if the model cannot be loaded. */
    fun load(): SpeechEngine?

    /** Ends every job up to this number, from any thread. Only if [isAvailable]. */
    fun cancel(lastJob: Long)
}
