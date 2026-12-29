package com.solodevabu.ni_blocking

/** Adds up when one of [appIds] was in front. Wants to hear of everything in the order it came. */
internal class UseMeter(private val appIds: Set<String>) {
    private val uses = mutableListOf<UseMessage>()
    private var front: String? = null
    private var sinceMs = 0L

    fun opened(appId: String, atMs: Long) {
        // Also ends the use of an app that crashed, which the log does not say.
        if (appId !in appIds) return stopped(atMs)
        if (front == null) sinceMs = atMs
        front = appId
    }

    fun closed(appId: String, atMs: Long) {
        if (appId == front) stopped(atMs)
    }

    /** Nothing is in front any more, such as when the display goes off. */
    fun stopped(atMs: Long) {
        // The clock may have been turned back meanwhile.
        if (front != null && atMs > sinceMs) uses += UseMessage(sinceMs, atMs)
        front = null
    }

    fun finish(atMs: Long): List<UseMessage> {
        stopped(atMs)
        return uses
    }
}
