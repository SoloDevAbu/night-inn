package com.solodevabu.ni_night

import kotlin.test.Test
import kotlin.test.assertEquals

/** The model itself needs Android, so an emulator test covers it. */
class YamnetClassifierTest {
    private fun loudest(level: Int): Float {
        val window = ShortArray(WINDOW_SAMPLES).also { it[7] = level.toShort() }
        return window[7] * YamnetClassifier.gainFor(window)
    }

    @Test
    fun `quiet sounds are made louder, up to a limit`() {
        assertEquals(-1f, loudest(-32_768))
        assertEquals(0.75f, loudest(24_576))
        assertEquals(0.5f, loudest(8_192))
        assertEquals(0.03125f, loudest(128))
        assertEquals(0f, loudest(0))
    }
}
