package com.solodevabu.ni_night

import java.io.File
import java.io.IOException
import java.nio.file.Files
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

private const val BEDTIME = 1_800_000_000_000

class RecordingSessionTest {
    private val root = Files.createTempDirectory("session").toFile()
    private val clips = File(root, "recordings")
    private val store = NightStore(File(root, "ni_night"), clips)
    private val states = mutableListOf<RecorderState>()
    private var steadyMs = 5_000L
    private var wallMs = BEDTIME
    private var freeBytes = Long.MAX_VALUE
    private var classified = 0

    @AfterTest
    fun cleanUp() {
        root.deleteRecursively()
    }

    private val clock = object : Clock {
        override fun wallMs() = wallMs

        override fun steadyMs() = steadyMs
    }

    /** Each read takes as long as the audio. The volume says what is heard. */
    private inner class ScriptedMicrophone(val script: (hop: Int) -> Any) : Microphone {
        var hops = 0

        override fun open() = true

        override fun read(buffer: ShortArray): MicrophoneRead {
            hops++
            steadyMs += HOP_MS
            wallMs += HOP_MS
            return when (val step = script(hops)) {
                is MicrophoneRead -> step
                else -> {
                    buffer.fill((step as Int).toShort())
                    MicrophoneRead.AUDIO
                }
            }
        }

        override fun close() = Unit
    }

    private fun session(
        nightMs: Long,
        nightId: String = "a",
        script: (hop: Int) -> Any,
    ) = RecordingSession(
        plan = PlanMessage(
            nightId = nightId,
            untilMs = wallMs + nightMs,
            maxClipBytes = 100_000_000,
            notice = RecordingNotice("Night Inn", "Listening", "Stop"),
        ),
        store = store,
        microphone = ScriptedMicrophone(script),
        classifier = {
            classified++
            val heard = it.last().toInt()
            Scores(
                snoring = if (heard == SNORE) 0.9f else 0f,
                speech = if (heard == TALK) 0.8f else 0f,
            )
        },
        clock = clock,
        freeBytes = { freeBytes },
        onState = states::add,
    )

    private fun RecordingSession.record(): NightStore.Report {
        begin()
        run()
        return store.report(nightId)!!
    }

    @Test
    fun `keeps short clips of a night and nothing else`() {
        val report = session(nightMs = 600_000) { hop ->
            when (hop) {
                in 100..104 -> TALK
                in 400..420 -> SNORE
                else -> QUIET
            }
        }.record()

        assertEquals(RecordingEnd.FINISHED, report.end)
        assertEquals(BEDTIME, report.startMs)
        assertEquals(BEDTIME + 600_000, report.endMs)
        assertEquals(0, report.missedMs)
        val (talk, snore) = store.sounds("a")
        assertEquals(SoundKind.SPEECH, talk.kind)
        assertEquals(BEDTIME + 98 * HOP_MS, talk.startMs)
        assertEquals(SoundKind.SNORING, snore.kind)
        val seconds = clips.listFiles()!!.sumOf { it.length() } / (2 * SAMPLE_RATE)
        assertTrue(seconds < 20, "kept $seconds seconds of ten minutes")
    }

    @Test
    fun `does not run the detector in silence`() {
        session(nightMs = 60_000) { 0 }.record()
        assertEquals(0, classified)
    }

    @Test
    fun `saves a sound that is going on when it is stopped`() {
        lateinit var session: RecordingSession
        session = session(nightMs = 600_000) { hop ->
            if (hop == 20) session.stop()
            TALK
        }
        val report = session.record()
        assertEquals(RecordingEnd.STOPPED, report.end)
        assertEquals(BEDTIME + 20 * HOP_MS, report.endMs)
        assertEquals(1, store.sounds("a").size)
    }

