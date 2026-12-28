package com.solodevabu.ni_alarm

import java.time.LocalDateTime
import java.time.ZoneId

/**
 * The one alarm that the phone keeps, and every rule about it. Pure, so that no phone is needed to
 * test it. Instants are milliseconds in UTC.
 *
 * FakeGentleAlarm in Dart follows the same rules. Change both together.
 */
internal data class AlarmState(
    val phase: AlarmPhase = AlarmPhase.NONE,
    val plan: PlanMessage? = null,
    val snoozesLeft: Long = 0,
    /** When it rings next, or since when it has been ringing. */
    val dueMs: Long? = null,
    val stoppedMs: Long? = null,
    val missedMs: Long? = null,
    /** Whether it was missed without ringing, so that a corrected clock brings it back. */
    val canReturn: Boolean = false,
) {
    /** Brings the alarm up to date with the clock and the time zone. */
    fun settle(nowMs: Long, zone: ZoneId): AlarmState {
        val plan = plan ?: return this
        if (canReturn) return scheduled(plan, zone).takeIf { nowMs < it.dueMs!! } ?: this
        val before = dueMs ?: return this
        val due =
            when (phase) {
                AlarmPhase.NONE -> return this
                AlarmPhase.RINGING -> before
                // The clock may have been turned back since the snooze began.
                AlarmPhase.SNOOZED -> minOf(before, nowMs + plan.snoozeMs)
                AlarmPhase.SCHEDULED -> {
                    val wall = plan.instantIn(zone)
                    // A new time zone can jump past the wall time. The user still wants to get up.
                    if (nowMs in wall..<before) nowMs else wall
                }
            }
        return when {
            nowMs < due -> copy(dueMs = due)
            nowMs < due + plan.ringForMs -> copy(phase = AlarmPhase.RINGING, dueMs = due)
            else -> missed(due).copy(canReturn = phase == AlarmPhase.SCHEDULED)
        }
    }

    /** Null if the alarm cannot be snoozed. */
    fun snooze(nowMs: Long): AlarmState? =
        if (phase != AlarmPhase.RINGING || snoozesLeft <= 0) {
            null
        } else {
            copy(
                phase = AlarmPhase.SNOOZED,
                snoozesLeft = snoozesLeft - 1,
                dueMs = nowMs + plan!!.snoozeMs,
            )
        }

    fun stop(nowMs: Long): AlarmState =
        if (phase == AlarmPhase.RINGING || phase == AlarmPhase.SNOOZED) {
            AlarmState(plan = plan, stoppedMs = nowMs)
        } else {
            this
        }

    fun cancel(): AlarmState = 
        if (phase == AlarmPhase.NONE) copy(canReturn = false) else AlarmState()

    /** Nobody answered. */
    fun giveUp(): AlarmState = if (phase == AlarmPhase.RINGING) missed(dueMs!!) else this

    private fun missed(due: Long) = AlarmState(plan = plan, missedMs = due)

    fun toMessage() =
        StatusMessage(
            phase = phase,
            snoozesLeft = snoozesLeft,
            nightId = plan?.nightId,
            nextRingMs =
                dueMs.takeIf { phase == AlarmPhase.SCHEDULED || phase == AlarmPhase.SNOOZED },
            stoppedMs = stoppedMs,
            missedMs = missedMs,
        )

    companion object {
        fun scheduled(plan: PlanMessage, zone: ZoneId) =
            AlarmState(
                phase = AlarmPhase.SCHEDULED,
                plan = plan,
                snoozesLeft = plan.maxSnoozes,
                dueMs = plan.instantIn(zone),
            )
    }
}

/**
 * When clocks go forward and skip the time, this is as much later as they jumped. When they go back
 * and show it twice, this is the first one. LocalTimeZone in the app does the same.
 */
internal fun PlanMessage.instantIn(zone: ZoneId): Long =
    LocalDateTime.parse(localTime).atZone(zone).toInstant().toEpochMilli()
