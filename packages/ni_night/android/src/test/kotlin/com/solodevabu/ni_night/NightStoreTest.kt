package com.solodevabu.ni_night

import java.io.File
import java.io.IOException
import java.nio.file.Files
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class NightStoreTest {
    private val root = Files.createTempDirectory("night").toFile()
    private val clips = File(root, "recordings")
    private val private = File(root, "ni_night")
    private var hasPermission = true
    private val store = newStore()

    /** As after a new start of the app. */
    private fun newStore() = NightStore(private, clips) { hasPermission }

    /** Makes every write of a report fail, as on a full phone. */
    private fun blockReports() {
        val night = private.walk().single { it.name == "report.json" }.parentFile
        File(night, "report.json.new/x").mkdirs()
    }

    @AfterTest
    fun cleanUp() {
        root.deleteRecursively()
    }

    private val clipBytes = WavFile.HEADER_BYTES + 2_000L

    private fun hear(
        nightId: String = "a",
        startMs: Long = 1_000,
        keepAudio: Boolean = true,
        maxClipBytes: Long = 1_000_000,
    ): SoundMessage {
        val before = store.sounds(nightId).map { it.id }.toSet()
        val sound = FoundSound(SoundKind.SPEECH, startMs, 2_500, 0.75f, ShortArray(1_000) { 5 })
        store.add(nightId, sound, keepAudio, maxClipBytes)
        return store.sounds(nightId).single { it.id !in before }
    }

    private fun begin(nightId: String = "a", untilMs: Long = 9_000_000, nowMs: Long = 0) =
        store.begin(nightId, untilMs, nowMs)

    @Test
    fun `a sound comes back as it was saved, with its clip`() {
        val sound = hear()
        assertEquals("a", sound.nightId)
        assertEquals(SoundKind.SPEECH, sound.kind)
        assertEquals(1_000, sound.startMs)
        assertEquals(2_500, sound.durationMs)
        assertEquals(0.75, sound.confidence)
        val clip = File(assertNotNull(sound.clipPath))
        assertEquals(clips, clip.parentFile)
        assertEquals(clipBytes, clip.length())
        assertEquals(emptyList(), store.sounds("b"))
    }

    @Test
    fun `sounds are sorted by time`() {
        hear(startMs = 5_000)
        hear(startMs = 2_000)
        assertEquals(listOf(2_000L, 5_000L), store.sounds("a").map { it.startMs })
    }

    @Test
    fun `a sound without audio leaves no file`() {
        assertNull(hear(keepAudio = false).clipPath)
        assertNull(clips.listFiles())
    }

    @Test
    fun `the clip folder holds nothing but clips`() {
        begin()
        val sound = hear()
        assertEquals(listOf("${sound.id}.wav"), clips.list()!!.toList())
    }

    @Test
    fun `the oldest clips of any night make room for new ones`() {
        val sounds = listOf("a", "b", "b").mapIndexed { index, night ->
            hear(night, maxClipBytes = 3 * clipBytes).also {
                File(it.clipPath!!).setLastModified(1_000_000L + index * 10_000)
            }
        }
        val newest = hear("c", maxClipBytes = 3 * clipBytes)
        assertNull(store.clip(sounds[0].id))
        assertNotNull(store.clip(sounds[1].id))
        assertNotNull(store.clip(sounds[2].id))
        assertNotNull(newest.clipPath)
        assertEquals(1, store.sounds("a").size)
    }

    @Test
    fun `a clip that can never fit does not push out others`() {
        val old = hear()
        assertNull(hear(maxClipBytes = clipBytes - 1).clipPath)
        assertNotNull(store.clip(old.id))
    }

    @Test
    fun `deleting a clip keeps when it was heard`() {
        val sound = hear()
        store.deleteClip(sound.id)
        store.deleteClip(sound.id)
        assertEquals(sound.copy(clipPath = null), store.sounds("a").single())
        assertEquals(0, store.clipCount("a", SoundKind.SPEECH))
    }

    @Test
    fun `an id cannot lead to another file`() {
        val secret = File(root, "secret.wav").apply { writeText("x") }
        clips.mkdirs()
        assertNull(store.clip("../secret"))
        store.deleteClip("../secret")
        assertTrue(secret.exists())
    }

    @Test
    fun `deleting a night leaves the others`() {
        begin("a")
        begin("b")
        hear("a")
        val other = hear("b")
        store.deleteNight("a")
        assertNull(store.report("a"))
        assertEquals(emptyList(), store.sounds("a"))
        assertNotNull(store.report("b"))
        assertEquals(listOf("${other.id}.wav"), clips.list()!!.toList())
    }

    @Test
    fun `deleting everything leaves no file behind`() {
        begin()
        hear()
        File(clips, "stray.wav").writeText("x")
        store.deleteAll()
        assertEquals(emptyList(), root.walk().filter { it.isFile }.toList())
        // And it still works afterwards.
        begin()
        assertNotNull(hear().clipPath)
    }

    @Test
    fun `a night id may hold any characters`() {
        val id = "../../night/1"
        begin(id)
        hear(id)
        assertEquals(id, store.report(id)?.nightId)
        assertTrue(private.walk().filter { it.isFile }.all { it.canonicalPath.startsWith(private.canonicalPath) })
    }

    @Test
    fun `a night that is continued counts the break as missed`() {
        begin(nowMs = 1_000)
        val ended = store.report("a")!!
            .copy(aliveMs = 5_000, endMs = 5_000, end = RecordingEnd.STOPPED, missedMs = 200)
        store.finish(ended)
        begin(untilMs = 8_000_000, nowMs = 9_000)
        val report = store.report("a")!!
        assertEquals(1_000, report.startMs)
        assertEquals(4_200, report.missedMs)
        assertEquals(8_000_000, report.untilMs)
        assertNull(report.end)
        assertNull(report.endMs)
    }

    @Test
    fun `a report that was left open is ended`() {
        begin("broke")
        store.save(store.report("broke")!!.copy(aliveMs = 70_000))
        begin("done", untilMs = 100_000)
        store.save(store.report("done")!!.copy(aliveMs = 60_000))
        begin("stopped")
        store.markStopped("stopped")

        val restarted = newStore()
        restarted.closeBroken()

        assertEquals(RecordingEnd.INTERRUPTED, restarted.report("broke")!!.end)
        assertEquals(70_000, restarted.report("broke")!!.endMs)
        assertEquals(RecordingEnd.FINISHED, restarted.report("done")!!.end)
        assertEquals(100_000, restarted.report("done")!!.endMs)
        assertEquals(RecordingEnd.STOPPED, restarted.report("stopped")!!.end)
        // Saved, so taking the permission away later changes nothing.
        hasPermission = false
        assertEquals(RecordingEnd.INTERRUPTED, restarted.report("broke")!!.end)
    }

    @Test
    fun `the night that is being recorded stays open`() {
        begin()
        store.closeBroken()
        assertNull(store.report("a")!!.end)
    }

    @Test
    fun `a lost permission is told from a crash`() {
        begin()
        hasPermission = false
        assertEquals(RecordingEnd.PERMISSION_LOST, newStore().report("a")!!.end)
    }

    @Test
    fun `a full phone keeps nobody from reading and deleting`() {
        begin()
        val first = hear()
        hear(startMs = 9_000)
        blockReports()

        val restarted = newStore()
        restarted.closeBroken()
        assertEquals(RecordingEnd.INTERRUPTED, restarted.report("a")!!.end)
        restarted.deleteClip(first.id)
        assertEquals(1, clips.list()!!.size)
        restarted.deleteNight("a")
        assertEquals(0, clips.list()!!.size)
        assertNull(restarted.report("a"))
    }

    @Test
    fun `a full phone does not forget that the user stopped a night`() {
        val report = begin()
        blockReports()
        store.markStopped("a")
        assertFailsWith<IOException> {
            store.finish(report.copy(endMs = 50_000, end = RecordingEnd.STOPPED))
        }
        assertEquals(RecordingEnd.STOPPED, store.report("a")!!.end)
        assertEquals(RecordingEnd.STOPPED, newStore().report("a")!!.end)
    }

    @Test
    fun `a stop counts before recording has ended`() {
        begin()
        assertNull(store.report("a")!!.end)
        store.markStopped("a")
        assertEquals(RecordingEnd.STOPPED, store.report("a")!!.end)
    }

    @Test
    fun `a night that could not begin does not count as stopped`() {
        begin()
        store.markStopped("a")
        blockReports()
        assertFailsWith<IOException> { begin() }
        assertEquals(RecordingEnd.INTERRUPTED, newStore().report("a")!!.end)
    }

    @Test
    fun `a night that is started again is no longer stopped`() {
        begin()
        store.markStopped("a")
        begin()
        assertEquals(RecordingEnd.INTERRUPTED, newStore().report("a")!!.end)
    }

    @Test
    fun `a failed write leaves no audio behind`() {
        begin()
        val night = private.walk().single { it.name == "report.json" }.parentFile
        val sounds = File(night, "sounds.jsonl")
        // The list of sounds cannot be written.
        sounds.mkdirs()
        assertFailsWith<IOException> { hearWithoutCheck() }
        sounds.delete()
        // The clip cannot be moved to its place.
        clips.writeText("")
        assertFailsWith<IOException> { hearWithoutCheck() }
        assertEquals(emptyList(), root.walk().filter { it.extension == "wav" }.toList())
    }

    private fun hearWithoutCheck() = store.add(
        "a",
        FoundSound(SoundKind.SPEECH, 0, 1_000, 1f, ShortArray(1_000) { 5 }),
        keepAudio = true,
        maxClipBytes = 1_000_000,
    )

    @Test
    fun `audio that was being written when the phone turned off is deleted`() {
        begin()
        val leftover = File(private, "unfinished.wav").apply { writeText("x") }
        store.closeBroken()
        assertTrue(!leftover.exists())
    }

    @Test
    fun `damaged files do not hide the rest`() {
        begin()
        hear()
        private.walk().single { it.name == "sounds.jsonl" }.appendText("{\"id\":\"cut o")
        hear(startMs = 9_000)
        assertEquals(listOf(1_000L, 9_000L), store.sounds("a").map { it.startMs })

        private.walk().single { it.name == "report.json" }.writeText("{")
        assertNull(store.report("a"))
        store.closeBroken()
        assertEquals(5, begin(nowMs = 5).startMs)
    }
}
