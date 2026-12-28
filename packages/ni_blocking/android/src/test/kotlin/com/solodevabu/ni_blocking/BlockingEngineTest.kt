package com.solodevabu.ni_blocking

import java.io.File
import java.util.concurrent.TimeUnit
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class BlockingEngineTest {
    private val folder = File.createTempFile("ni_blocking", "").apply { delete() }
    private val clocks = FakeClocks()
    private var engine = newProcess()

    private fun newProcess() = BlockingEngine(BlockingStore(folder), clocks)

    private fun kinds(night: String = "night-1") = engine.events(night).map { it.kind }

    @AfterTest
    fun cleanUp() {
        folder.deleteRecursively()
    }

    @Test
    fun `a plan and its events outlive the process`() {
        val started = plan()
        engine.begin(started)
        engine.attempt(REELS)

        engine = newProcess()

        assertEquals(started, engine.current())
        val event = engine.events("night-1").single()
        assertEquals(BlockingEventKind.ATTEMPT, event.kind)
        assertEquals(REELS, event.appId)
        assertEquals(clocks.wall, event.atMs)
    }

    @Test
    fun `a plan without a picture is kept too`() {
        val bare = plan().let { it.copy(screen = it.screen.copy(imageAsset = null)) }
        engine.begin(bare)
        assertEquals(bare, newProcess().current())
    }

    @Test
    fun `the plan ends at its time, even if nobody looked until later`() {
        engine.begin(plan(hours = 8))
        val end = clocks.wall + hours(8)
        clocks.pass(hours(10))

        engine = newProcess()

        assertNull(engine.current())
        val event = engine.events("night-1").single()
        assertEquals(BlockingEventKind.FINISHED, event.kind)
        assertEquals(end, event.atMs)
        assertNull(newProcess().current())
    }

    @Test
    fun `no plan lasts longer than a day, whatever the clock says`() {
        engine.begin(plan(hours = 24 * 365))
        clocks.pass(hours(23))
        assertNotNull(engine.current())
        // Setting the clock back does not make it longer.
        clocks.wall -= hours(48)
        clocks.pass(hours(1))
        assertNull(engine.current())
        assertEquals(listOf(BlockingEventKind.FINISHED), kinds())
    }

    @Test
    fun `the longest time also counts across processes and restarts`() {
        engine.begin(plan(hours = 24 * 365))
        clocks.pass(hours(10))
        engine.heartbeat()

        engine = newProcess()
        engine.recover { _, _ -> false }
        clocks.pass(hours(5))
        engine.heartbeat()

        clocks.reboot()
        engine = newProcess()
        engine.recover { _, _ -> false }
        clocks.pass(hours(8))
        assertNotNull(engine.current())
        clocks.pass(hours(1))
        assertNull(engine.current())
    }

    @Test
    fun `unlocking ends the plan for good and says why`() {
        engine.begin(plan())
        engine.unlock()
        assertNull(engine.current())
        assertEquals(listOf(BlockingEventKind.EMERGENCY_UNLOCK), kinds())
        assertNull(newProcess().current())
    }

    @Test
    fun `unlocking works when nothing can be saved`() {
        engine.begin(plan())
        // A folder in place of the file makes every write fail, even for root.
        val events = File(folder, "events.jsonl")
        events.mkdirs()
        engine.unlock()
        assertNull(engine.current())
        events.delete()
        assertNull(newProcess().current())
    }

    @Test
    fun `nothing happens without a plan`() {
        engine.stop()
        engine.unlock()
        engine.attempt(REELS)
        engine.interrupted()
        assertTrue(kinds().isEmpty())
    }

    @Test
    fun `stopping leaves no event`() {
        engine.begin(plan())
        engine.stop()
        assertNull(engine.current())
        assertTrue(kinds().isEmpty())
    }

    @Test
    fun `starting a night again keeps its events in the order they came`() {
        engine.begin(plan())
        engine.attempt(REELS)
        engine.unlock()
        clocks.wall -= hours(1)
        engine.begin(plan())
        engine.interrupted()
        assertEquals(
            listOf(
                BlockingEventKind.ATTEMPT,
                BlockingEventKind.EMERGENCY_UNLOCK,
                BlockingEventKind.INTERRUPTED,
            ),
            kinds(),
        )
        assertEquals(3, engine.events("night-1").map { it.id }.toSet().size)
    }

    @Test
    fun `a restart of the phone counts as one interruption`() {
        engine.begin(plan())
        clocks.pass(hours(1))
        clocks.reboot()
        engine = newProcess()
        engine.recover { _, _ -> false }
        engine.recover { _, _ -> true }
        assertEquals(listOf(BlockingEventKind.INTERRUPTED), kinds())
    }

    @Test
    fun `an ended process counts only if a chosen app was opened meanwhile`() {
        engine.begin(plan())
        val lastSeen = clocks.wall
        clocks.pass(hours(1))
        engine = newProcess()
        engine.recover { _, sinceMs ->
            assertEquals(lastSeen, sinceMs)
            false
        }
        assertTrue(kinds().isEmpty())

        clocks.pass(hours(1))
        engine = newProcess()
        engine.recover { _, _ -> true }
        assertEquals(listOf(BlockingEventKind.INTERRUPTED), kinds())
    }

    @Test
    fun `an attempt that was handled is no interruption later`() {
        engine.begin(plan())
        clocks.pass(1000)
        engine.attempt(REELS)
        engine = newProcess()
        var since = 0L
        engine.recover { _, sinceMs ->
            since = sinceMs
            false
        }
        assertEquals(clocks.wall, since)
    }

    @Test
    fun `deletes the events of one night only`() {
        for (night in listOf("night-1", "night-2")) {
            engine.begin(plan(night))
            engine.attempt(REELS)
        }
        engine.deleteEvents("night-1")
        assertTrue(kinds("night-1").isEmpty())
        assertEquals(1, kinds("night-2").size)
        engine.deleteEvents("night-2")
        assertFalse(File(folder, "events.jsonl").exists())
    }

    @Test
    fun `events are dropped after 30 days`() {
        for (night in listOf("old", "new")) {
            engine.begin(plan(night))
            engine.attempt(REELS)
            engine.stop()
            clocks.pass(TimeUnit.DAYS.toMillis(29))
        }
        engine = newProcess()
        assertTrue(kinds("old").isEmpty())
        assertEquals(1, kinds("new").size)
    }

    @Test
    fun `damaged files never keep the app from starting`() {
        engine.begin(plan())
        engine.attempt(REELS)
        File(folder, "events.jsonl").appendText("\n{\"id\":\"cut o")
        File(folder, "heartbeat.json").writeText("{}")
        engine = newProcess()
        assertNotNull(engine.current())
        engine.interrupted()
        assertEquals(listOf(BlockingEventKind.ATTEMPT, BlockingEventKind.INTERRUPTED), kinds())

        File(folder, "plan.json").writeText("{\"night\":")
        assertNull(newProcess().current())
    }

    private class FakeClocks : Clocks {
        var wall = 1_800_000_000_000L
        private var elapsed = hours(50)
        private var boots = 7

        override fun wallMs() = wall

        override fun elapsedMs() = elapsed

        override fun bootCount() = boots

        fun pass(ms: Long) {
            wall += ms
            elapsed += ms
        }

        fun reboot() {
            elapsed = 0
            boots++
        }
    }

    private fun plan(night: String = "night-1", hours: Int = 8) =
        PlanMessage(
            nightId = night,
            appIds = listOf(REELS, "com.example.chirps"),
            untilMs = clocks.wall + hours(hours),
            screen = BlockScreen("Closed", "Sleep \"well\"\n🌙", "Good night", "Emergency", "a.png"),
            notice = BlockingNotice("Night Inn", "Your apps are closed", "Unlock"),
        )

    private companion object {
        const val REELS = "com.example.reels"

        fun hours(count: Int) = TimeUnit.HOURS.toMillis(count.toLong())
    }
}