    @Test
    fun `counts the time that something else has the microphone`() {
        val report = session(nightMs = 100 * HOP_MS) { hop ->
            when (hop) {
                in 11..30, in 91..200 -> MicrophoneRead.TAKEN
                else -> QUIET
            }
        }.record()
        assertEquals(RecordingEnd.FINISHED, report.end)
        assertEquals(29 * HOP_MS, report.missedMs)
        assertEquals(
            listOf(RecorderState.PAUSED, RecorderState.RECORDING, RecorderState.PAUSED),
            states,
        )
    }

    @Test
    fun `a break splits a sound`() {
        session(nightMs = 60_000) { hop ->
            when {
                hop == 20 -> MicrophoneRead.TAKEN
                hop < 40 -> TALK
                else -> QUIET
            }
        }.record()
        assertEquals(2, store.sounds("a").size)
    }

    @Test
    fun `ends when the user takes the permission away`() {
        val report = session(nightMs = 60_000) { hop ->
            if (hop > 10) MicrophoneRead.FORBIDDEN else QUIET
        }.record()
        assertEquals(RecordingEnd.PERMISSION_LOST, report.end)
    }

    @Test
    fun `ends before the phone is full`() {
        val report = session(nightMs = 600_000) { hop ->
            if (hop == 200) freeBytes = 10
            QUIET
        }.record()
        assertEquals(RecordingEnd.STORAGE_FULL, report.end)
    }

    @Test
    fun `a changed clock does not change how long it records`() {
        val report = session(nightMs = 600_000) { hop ->
            if (hop == 100) wallMs -= 7_200_000
            QUIET
        }.record()
        assertEquals(BEDTIME + 600_000, report.endMs)
        assertEquals(5_000 + 600_000L, steadyMs / 1000 * 1000)
    }

    @Test
    fun `saves how far it got, in case the phone turns off`() {
        assertFails<IllegalStateException> {
            session(nightMs = 600_000) { hop ->
                if (hop == 300) error("the phone turned off")
                QUIET
            }.record()
        }
        // The app starts again.
        val report = NightStore(File(root, "ni_night"), clips).report("a")!!
        assertEquals(RecordingEnd.INTERRUPTED, report.end)
        val lost = BEDTIME + 300 * HOP_MS - assertNotNull(report.endMs)
        assertTrue(lost in 0..NightStore.ALIVE_EVERY_MS)
    }

    @Test
    fun `keeps a limited number of clips in a night, also after a break`() {
        val most = RecordingSession.CLIPS_PER_NIGHT.getValue(SoundKind.SPEECH)
        fun chatter() = session(nightMs = 40L * 10 * HOP_MS) { hop ->
            if (hop % 10 < 3) TALK else QUIET
        }.record()
        chatter()
        assertEquals(40, clips.list()!!.size)
        chatter()
        assertEquals(most, clips.list()!!.size)
        assertTrue(store.sounds("a").size > most)
    }

    @Test
    fun `a full phone ends the night instead of crashing`() {
        val report = session(nightMs = 60_000) { hop ->
            // A file where the clip folder should be makes writing fail.
            if (hop == 1) clips.writeText("")
            if (hop < 10) TALK else QUIET
        }.record()
        assertEquals(RecordingEnd.STORAGE_FULL, report.end)
    }

    @Test
    fun `a full phone does not turn a stop into something else`() {
        lateinit var session: RecordingSession
        session = session(nightMs = 60_000) { hop ->
            if (hop == 1) clips.writeText("")
            if (hop == 20) session.stop()
            TALK
        }
        assertEquals(RecordingEnd.STOPPED, session.record().end)
    }

    private inline fun <reified T : Throwable> assertFails(block: () -> Unit) {
        try {
            block()
        } catch (error: Throwable) {
            assertTrue(error is T && error !is IOException)
            return
        }
        throw AssertionError("Should have failed")
    }

    private companion object {
        const val QUIET = 40
        const val TALK = 1_000
        const val SNORE = 2_000
    }
}
