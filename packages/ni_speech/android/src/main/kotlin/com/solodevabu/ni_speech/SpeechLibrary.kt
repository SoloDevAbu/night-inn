package com.solodevabu.ni_speech

import android.content.res.AssetManager
import android.os.Build
import java.io.File
import java.io.IOException

/** The functions of speech_jni.cpp. */
internal object SpeechLibrary {
    /** Whether this phone can run it. Only 64-bit phones are fast enough. */
    val isAvailable: Boolean by lazy {
        try {
            System.loadLibrary(if (hasFastMath()) "ni_speech_fast" else "ni_speech")
            true
        } catch (_: UnsatisfiedLinkError) {
            false
        }
    }

    /** Returns 0 if the model cannot be loaded. */
    external fun load(assets: AssetManager, path: String): Long

    external fun transcribe(
        handle: Long,
        job: Long,
        samples: ShortArray,
        language: String?,
        fallback: String,
        threads: Int,
    ): ByteArray?

    /** Ends every job up to this number. The only one for any thread. */
    external fun cancel(lastJob: Long)

    external fun release(handle: Long)

    private fun hasFastMath() = Build.SUPPORTED_ABIS.first() == "arm64-v8a" && try {
        hasFastMath(File("/proc/cpuinfo").readText())
    } catch (_: IOException) {
        false
    }

    /**
     * Whether every core has the instructions that ni_speech_fast is built with. Using them on
     * another one would end the app.
     */
    fun hasFastMath(cpuInfo: String): Boolean {
        val cores = cpuInfo.lines().filter { it.startsWith("Features") }
            .map { it.substringAfter(':').trim().split(' ') }
        return cores.isNotEmpty() && cores.all { it.containsAll(FAST_MATH) }
    }

    private val FAST_MATH = listOf("fphp", "asimdhp", "asimddp")
}
