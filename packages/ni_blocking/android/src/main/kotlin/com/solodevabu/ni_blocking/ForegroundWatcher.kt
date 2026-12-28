package com.solodevabu.ni_blocking

/** An app that came to the front. */
internal data class Opened(val appId: String, val atMs: Long)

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
     * Called again and again with the app that came to the front last.
     *
     * @param inCall Whether a phone or internet call is ringing or going on. Calls always win.
     */
    fun watch(
        top: Opened?,
        nowMs: Long,
        inCall: Boolean,
        isBlocked: (String) -> Boolean,
        isHome: (String) -> Boolean,
    ): WatchAction {
        if (top == null) return WatchAction.NOTHING
        val before = last
        last = top
        val showing = blockedApp != null
        if (inCall) {
            hiddenAtMs = nowMs
            blockedApp = null
            return if (showing) WatchAction.HIDE else WatchAction.NOTHING
        }
        if (!isBlocked(top.appId)) {
            hiddenAtMs = null
            // The home screen is where the block screen itself sends the user.
            if (!showing || isHome(top.appId)) return WatchAction.NOTHING
            blockedApp = null
            return WatchAction.HIDE
        }
        if (showing) {
            blockedApp = top.appId
            return if (top != before) WatchAction.LEAVE_APP else WatchAction.NOTHING
        }
        if (top.appId != before?.appId) {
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
