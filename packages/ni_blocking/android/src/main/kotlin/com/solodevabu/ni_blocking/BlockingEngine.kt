package com.solodevabu.ni_blocking

import android.content.Context
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import java.io.File
import java.io.IOException
import java.util.UUID
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.channels.BufferOverflow
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow

/** The clocks of the phone. */
internal interface Clocks {
    fun wallMs(): Long

    /** Time since the phone started, asleep or not. The user cannot change it. */
    fun elapsedMs(): Long

    fun bootCount(): Int
}

/**
 * Knows the running plan and what happened, whether or not Flutter or the service is alive. One per
 * process.
 */
internal class BlockingEngine(private val store: BlockingStore, private val clocks: Clocks) {
    private val mutablePlan = MutableStateFlow(store.readPlan())
    private val mutableEvents =
        MutableSharedFlow<EventMessage>(
            extraBufferCapacity = 64,
            onBufferOverflow = BufferOverflow.DROP_OLDEST,
        )

    /** How much of the plan was used up when [usedSince] was read. */
    private var usedMs = 0L
    private var usedSince = clocks.elapsedMs()

    /** Set until [recover], if this process found a plan that an earlier one was running. */
    private var lastBeat: Heartbeat? = null
    private var mustRecover = mutablePlan.value != null

    val plan: StateFlow<PlanMessage?> = mutablePlan.asStateFlow()
    val newEvents: SharedFlow<EventMessage> = mutableEvents.asSharedFlow()

    init {
        val beat = store.readHeartbeat()
        if (mustRecover && beat != null) {
            lastBeat = beat
            usedMs = beat.usedMs
            // After a restart of the phone, the time it was off is not known.
            usedSince = if (beat.bootCount == clocks.bootCount()) beat.elapsedMs else 0
        }
        bestEffort { dropOldEvents() }
    }

    /** The running plan. Notices when it is over. */
    @Synchronized
    fun current(): PlanMessage? {
        val plan = mutablePlan.value ?: return null
        val now = clocks.wallMs()
        when {
            now >= plan.untilMs -> finish(plan, plan.untilMs)
            used() >= MAX_PLAN_MS -> finish(plan, now)
        }
        return mutablePlan.value
    }

    /** Replaces any running plan. Nothing changes if it cannot be saved. */
    @Synchronized
    fun begin(plan: PlanMessage) {
        current()
        store.writePlan(plan)
        usedMs = 0
        usedSince = clocks.elapsedMs()
        mustRecover = false
        mutablePlan.value = plan
        heartbeat()
    }

    /** Ends the plan without an event. */
    @Synchronized
    fun stop() {
        if (current() != null) clear()
    }

    @Synchronized
    fun unlock() {
        val plan = current() ?: return
        // Unlocking must work even if nothing can be saved any more.
        try {
            bestEffort { record(plan, BlockingEventKind.EMERGENCY_UNLOCK) }
        } finally {
            clear()
        }
    }

    @Synchronized
    fun attempt(appId: String) = record(BlockingEventKind.ATTEMPT, appId)

    @Synchronized
    fun interrupted() = record(BlockingEventKind.INTERRUPTED, null)

    private fun record(kind: BlockingEventKind, appId: String?) {
        val plan = current() ?: return
        bestEffort { record(plan, kind, appId) }
    }

    /**
     * Records that blocking stood still, if it did, after an earlier process was ended. [openedSince]
     * tells whether a chosen app was opened after a time on the wall clock.
     */
    @Synchronized
    fun recover(openedSince: (PlanMessage, Long) -> Boolean) {
        if (!mustRecover) return
        mustRecover = false
        val plan = current() ?: return
        val beat = lastBeat
        val restarted = beat == null || beat.bootCount != clocks.bootCount()
        if (restarted || openedSince(plan, maxOf(beat.wallMs, lastEventAt(plan)))) interrupted()
        heartbeat()
    }

    /** Notes that blocking works now. */
    @Synchronized
    fun heartbeat() {
        if (mutablePlan.value == null || mustRecover) return
        val beat = Heartbeat(clocks.wallMs(), clocks.elapsedMs(), clocks.bootCount(), used())
        bestEffort { store.writeHeartbeat(beat) }
    }

    @Synchronized fun events(nightId: String) = store.readEvents().filter { it.nightId == nightId }

    @Synchronized
    fun deleteEvents(nightId: String) =
        store.writeEvents(store.readEvents().filter { it.nightId != nightId })

    private fun lastEventAt(plan: PlanMessage) =
        try {
            events(plan.nightId).lastOrNull()?.atMs ?: 0
        } catch (_: IOException) {
            0
        }

    private fun used() = usedMs + clocks.elapsedMs() - usedSince

    private fun finish(plan: PlanMessage, atMs: Long) {
        bestEffort { record(plan, BlockingEventKind.FINISHED, atMs = atMs) }
        clear()
    }

    private fun clear() {
        try {
            bestEffort { store.deletePlan() }
        } finally {
            mustRecover = false
            mutablePlan.value = null
        }
    }

    private fun record(
        plan: PlanMessage,
        kind: BlockingEventKind,
        appId: String? = null,
        atMs: Long = clocks.wallMs(),
    ) {
        val event = EventMessage(UUID.randomUUID().toString(), plan.nightId, atMs, kind, appId)
        store.addEvent(event)
        mutableEvents.tryEmit(event)
    }

    private fun dropOldEvents() {
        val oldest = clocks.wallMs() - KEEP_EVENTS_MS
        val events = store.readEvents()
        val kept = events.filter { it.atMs >= oldest }
        if (kept.size != events.size) store.writeEvents(kept)
    }

    /** A full disk may cost an event, but must not stop blocking or, worse, unlocking. */
    private fun bestEffort(save: () -> Unit) {
        try {
            save()
        } catch (error: IOException) {
            // Only the type: the message could hold private data.
            Log.w("NiBlocking", "Could not save: ${error.javaClass.simpleName}")
        }
    }

    companion object {
        /** No night is longer. Protects against a plan made while the clock was wrong. */
        val MAX_PLAN_MS = TimeUnit.HOURS.toMillis(24)
        val KEEP_EVENTS_MS = TimeUnit.DAYS.toMillis(30)

        @Volatile private var instance: BlockingEngine? = null

        fun of(context: Context): BlockingEngine =
            instance
                ?: synchronized(this) {
                    instance ?: create(context.applicationContext).also { instance = it }
                }

        private fun create(context: Context) =
            BlockingEngine(
                BlockingStore(File(context.noBackupFilesDir, "ni_blocking")),
                object : Clocks {
                    override fun wallMs() = System.currentTimeMillis()

                    override fun elapsedMs() = SystemClock.elapsedRealtime()

                    override fun bootCount() =
                        Settings.Global.getInt(
                            context.contentResolver,
                            Settings.Global.BOOT_COUNT,
                            0,
                        )
                },
            )
    }
}
