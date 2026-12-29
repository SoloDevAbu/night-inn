package com.solodevabu.ni_blocking

import kotlin.test.Test
import kotlin.test.assertEquals

class UseMeterTest {
    private val meter = UseMeter(setOf("reels", "chirps"))

    private fun uses(untilMs: Long = 1_000) = meter.finish(untilMs).map { it.fromMs to it.toMs }

    @Test
    fun `counts the time between opening and leaving an app`() {
        meter.opened("reels", 10)
        meter.closed("reels", 30)
        meter.opened("home", 31)
        meter.opened("chirps", 50)
        meter.closed("chirps", 60)
        assertEquals(listOf(10L to 30L, 50L to 60L), uses())
    }

    @Test
    fun `other apps do not count`() {
        meter.opened("maps", 10)
        meter.closed("maps", 500)
        assertEquals(emptyList(), uses())
    }

    @Test
    fun `an app that never says goodbye ends with whatever comes next`() {
        meter.opened("reels", 10)
        meter.opened("home", 20)
        meter.opened("reels", 30)
        meter.stopped(40)
        meter.closed("reels", 41)
        assertEquals(listOf(10L to 20L, 30L to 40L), uses())
    }

    @Test
    fun `going from one chosen app to another is one use`() {
        meter.opened("reels", 10)
        meter.opened("chirps", 20)
        meter.closed("reels", 21)
        meter.closed("chirps", 40)
        assertEquals(listOf(10L to 40L), uses())
    }

    @Test
    fun `an app that is still open counts until the end`() {
        meter.opened("reels", 10)
        assertEquals(listOf(10L to 90L), uses(untilMs = 90))
    }

    @Test
    fun `a clock that is turned back takes nothing away`() {
        meter.opened("reels", 100)
        meter.closed("reels", 40)
        assertEquals(emptyList(), uses())
    }
}
