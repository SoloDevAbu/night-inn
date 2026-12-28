package com.solodevabu.ni_alarm

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import java.time.ZoneId
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * The only place that changes the alarm. Everything else, such as the ringing screen, the sound and
 * the app, asks it for a change or follows [state].
 */
internal class AlarmCenter private constructor(private val context: Context) {
    private val store = AlarmStore(context)
    private val alarms = context.getSystemService(AlarmManager::class.java)
    private val notifications = context.getSystemService(NotificationManager::class.java)
    private val current = MutableStateFlow(store.load())

    /** Whether the last change is still only in memory. */
    private var isUnsaved = false

    val state: StateFlow<AlarmState> = current.asStateFlow()

    val canSchedule: Boolean
        get() = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()

    /**
     * Catches up with the clock, then makes the phone match: sets the alarm again after a restart,
     * and rings if it is time. Safe to call at any moment.
     */
    @Synchronized fun refresh() = change { it }

    @Synchronized
    fun schedule(plan: PlanMessage): AlarmScheduling {
        if (!canSchedule) return AlarmScheduling.PERMISSION_MISSING
        val next = AlarmState.scheduled(plan, ZoneId.systemDefault())
        if (next.dueMs!! <= nowMs()) return AlarmScheduling.ALREADY_PASSED
        // Only here can the user still do something about it.
        check(store.save(next)) { "The phone could not save the alarm" }
        change { next }
        return AlarmScheduling.SCHEDULED
    }

    @Synchronized fun cancel() = change { it.cancel() }

    @Synchronized
    fun snooze(): Boolean {
        var snoozed = false
        change { state -> state.snooze(nowMs())?.also { snoozed = true } ?: state }
        return snoozed
    }

    @Synchronized fun stop() = change { it.stop(nowMs()) }

    @Synchronized fun giveUp() = change { it.giveUp() }

    private fun change(edit: (AlarmState) -> AlarmState) {
        val before = current.value
        val next = edit(before.settle(nowMs(), ZoneId.systemDefault()))
        // A full phone must neither keep the alarm from ringing nor from being stopped, so this goes
        // on without saving and tries again at the next change.
        if (next != before || isUnsaved) isUnsaved = !store.save(next)
        current.value = next
        // Usually it goes with the service, but not if Android refused the service.
        if (next.phase != AlarmPhase.RINGING) notifications.cancel(AlarmNotification.ID)
        when (next.phase) {
            AlarmPhase.NONE -> alarms.cancel(wakeUp())
            AlarmPhase.SCHEDULED,
            AlarmPhase.SNOOZED -> setFor(next.dueMs!!)
            AlarmPhase.RINGING -> {
                backUp()
                ring()
            }
        }
    }

    private fun setFor(ms: Long) {
        // The app looks at the permission itself and tells the user. When it is given, the phone
        // calls AlarmReceiver, which comes back here.
        if (!canSchedule) return
        alarms.setAlarmClock(AlarmManager.AlarmClockInfo(ms, openApp()), wakeUp())
    }

    /**
     * If the phone ends the app while it rings, this starts it again. Renewed every time it goes off,
     * and replaced or removed when the ringing ends.
     */
    private fun backUp() {
        if (!canSchedule) return
        alarms.setExactAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            nowMs() + BACK_UP_MS,
            wakeUp(),
        )
    }

    private fun ring() {
        // Keeps the phone awake until the service has its own lock.
        context
            .getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "night_inn:alarm_start")
            .acquire(START_MS)
        try {
            context.startForegroundService(Intent(context, AlarmService::class.java))
        } catch (_: IllegalStateException) {
            // Android 12 and later refuse this at some moments in the background, but never when an
            // exact alarm asks for it.
            setFor(nowMs() + RETRY_MS)
        }
    }

    private fun wakeUp(): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, AlarmReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /** Behind the alarm that the phone shows on its lock screen. */
    private fun openApp(): PendingIntent? =
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
            PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }

    companion object {
        private const val START_MS = 10_000L
        private const val RETRY_MS = 1_000L
        const val BACK_UP_MS = 60_000L

        /** The phone's clock. Only tests replace it. */
        var nowMs: () -> Long = { System.currentTimeMillis() }

        private var instance: AlarmCenter? = null

        /** One for the whole process, because Flutter, the service and the screen share it. */
        @Synchronized
        fun of(context: Context): AlarmCenter =
            instance ?: AlarmCenter(context.applicationContext).also { instance = it }

        /** Plays the end of the process in tests. */
        @Synchronized
        fun forget() {
            instance = null
        }
    }
}
