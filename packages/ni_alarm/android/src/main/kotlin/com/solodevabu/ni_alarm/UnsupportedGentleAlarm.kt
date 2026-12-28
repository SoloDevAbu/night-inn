package com.solodevabu.ni_alarm

import kotlinx.coroutines.flow.flowOf

/** Refuses everything, so the app can tell the user instead of failing. */
internal class UnsupportedGentleAlarm : AlarmHostApi {
    override suspend fun missingPermissions() = AlarmPermission.entries.toList()

    override suspend fun requestPermission(permission: AlarmPermission) = false

    override suspend fun schedule(plan: PlanMessage) = AlarmScheduling.UNSUPPORTED

    override suspend fun cancel() = Unit

    override suspend fun snooze() = false

    override suspend fun stop() = Unit

    override fun statuses() = flowOf(StatusMessage(AlarmPhase.NONE, snoozesLeft = 0))
}
