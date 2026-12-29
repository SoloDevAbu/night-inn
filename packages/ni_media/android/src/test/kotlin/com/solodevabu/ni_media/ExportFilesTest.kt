package com.solodevabu.ni_media

import java.io.File
import kotlin.io.path.createTempDirectory
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class ExportFilesTest {
    private val cache = createTempDirectory().toFile()
    private var now = 5L
    private val files = ExportFiles(cache) { now++ }

    @AfterTest
    fun clean() {
        cache.deleteRecursively()
    }

    private fun make(extension: String) = files.start(extension).also { it.writeText("x") }

    @Test
    fun `finds an export only once it is finished`() {
        val started = make("mp4")
        assertNull(files.find(started.path))
        val finished = files.finish(started)
        assertEquals("night-inn-5.mp4", finished.name)
        assertFalse(started.exists())
        assertEquals(finished.canonicalFile, files.find(finished.path))
    }

    @Test
    fun `never finds a file from elsewhere`() {
        val secret = File(cache, "recording.wav").apply { writeText("x") }
        files.finish(make("png"))
        assertNull(files.find(secret.path))
        assertNull(files.find("${cache.path}/${ExportFiles.FOLDER}/../recording.wav"))
        assertNull(files.find("${cache.path}/${ExportFiles.FOLDER}"))
    }

    @Test
    fun `deletes what is finished, and what was broken off once another one starts`() {
        val finished = files.finish(make("mp4"))
        val running = make("mp4")
        files.deleteFinished()
        assertFalse(finished.exists())
        assertTrue(running.exists())
        make("mp4")
        assertFalse(running.exists())
    }

    @Test
    fun `can be asked about space and deleted before there is a folder`() {
        files.deleteFinished()
        files.isStorageFull()
        assertNull(files.find("${cache.path}/${ExportFiles.FOLDER}/night-inn-1.mp4"))
    }
}
