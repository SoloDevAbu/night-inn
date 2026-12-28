package com.solodevabu.ni_blocking

import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.emptyFlow

/** Refuses everything, so the app can tell the user instead of failing. */
internal class UnsupportedAppBlocker : BlockingHostApi {
    override suspend fun missingPermissions() = BlockingPermission.entries.toList()

    override suspend fun requestPermission(permission: BlockingPermission) = false

    override suspend fun usesSystemPicker() = false

    override suspend fun pickApps(chosenIds: List<String>): List<String>? = null

    override suspend fun blockableApps() = emptyList<AppMessage>()

    override suspend fun appIcon(appId: String): ByteArray? = null

    override suspend fun start(plan: PlanMessage) = BlockingStart.UNSUPPORTED

    override suspend fun stop() = Unit

    override suspend fun emergencyUnlock() = Unit

    override suspend fun activePlan(): PlanMessage? = null

    override suspend fun events(nightId: String) = emptyList<EventMessage>()

    override suspend fun deleteEvents(nightId: String) = Unit

    override fun newEvents(): Flow<EventMessage> = emptyFlow()
}
