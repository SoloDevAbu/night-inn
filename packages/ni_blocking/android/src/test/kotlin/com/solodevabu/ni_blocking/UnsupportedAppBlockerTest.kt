package com.solodevabu.ni_blocking

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlinx.coroutines.runBlocking

class UnsupportedAppBlockerTest {
    private val host = UnsupportedAppBlocker()

    @Test
    fun `starting says that blocking is unsupported and leaves no plan`() = runBlocking<Unit> {
        val screen = BlockScreen("Closed", "Sleep well", "Back", "Unlock")
        val notice = BlockingNotice("Night Inn", "Your apps are closed", "Unlock")
        val plan =
            PlanMessage("night-1", listOf("com.example.reels"), Long.MAX_VALUE, screen, notice)

        assertEquals(BlockingStart.UNSUPPORTED, host.start(plan))
        assertNull(host.activePlan())
    }

    @Test
    fun `no permission counts as given`() = runBlocking<Unit> {
        assertEquals(BlockingPermission.entries.toSet(), host.missingPermissions().toSet())
        assertFalse(host.requestPermission(BlockingPermission.OVERLAY))
    }
}
