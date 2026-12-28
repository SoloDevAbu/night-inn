package com.solodevabu.ni_alarm

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationManager
import android.content.Intent
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import androidx.test.platform.app.InstrumentationRegistry
import java.time.LocalDateTime
import java.time.ZoneId
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import org.junit.FixMethodOrder
import org.junit.runners.MethodSorters

/**
 * Lets Android itself wake the app, and shows that it accepts the service that rings.
 *
 * The order matters: a new app may not set exact alarms, and taking that permission away again would
 * end the app and these tests with it.
 */
@FixMethodOrder(MethodSorters.NAME_ASCENDING)
class RealAlarmTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val alarms = context.getSystemService(AlarmManager::class.java)
    private val notifications = context.getSystemService(NotificationManager::class.java)
    private val center
        get() = AlarmCenter.of(context)

    @BeforeTest
    fun setUp() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            shell("pm grant ${context.packageName} android.permission.POST_NOTIFICATIONS")
        }
    }

    @AfterTest
    fun tearDown() = center.cancel()

    @Test
    fun a_ringsWithoutThePermissionForExactAlarms() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            assertFalse(center.canSchedule)
        }
        // Set while the permission was still there, and due by now.
        val due = AlarmState.scheduled(planIn(seconds = -1), ZoneId.systemDefault())
        assertTrue(AlarmStore(context).save(due))
        AlarmCenter.forget()

        center.refresh()
        assertEquals(AlarmPhase.RINGING, center.state.value.phase)
        waitUntil("the service is in front", ::isInFront)

        center.stop()
        waitUntil("the service is gone") { !isInFront() }
    }

    @Test
    fun b_ringsSnoozesAndStops() {
        allowExactAlarms()
        assertEquals(AlarmScheduling.SCHEDULED, center.schedule(planIn(seconds = 8)))
        assertNotNull(alarms.nextAlarmClock)
        assertFalse(isInFront())

        waitUntil("it rings", ::isInFront)
        assertEquals(AlarmPhase.RINGING, center.state.value.phase)

        assertTrue(center.snooze())
        waitUntil("it is quiet") { !isInFront() }
        assertEquals(AlarmPhase.SNOOZED, center.state.value.phase)

        waitUntil("it rings again", ::isInFront)
        center.stop()
        waitUntil("the service is gone") { !isInFront() }
        assertNotNull(center.state.value.stoppedMs)
        assertNull(alarms.nextAlarmClock)
    }

    @Test
    fun c_ringsAgainAfterTheServiceWasLost() {
        allowExactAlarms()
        assertEquals(AlarmScheduling.SCHEDULED, center.schedule(planIn(seconds = 8)))
        waitUntil("it rings", ::isInFront)

        context.stopService(Intent(context, AlarmService::class.java))
        waitUntil("the service is gone") { !isInFront() }
        AlarmCenter.forget()

        waitUntil("the back-up starts it", ::isInFront)
        assertEquals(AlarmPhase.RINGING, center.state.value.phase)
    }

    private fun planIn(seconds: Long) =
        PlanMessage(
            nightId = "night",
            localTime = LocalDateTime.now().plusSeconds(seconds).withNano(0).toString(),
            rampMs = 1_000,
            snoozeMs = 8_000,
            maxSnoozes = 1,
            ringForMs = 600_000,
            vibrate = true,
            text = AlarmText(title = "Good morning", stopLabel = "Stop", snoozeLabel = "Snooze"),
        )

    /** Only Android sets this flag, once it has accepted the service with its type. */
    private fun isInFront(): Boolean =
        notifications.activeNotifications.any {
            it.id == AlarmNotification.ID &&
                it.notification.flags and Notification.FLAG_FOREGROUND_SERVICE != 0
        }

    private fun waitUntil(what: String, condition: () -> Boolean) {
        val end = SystemClock.elapsedRealtime() + 90_000
        while (!condition()) {
            assertTrue(SystemClock.elapsedRealtime() < end, "Waited too long until $what")
            Thread.sleep(100)
        }
    }

    private fun allowExactAlarms() {
        shell("appops set ${context.packageName} SCHEDULE_EXACT_ALARM allow")
        waitUntil("exact alarms are allowed") { center.canSchedule }
    }

    private fun shell(command: String) {
        val output = instrumentation.uiAutomation.executeShellCommand(command)
        // Reading to the end waits until the command is done.
        ParcelFileDescriptor.AutoCloseInputStream(output).use { it.readBytes() }
    }
}
