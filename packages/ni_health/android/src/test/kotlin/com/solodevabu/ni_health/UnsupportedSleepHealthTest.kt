package com.solodevabu.ni_health

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.runBlocking

class UnsupportedSleepHealthTest {
    private val host = UnsupportedSleepHealth()

    @Test
    fun `reading and writing say that health data is unavailable`() = runBlocking<Unit> {
        val session = SessionMessage("night-1", startMs = 0, endMs = 1, fromNightInn = true)

        assertEquals(HealthAvailability.UNSUPPORTED, host.availability())
        assertEquals(HealthProblem.UNAVAILABLE, host.readSleep(0, 1).problem)
        assertEquals(HealthProblem.UNAVAILABLE, host.writeSleep(session))
        assertEquals(HealthProblem.UNAVAILABLE, host.deleteSleep("night-1"))
    }

    @Test
    fun `no permission counts as given`() = runBlocking<Unit> {
        assertEquals(emptyList(), host.requestPermissions())
    }
}
