package com.solodevabu.ni_widget

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.coroutines.runBlocking

class UnsupportedInnWidgetTest {
    private val host = UnsupportedInnWidget()

    @Test
    fun `updating says that there is no widget`() = runBlocking<Unit> {
        val content = InnWidgetContent("Night Inn", "3 guests", imageLabel = "The inn at night")

        assertEquals(WidgetUpdate.UNSUPPORTED, host.update(listOf(EntryMessage(fromMs = 0, content))))
        assertFalse(host.canRequestPin())
        assertFalse(host.requestPin())
    }
}
