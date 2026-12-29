package com.solodevabu.ni_widget

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class WidgetPlanTest {
    private val plan = planOf(100L to "dusk", 200L to "night", 300L to "dawn")

    @Test
    fun `shows the entry whose time has come`() {
        assertEquals("dusk", plan.at(100).message)
        assertEquals("dusk", plan.at(199).message)
        assertEquals("night", plan.at(200).message)
        assertEquals("dawn", plan.at(9_000).message)
    }

    @Test
    fun `shows the first entry before its time`() {
        assertEquals("dusk", plan.at(0).message)
        assertEquals(200, plan.nextChangeMs(0))
    }

    @Test
    fun `knows the next change until there is none`() {
        assertEquals(200, plan.nextChangeMs(199))
        assertEquals(300, plan.nextChangeMs(200))
        assertNull(plan.nextChangeMs(300))
    }
}

internal fun planOf(
    vararg entries: Pair<Long, String>,
    pictures: Map<String, InnWidgetPicture> = emptyMap(),
) =
    WidgetPlan(
        entries.map { (fromMs, message) ->
            EntryMessage(
                fromMs,
                InnWidgetContent(
                    title = "Night Inn",
                    message = message,
                    label = "$message, seen",
                    picture = message.takeIf { it in pictures },
                ),
            )
        },
        pictures,
    )
