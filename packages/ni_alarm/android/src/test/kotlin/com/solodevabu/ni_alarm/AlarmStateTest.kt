package com.solodevabu.ni_alarm

import java.time.Instant
import java.time.ZoneId
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

internal fun plan(localTime: String = "2026-12-29T07:00", nightId: String = "night-1") =
    PlanMessage(
        nightId = nightId,
        localTime = localTime,
        rampMs = 60_000,
        snoozeMs = 300_000,
        maxSnoozes = 2,
        ringForMs = 600_000,
        vibrate = true,
        text = AlarmText("Good morning", "I'm up", "Snooze"),
    )

/** What happens over time is also checked in gentle_alarm_test.dart, against the fake. */
class AlarmStateTest {
    private val india = ZoneId.of("Asia/Kolkata")
    private val ringAt = ms("2026-12-29T01:30:00Z")
    private val scheduled = AlarmState.scheduled(plan(), india)

    private fun ms(instant: String) = Instant.parse(instant).toEpochMilli()

    private fun minutes(count: Int) = count * 60_000L

    @Test
    fun `rings at the wall time`() {
        assertEquals(scheduled, scheduled.settle(ringAt - 1, india))
        val ringing = scheduled.settle(ringAt, india)
        assertEquals(AlarmPhase.RINGING, ringing.phase)
        assertEquals(ringAt, ringing.dueMs)
        assertNull(ringing.toMessage().nextRingMs)
    }

    @Test
    fun `rings late if the phone starts in time, and is missed after that`() {
        assertEquals(AlarmPhase.RINGING, scheduled.settle(ringAt + minutes(9), india).phase)
        val missed = scheduled.settle(ringAt + minutes(10), india)
        assertEquals(AlarmPhase.NONE, missed.phase)
        assertEquals(ringAt, missed.missedMs)
        assertEquals("night-1", missed.toMessage().nightId)
        assertEquals(missed, missed.settle(ringAt + minutes(60), india))
    }

    @Test
    fun `keeps the wall time in a new time zone`() {
        val moved = scheduled.settle(ringAt - minutes(300), ZoneId.of("Europe/London"))
        assertEquals(ms("2026-12-29T07:00:00Z"), moved.dueMs)
    }

    @Test
    fun `rings at once when a new time zone skips the wall time`() {
        val now = ringAt - minutes(240)
        val ringing = scheduled.settle(now, ZoneId.of("Australia/Sydney"))
        assertEquals(AlarmPhase.RINGING, ringing.phase)
        assertEquals(now, ringing.dueMs)
    }

    @Test
    fun `is missed when the clock is set to long after it`() {
        assertEquals(ringAt, scheduled.settle(ringAt + minutes(180), india).missedMs)
    }

    @Test
    fun `comes back when a wrong clock is corrected, unless it rang or was cancelled`() {
        val missed = scheduled.settle(ringAt + minutes(180), india)
        val now = ringAt - minutes(60)
        assertEquals(scheduled, missed.settle(now, india))
        val cancelled = missed.cancel()
        assertEquals(cancelled, cancelled.settle(now, india))
        val rang = scheduled.settle(ringAt, india).settle(ringAt + minutes(10), india)
        assertEquals(rang, rang.settle(now, india))
    }

    @Test
    fun `follows daylight saving like the app does`() {
        val berlin = ZoneId.of("Europe/Berlin")
        assertEquals(ms("2027-03-28T01:30:00Z"), plan("2027-03-28T02:30").instantIn(berlin))
        assertEquals(ms("2026-10-25T00:30:00Z"), plan("2026-10-25T02:30").instantIn(berlin))
    }

    @Test
    fun `snoozes only while ringing, and only so often`() {
        assertNull(scheduled.snooze(ringAt - 1))
        var state = scheduled.settle(ringAt, india)
        for (left in listOf(1L, 0L)) {
            state = state.snooze(state.dueMs!!)!!
            assertEquals(left, state.snoozesLeft)
            state = state.settle(state.dueMs!!, india)
            assertEquals(AlarmPhase.RINGING, state.phase)
        }
        assertNull(state.snooze(state.dueMs!!))
    }

    @Test
    fun `a snooze never lasts longer than planned when the clock is turned back`() {
        val snoozed = scheduled.settle(ringAt, india).snooze(ringAt)!!
        val now = ringAt - minutes(120)
        assertEquals(now + minutes(5), snoozed.settle(now, india).dueMs)
    }

    @Test
    fun `stopping and giving up only end what has started`() {
        assertEquals(scheduled, scheduled.stop(ringAt))
        assertEquals(scheduled, scheduled.giveUp())
        val ringing = scheduled.settle(ringAt, india)
        assertEquals(ringAt + 1, ringing.stop(ringAt + 1).stoppedMs)
        assertEquals(ringAt, ringing.giveUp().missedMs)
        assertEquals(ringAt, ringing.snooze(ringAt)!!.stop(ringAt).stoppedMs)
    }

    @Test
    fun `cancelling keeps when the last alarm was stopped`() {
        assertEquals(AlarmState(), scheduled.cancel())
        val stopped = scheduled.settle(ringAt, india).stop(ringAt)
        assertEquals(stopped, stopped.cancel())
    }

    @Test
    fun `starts silent, rises slowly and stays soft in a phone call`() {
        assertEquals(0f, loudness(0, 60_000, inCall = false))
        assertEquals(0.25f, loudness(30_000, 60_000, inCall = false))
        assertEquals(1f, loudness(90_000, 60_000, inCall = false))
        assertEquals(1f, loudness(0, 0, inCall = false))
        assertEquals(0.1f, loudness(90_000, 60_000, inCall = true))
    }
}
