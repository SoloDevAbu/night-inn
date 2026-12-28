package com.solodevabu.ni_sounds

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking

class UnsupportedAmbientPlayerTest {
    private val host = UnsupportedAmbientPlayer()

    @Test
    fun `playing says that sounds are unsupported and stays silent`() = runBlocking<Unit> {
        val notice = AmbientNotice("Night Inn", "Rain", "Stop")

        assertEquals(AmbientStart.UNSUPPORTED, host.play(mapOf(AmbientSound.RAIN to 1.0), notice))
        assertEquals(AmbientState.STOPPED, host.statuses().first().state)
    }
}
