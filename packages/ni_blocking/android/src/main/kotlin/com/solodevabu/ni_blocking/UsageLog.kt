package com.solodevabu.ni_blocking

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context

/** Which apps came to the front, from Android's own usage log. */
internal class UsageLog(context: Context) {
    private companion object {
        /** Nobody stays in one app for longer without a break. */
        const val LONGEST_USE_MS = 12 * 60 * 60 * 1000L
    }

    private val usage = context.getSystemService(UsageStatsManager::class.java)

    /** The app that came to the front last, or null if none did since [fromMs]. */
    fun latest(fromMs: Long, toMs: Long): Opened? {
        var latest: Opened? = null
        forEachOpened(fromMs, toMs) { latest = latest.followedBy(it) }
        return latest
    }

    fun anyOpened(appIds: Set<String>, fromMs: Long, toMs: Long): Boolean {
        var found = false
        forEachOpened(fromMs, toMs) { found = found || it.appId in appIds }
        return found
    }

    /** When any of [appIds] was in front. */
    fun timeIn(appIds: Set<String>, fromMs: Long, toMs: Long): List<UseMessage> {
        // The log only says when an app came to the front, which may have been long before.
        val events = usage.queryEvents(fromMs - LONGEST_USE_MS, toMs) ?: return emptyList()
        val meter = UseMeter(appIds, fromMs)
        val event = UsageEvents.Event()
        while (events.getNextEvent(event)) {
            @Suppress("DEPRECATION")
            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND ->
                    meter.opened(event.packageName, event.timeStamp)
                UsageEvents.Event.MOVE_TO_BACKGROUND ->
                    meter.closed(event.packageName, event.timeStamp)
                UsageEvents.Event.SCREEN_NON_INTERACTIVE,
                UsageEvents.Event.DEVICE_SHUTDOWN -> meter.stopped(event.timeStamp)
            }
        }
        return meter.finish(toMs)
    }

    private inline fun forEachOpened(fromMs: Long, toMs: Long, action: (Opened) -> Unit) {
        // Null while the phone has not been unlocked since it started.
        val events: UsageEvents = usage.queryEvents(fromMs, toMs) ?: return
        val event = UsageEvents.Event()
        while (events.getNextEvent(event)) {
            // The same number as ACTIVITY_RESUMED, which only Android 10 and later have.
            @Suppress("DEPRECATION")
            if (event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                action(Opened(event.packageName, event.timeStamp))
            }
        }
    }
}
