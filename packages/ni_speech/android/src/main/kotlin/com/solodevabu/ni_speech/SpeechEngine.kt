package com.solodevabu.ni_speech

/** Holds the model, which takes much memory, until it is closed. For one thread at a time. */
internal interface SpeechEngine : AutoCloseable {
    /** Jobs have rising numbers, starting at 1. */
    fun transcribe(job: Long, samples: ShortArray, languageCode: String?): TranscriptionMessage
}

internal interface SpeechEngines {
    val isAvailable: Boolean

    /** Returns null if there is too little memory. */
    fun load(): SpeechEngine?

    /** Ends every job up to this number, from any thread. */
    fun cancel(lastJob: Long)
}
