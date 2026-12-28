package com.solodevabu.ni_health

import androidx.test.platform.app.InstrumentationRegistry
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.runBlocking

private const val HOUR = 3_600_000L

/** Writes, reads and deletes in the Health Connect that Android 14 has built in. */
class RealHealthConnectTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val health = ConnectSleepHealth(
        AndroidHealthPhone(context, PermissionAsker()),
        now = System::currentTimeMillis,
    )

    /** In whole hours, a day ago. */
    private val start = System.currentTimeMillis() / HOUR * HOUR - 24 * HOUR

    @BeforeTest
    fun allow() = runBlocking {
        for (permission in HealthPermission.entries) {
            instrumentation.uiAutomation.grantRuntimePermission(
                context.packageName,
                permission.connectName,
            )
        }
        assertEquals(
            PermissionsMessage(HealthPermission.entries, problem = null),
            health.grantedPermissions(),
        )
        assertEquals(null, health.deleteAllSleep())
    }

    @AfterTest
    fun cleanUp() = runBlocking { assertEquals(null, health.deleteAllSleep()) }

    private fun night(id: String, fromHour: Long, toHour: Long, awake: List<AwakeMessage>) =
        SessionMessage(
            id = id,
            startMs = start + fromHour * HOUR,
            endMs = start + toHour * HOUR,
            fromNightInn = true,
            awake = awake,
            startOffsetMinutes = 330,
            endOffsetMinutes = -180,
        )

    private suspend fun read() = health.readSleep(start, start + 24 * HOUR)

    @Test
    fun keepsOneCopyOfEachNight() = runBlocking {
        val pause = AwakeMessage(start + 2 * HOUR, start + 3 * HOUR)
        val first = night("night-1", 0, 7, listOf(pause))
        assertEquals(null, health.writeSleep(first))
        assertEquals(ReadMessage(listOf(first)), read())

        // Writing it again, longer and without the break, replaces it.
        val longer = night("night-1", 0, 8, emptyList())
        assertEquals(null, health.writeSleep(longer))
        val nap = night("night-2", 12, 13, emptyList())
        assertEquals(null, health.writeSleep(nap))
        assertEquals(ReadMessage(listOf(longer, nap)), read())

        assertEquals(null, health.deleteAllSleep())
        assertEquals(ReadMessage(emptyList()), read())
    }
}
