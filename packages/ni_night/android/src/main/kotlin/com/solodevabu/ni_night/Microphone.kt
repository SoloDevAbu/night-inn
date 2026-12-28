package com.solodevabu.ni_night

import java.io.Closeable

internal enum class MicrophoneRead {
    /** The buffer is full of new audio. */
    AUDIO,

    /** Something else has the microphone. Try again. */
    TAKEN,

    /** The user took the permission away. */
    FORBIDDEN,
}

internal interface Microphone : Closeable {
    /** Returns false if the microphone cannot be used now. */
    fun open(): Boolean

    /** Waits until [buffer] is full or the microphone turns out to be taken. */
    fun read(buffer: ShortArray): MicrophoneRead
}
