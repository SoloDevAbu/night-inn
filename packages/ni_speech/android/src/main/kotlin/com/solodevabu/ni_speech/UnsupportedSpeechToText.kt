package com.solodevabu.ni_speech

/** Refuses everything, so the app can tell the user instead of failing. */
internal class UnsupportedSpeechToText : SpeechHostApi {
    override suspend fun transcribe(clipPath: String, languageCode: String?) =
        TranscriptionMessage(problem = SpeechProblem.UNSUPPORTED)

    override suspend fun cancelAll() = Unit
}
