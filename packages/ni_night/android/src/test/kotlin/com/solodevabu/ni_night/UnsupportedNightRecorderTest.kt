package com.solodevabu.ni_night

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking

class UnsupportedNightRecorderTest {
    private val host = UnsupportedNightRecorder()

    @Test
    fun `starting says that recording is unsupported and records nothing`() = runBlocking<Unit> {
        val notice = RecordingNotice("Night Inn", "Listening for sleep talk", "Stop")
        val plan = PlanMessage("night-1", Long.MAX_VALUE, maxClipBytes = 1_000_000, notice)

        assertEquals(RecordingStart.UNSUPPORTED, host.start(plan))
        assertNull(host.activeNight())
        assertNull(host.report("night-1"))
        assertEquals(RecorderState.IDLE, host.states().first())
        assertEquals(emptyList(), host.sounds("night-1"))
    }

    @Test
    fun `the microphone never counts as allowed`() = runBlocking<Unit> {
        assertEquals(MicrophonePermission.DENIED, host.requestMicrophone())
    }
}
