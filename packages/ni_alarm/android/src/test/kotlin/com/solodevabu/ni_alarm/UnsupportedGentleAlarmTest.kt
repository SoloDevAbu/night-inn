package com.solodevabu.ni_alarm

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking

class UnsupportedGentleAlarmTest {
    private val host = UnsupportedGentleAlarm()

    @Test
    fun `scheduling says that alarms are unsupported and sets none`() = runBlocking<Unit> {
        val plan =
            PlanMessage(
                nightId = "night-1",
                localTime = "2099-01-01T07:00",
                rampMs = 60_000,
                snoozeMs = 540_000,
                maxSnoozes = 3,
                ringForMs = 600_000,
                text = AlarmText("Good morning", "Stop", "Snooze"),
            )

        assertEquals(AlarmScheduling.UNSUPPORTED, host.schedule(plan))
        assertEquals(StatusMessage(AlarmPhase.NONE, snoozesLeft = 0), host.statuses().first())
        assertFalse(host.snooze())
    }

    @Test
    fun `no permission counts as given`() = runBlocking<Unit> {
        assertEquals(AlarmPermission.entries.toSet(), host.missingPermissions().toSet())
    }
}
