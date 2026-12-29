package com.solodevabu.ni_blocking

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class ForegroundWatcherTest {
    private val watcher = ForegroundWatcher()
    private var now = 0L
    private var top: Opened? = null

    /**
     * Half a second passes, in which [app] may come to the front. Like the service, this knows only
     * apps that did so in the last ten seconds.
     */
    private fun look(app: String? = null, inCall: Boolean = false): WatchAction {
        now += 500
        if (app != null) top = Opened(app, now)
        val recent = top?.takeIf { now - it.atMs <= 10_000 }
        return watch(recent, inCall)
    }

    /** What the usage log gives for apps opened one after another, at 1, 2, 3 and so on. */
    private fun latest(vararg apps: String) =
        apps.foldIndexed(null as Opened?) { index, latest, app ->
            latest.followedBy(Opened(app, index + 1L))
        }

    @Test
    fun `the log tells when another app was opened before the latest one`() {
        assertNull(latest())
        assertEquals(Opened(REELS, 1, otherAtMs = null), latest(REELS))
        assertEquals(Opened(REELS, 2, otherAtMs = null), latest(REELS, REELS))
        assertEquals(Opened(REELS, 3, otherAtMs = 2), latest(REELS, HOME, REELS))
        assertEquals(Opened(REELS, 4, otherAtMs = 2), latest(REELS, HOME, REELS, REELS))
        assertEquals(Opened(HOME, 4, otherAtMs = 3), latest(REELS, HOME, REELS, HOME))
    }

    private fun watch(opened: Opened?, inCall: Boolean = false) =
        watcher.watch(opened, now, inCall, { it in BLOCKED }, { it == HOME })

    @Test
    fun `other apps are left alone`() {
        assertEquals(WatchAction.NOTHING, look())
        assertEquals(WatchAction.NOTHING, look("mail"))
        assertEquals(WatchAction.NOTHING, look(HOME))
        assertNull(watcher.blockedApp)
    }

    @Test
    fun `a blocked app is one attempt, however long the screen stays`() {
        assertEquals(WatchAction.BLOCK, look(REELS))
        assertEquals(WatchAction.NOTHING, look())
        assertEquals(WatchAction.NOTHING, look(HOME))
        assertEquals(WatchAction.NOTHING, look())
        assertEquals(REELS, watcher.blockedApp)
    }

    @Test
    fun `an app that comes back behind the block screen is left again`() {
        look(REELS)
        look(HOME)
        assertEquals(WatchAction.LEAVE_APP, look(REELS))
        assertEquals(WatchAction.NOTHING, look())
    }

    @Test
    fun `opening it again after closing the screen is a new attempt`() {
        look(REELS)
        look(HOME)
        watcher.hidden(now)
        assertEquals(WatchAction.NOTHING, look())
        assertEquals(WatchAction.BLOCK, look(REELS))
    }

    @Test
    fun `opening it again is a new attempt, even if nobody saw the home screen`() {
        look(REELS)
        watcher.hidden(now)
        val homeAt = now + 100
        now += 500
        val reopened = Opened(REELS, now, otherAtMs = homeAt)
        assertEquals(WatchAction.BLOCK, watch(reopened))
        assertEquals(WatchAction.NOTHING, watch(reopened))
    }

    @Test
    fun `another screen of the same app is no new attempt`() {
        val mailAt = now + 100
        now += 500
        assertEquals(WatchAction.BLOCK, watch(Opened(REELS, now, otherAtMs = mailAt)))
        watcher.hidden(now)
        now += 500
        assertEquals(WatchAction.NOTHING, watch(Opened(REELS, now, otherAtMs = mailAt)))
        now += 2_000
        assertEquals(WatchAction.BLOCK_AGAIN, watch(Opened(REELS, now, otherAtMs = mailAt)))
        // The usage log is only read for the last seconds, so the other app drops out of it.
        assertEquals(WatchAction.NOTHING, watch(Opened(REELS, now)))
    }

    @Test
    fun `an app that did not close is covered again, without a new attempt`() {
        look(REELS)
        watcher.hidden(now)
        assertEquals(WatchAction.NOTHING, look())
        assertEquals(WatchAction.NOTHING, look())
        assertEquals(WatchAction.NOTHING, look())
        assertEquals(WatchAction.BLOCK_AGAIN, look())
        assertEquals(WatchAction.NOTHING, look())
    }

    @Test
    fun `anything else that needs the display hides the screen`() {
        look(REELS)
        look(HOME)
        assertEquals(WatchAction.HIDE, look("phone"))
        assertNull(watcher.blockedApp)
        assertEquals(WatchAction.NOTHING, look(HOME))
    }

    @Test
    fun `a call hides the screen and lets the user answer`() {
        look(REELS)
        assertEquals(WatchAction.HIDE, look(inCall = true))
        assertEquals(WatchAction.NOTHING, look(CHIRPS, inCall = true))
        assertNull(watcher.blockedApp)
    }

    @Test
    fun `an app opened for a call is covered after it, but is no attempt`() {
        assertEquals(WatchAction.NOTHING, look(CHIRPS, inCall = true))
        assertEquals(WatchAction.NOTHING, look())
        now += 2_000
        assertEquals(WatchAction.BLOCK_AGAIN, look())
    }

    @Test
    fun `a call hides a screen that has been up for long`() {
        look(REELS)
        look(HOME)
        repeat(40) { assertEquals(WatchAction.NOTHING, look()) }
        assertEquals(WatchAction.HIDE, look(inCall = true))
        assertEquals(WatchAction.NOTHING, look(inCall = true))
        repeat(10) { assertEquals(WatchAction.NOTHING, look()) }
    }

    @Test
    fun `an app opened during a long call is covered after it`() {
        look(CHIRPS, inCall = true)
        repeat(60) { assertEquals(WatchAction.NOTHING, look(inCall = true)) }
        repeat(3) { assertEquals(WatchAction.NOTHING, look()) }
        assertEquals(WatchAction.BLOCK_AGAIN, look())
    }

    @Test
    fun `a call before anything is known does no harm`() {
        assertEquals(WatchAction.NOTHING, look(inCall = true))
        assertEquals(WatchAction.NOTHING, look())
        assertEquals(WatchAction.BLOCK, look(REELS))
    }

    @Test
    fun `another blocked app is another attempt`() {
        look(REELS)
        look(HOME)
        watcher.hidden(now)
        assertEquals(WatchAction.BLOCK, look(CHIRPS))
        assertEquals(CHIRPS, watcher.blockedApp)
    }

    private companion object {
        const val HOME = "home"
        const val REELS = "reels"
        const val CHIRPS = "chirps"
        val BLOCKED = setOf(REELS, CHIRPS)
    }
}
