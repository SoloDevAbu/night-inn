package com.solodevabu.ni_blocking

import android.app.Activity
import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.withContext

/** Answers the Dart side. */
internal class AndroidAppBlocker(private val context: Context, private val activity: () -> Activity?) :
    BlockingHostApi {
    private val engine = BlockingEngine.of(context)
    private val apps = PhoneApps(context)
    private val permissions = Permissions(context)
    private val usage = UsageLog(context)

    /** Goes on with a plan whose service is gone, for example after the user stopped the app. */
    fun resume() {
        val plan = engine.current() ?: return
        if (BlockingService.running) return
        BlockingService.start(context)
        BlockingReceiver.arm(context, plan)
    }

    override suspend fun missingPermissions() = permissions.missing()

    override suspend fun requestPermission(permission: BlockingPermission) =
        permissions.request(permission, activity())

    override suspend fun usesSystemPicker() = false

    override suspend fun pickApps(chosenIds: List<String>): List<String>? = null

    override suspend fun blockableApps() = withContext(Dispatchers.IO) { apps.blockable() }

    override suspend fun appIcon(appId: String) = withContext(Dispatchers.IO) { apps.icon(appId) }

    override suspend fun start(plan: PlanMessage): BlockingStart {
        val before = engine.current()
        if (!permissions.canEverBlock()) return BlockingStart.UNSUPPORTED
        if (!permissions.canBlock()) return BlockingStart.PERMISSION_MISSING
        if (plan.untilMs <= System.currentTimeMillis()) return BlockingStart.ALREADY_OVER
        val blocked = withContext(Dispatchers.IO) { apps.blockableOf(plan.appIds) }
        if (blocked.isEmpty()) return BlockingStart.NOTHING_TO_BLOCK
        engine.begin(plan.copy(appIds = blocked))
        if (BlockingService.start(context)) return BlockingStart.STARTED
        if (before != null) engine.begin(before) else engine.stop()
        return BlockingStart.UNSUPPORTED
    }

    override suspend fun stop() = engine.stop()

    override suspend fun emergencyUnlock() = engine.unlock()

    override suspend fun activePlan(): PlanMessage? {
        resume()
        return engine.current()
    }

    override suspend fun events(nightId: String): List<EventMessage> {
        engine.current()
        return withContext(Dispatchers.IO) { engine.events(nightId) }
    }

    override suspend fun deleteEvents(nightId: String) =
        withContext(Dispatchers.IO) { engine.deleteEvents(nightId) }

    override suspend fun timeInApps(appIds: List<String>, fromMs: Long, toMs: Long) =
        withContext(Dispatchers.IO) {
            // Without apps that must stay usable, which may have changed since they were chosen.
            usage.timeIn(apps.blockableOf(appIds).toSet(), fromMs, toMs)
        }

    override fun newEvents(): Flow<EventMessage> = engine.newEvents
}
