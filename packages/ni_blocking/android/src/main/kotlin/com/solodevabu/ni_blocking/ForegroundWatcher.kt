package com.solodevabu.ni_blocking

/**
 * An app that came to the front.
 *
 * @property otherAtMs When another app was last opened before it, or null if that isn't known.
 */
internal data class Opened(val appId: String, val atMs: Long, val otherAtMs: Long? = null)

/** [next], which was opened after this one, with what is known about the other apps before it. */
internal fun Opened?.followedBy(next: Opened) =
    next.copy(otherAtMs = if (this?.appId == next.appId) otherAtMs else this?.atMs)

internal enum class WatchAction {
    NOTHING,

    /** The user opened a blocked app: show the block screen and leave the app. */
    BLOCK,

    /** The app is still open although the block screen was closed: show it again. */
    BLOCK_AGAIN,

    /** The block screen is up, but the app came back behind it: leave the app. */
    LEAVE_APP,

    /** Something else needs the screen, such as a phone call. */
    HIDE,
}

/** Decides when the block screen comes and goes. */
internal class ForegroundWatcher {
    private var last: Opened? = null

    /** When the screen went away while [last] could still be a blocked app. */
    private var hiddenAtMs: Long? = null

    /** The app that the block screen is up for. */
    var blockedApp: String? = null
        private set

    /**
     * Called again and again.
     *
     * @param opened The app that came to the front last, or null if none did for a while. Then the
     *   one before is still there.
     * @param inCall Whether a phone or internet call is ringing or going on. Calls always win.
     */
    fun watch(
        opened: Opened?,
        nowMs: Long,
        inCall: Boolean,
        isBlocked: (String) -> Boolean,
        isHome: (String) -> Boolean,
    ): WatchAction {
        val before = last
        val top = opened ?: before
        last = top
        val showing = blockedApp != null
        if (inCall) {
            hiddenAtMs = nowMs
            blockedApp = null
            return if (showing) WatchAction.HIDE else WatchAction.NOTHING
        }
        if (top == null) return WatchAction.NOTHING
        if (!isBlocked(top.appId)) {
            hiddenAtMs = null
            // The home screen is where the block screen itself sends the user.
            if (!showing || isHome(top.appId)) return WatchAction.NOTHING
            blockedApp = null
            return WatchAction.HIDE
        }
        if (showing) {
            blockedApp = top.appId
            val cameBack = top.appId != before?.appId || top.atMs != before.atMs
            return if (cameBack) WatchAction.LEAVE_APP else WatchAction.NOTHING
        }
        // The user may have left the app and opened it again since the last call.
        val otherAt = top.otherAtMs
        if (top.appId != before?.appId || (otherAt != null && otherAt > before.atMs)) {
            hiddenAtMs = null
            blockedApp = top.appId
            return WatchAction.BLOCK
        }
        // Leaving an app takes a moment, and is no new attempt.
        val hiddenAt = hiddenAtMs
        if (hiddenAt != null && nowMs - hiddenAt < LEAVE_MS) return WatchAction.NOTHING
        hiddenAtMs = null
        blockedApp = top.appId
        return WatchAction.BLOCK_AGAIN
    }

    /** The block screen is gone: the user closed it, the display went off, or it did not come up. */
    fun hidden(nowMs: Long) {
        blockedApp = null
        hiddenAtMs = nowMs
    }

    private companion object {
        const val LEAVE_MS = 2_000L
    }
}
