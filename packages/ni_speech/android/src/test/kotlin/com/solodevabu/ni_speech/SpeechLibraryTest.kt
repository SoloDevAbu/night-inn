package com.solodevabu.ni_speech

import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class SpeechLibraryTest {
    private fun core(features: String) = "processor\t: 0\nFeatures\t: $features\nCPU part\t: 0xd05\n\n"

    private val fast = core("fp asimd evtstrm aes crc32 atomics fphp asimdhp cpuid asimddp")
    private val slow = core("fp asimd evtstrm aes crc32 cpuid")

    @Test
    fun `needs the fast instructions on every core`() {
        assertTrue(SpeechLibrary.hasFastMath(fast + fast))
        assertFalse(SpeechLibrary.hasFastMath(fast + slow))
        assertFalse(SpeechLibrary.hasFastMath(slow))
        assertFalse(SpeechLibrary.hasFastMath(core("fp asimd fphp asimdhp")))
    }

    @Test
    fun `takes the slow way if the phone does not tell`() {
        assertFalse(SpeechLibrary.hasFastMath(""))
        assertFalse(SpeechLibrary.hasFastMath("processor\t: 0\n"))
    }
}
