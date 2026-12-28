package com.solodevabu.ni_media

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlinx.coroutines.runBlocking

class UnsupportedRevealExporterTest {
    private val host = UnsupportedRevealExporter()

    @Test
    fun `exporting says that it is unsupported and makes no file`() = runBlocking<Unit> {
        val format = VideoFormat(width = 1080, height = 1920, framesPerSecond = 30)
        val refused = ExportMessage(problem = ExportProblem.UNSUPPORTED)

        assertEquals(ExportProblem.UNSUPPORTED, host.beginVideo(format, emptyList()))
        assertEquals(refused, host.finishVideo())
        assertEquals(refused, host.exportImage(byteArrayOf()))
        assertFalse(host.share("/reveal.mp4", "video/mp4"))
    }
}
