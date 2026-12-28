package com.solodevabu.ni_sounds

import com.solodevabu.ni_sounds.AmbientSound.FIREPLACE
import com.solodevabu.ni_sounds.AmbientSound.RAIN
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotSame
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.async
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest

@OptIn(ExperimentalCoroutinesApi::class)
class AmbientControllerTest {
    private val phone = FakePhone()
    private val library = FakeLibrary()
    private val notice = AmbientNotice("Sleep sounds", "Rain", "Stop")
    private val minute = 60_000L

    /** How long the phone slept, during which coroutines do not count time. */
    private var sleptMs = 0L

    private fun TestScope.controller() =
        AmbientController(
            backgroundScope,
            library,
            phone,
            object : AmbientClock {
                override fun elapsedMs() = testScheduler.currentTime + sleptMs

                override fun wallMs() = 1_000_000 + elapsedMs()
            },
        )

    private val AmbientController.state get() = statuses().value.state

    @Test
    fun `plays only the sounds that can be heard`() = runTest {
        val controller = controller()
        assertEquals(AmbientStart.PLAYING, controller.play(mapOf(RAIN to 0.5, FIREPLACE to 0.0), notice))

        assertEquals(mapOf(library.rain to 0.25f), phone.output.heard)
        assertEquals(setOf(RAIN), library.asked)
        assertEquals(
            StatusMessage(AmbientState.PLAYING, mapOf(RAIN to 0.5, FIREPLACE to 0.0)),
            controller.statuses().value,
        )
        assertTrue(phone.serviceRunning)
    }

    @Test
    fun `a new mix goes to the same output and keeps the timer`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(5 * minute)
        val output = phone.output
        controller.play(mapOf(FIREPLACE to 1.0), notice)

        assertEquals(1, phone.outputs.size)
        assertEquals(mapOf(library.fire to 1f), output.heard)
        assertEquals(1_000_000 + 5 * minute, controller.statuses().value.stopsAtMs)
    }

    @Test
    fun `the timer fades out, then stops everything`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(5 * minute)

        advanceTimeBy(5 * minute - AmbientController.FADE_MS)
        assertNull(phone.output.fade)
        runCurrent()
        assertEquals(AmbientController.FADE_MS, phone.output.fade)
        assertEquals(AmbientState.PLAYING, controller.state)

        advanceTimeBy(AmbientController.FADE_MS)
        runCurrent()
        assertEquals(AmbientState.STOPPED, controller.state)
        assertEverythingFreed()
    }

    @Test
    fun `a short timer fades at once`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(2_000)
        runCurrent()
        assertEquals(2_000, phone.output.fade)
    }

    @Test
    fun `a timer that is changed or turned off during the fade brings the sound back`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(minute)
        advanceTimeBy(minute - 5_000)
        controller.setSleepTimer(10 * minute)
        assertNull(phone.output.fade)
        advanceTimeBy(10 * minute - 5_000)
        assertEquals(AmbientState.PLAYING, controller.state)

        controller.setSleepTimer(null)
        assertNull(phone.output.fade)
        assertNull(controller.statuses().value.stopsAtMs)
        advanceTimeBy(600 * minute)
        assertEquals(AmbientState.PLAYING, controller.state)
    }

    @Test
    fun `the timer ends with the sound`() = runTest {
        val controller = controller()
        controller.setSleepTimer(minute)
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(minute)
        controller.stop()
        controller.play(mapOf(RAIN to 1.0), notice)
        advanceTimeBy(5 * minute)
        assertEquals(AmbientState.PLAYING, controller.state)
    }

    @Test
    fun `a call pauses the sounds and they come back`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        phone.speaker(SpeakerChange.LOST_FOR_A_MOMENT)
        assertEquals(AmbientState.PAUSED, controller.state)
        assertTrue(phone.output.paused)

        controller.play(mapOf(RAIN to 0.5), notice)
        assertEquals(AmbientState.PAUSED, controller.state)

        phone.speaker(SpeakerChange.BACK)
        assertEquals(AmbientState.PLAYING, controller.state)
        assertFalse(phone.output.paused)
    }

    @Test
    fun `a call that outlasts the timer ends the sounds`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(minute)
        phone.speaker(SpeakerChange.LOST_FOR_A_MOMENT)
        advanceTimeBy(minute)
        // The timer itself has not run yet, as on a phone that was asleep.
        phone.speaker(SpeakerChange.BACK)
        assertEquals(AmbientState.STOPPED, controller.state)
        assertTrue(phone.output.paused)
        assertEverythingFreed()
    }

    @Test
    fun `sounds that come back during the fade still end on time`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(minute)
        phone.speaker(SpeakerChange.LOST_FOR_A_MOMENT)
        advanceTimeBy(minute - 10_000)
        phone.speaker(SpeakerChange.BACK)
        runCurrent()
        assertEquals(10_000, phone.output.fade)
        advanceTimeBy(10_000)
        runCurrent()
        assertEquals(AmbientState.STOPPED, controller.state)
    }

    @Test
    fun `the timer ends on time after the phone slept during a call`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(45 * minute)
        advanceTimeBy(10 * minute)
        phone.speaker(SpeakerChange.LOST_FOR_A_MOMENT)
        sleptMs = 20 * minute
        phone.speaker(SpeakerChange.BACK)

        advanceTimeBy(15 * minute - AmbientController.FADE_MS)
        assertNull(phone.output.fade)
        runCurrent()
        assertEquals(AmbientController.FADE_MS, phone.output.fade)
        advanceTimeBy(AmbientController.FADE_MS)
        assertEquals(AmbientState.PLAYING, controller.state)
        runCurrent()
        assertEquals(AmbientState.STOPPED, controller.state)
    }

    @Test
    fun `another player takes over for good`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        phone.speaker(SpeakerChange.LOST)
        assertEquals(AmbientState.STOPPED, controller.state)
        assertEverythingFreed()
    }

    @Test
    fun `says why it cannot start and leaves nothing behind`() = runTest {
        val controller = controller()
        val mix = mapOf(RAIN to 1.0)

        phone.speakerIsFree = false
        assertEquals(AmbientStart.AUDIO_BUSY, controller.play(mix, notice))
        phone.speakerIsFree = true

        phone.canPlay = false
        assertEquals(AmbientStart.UNSUPPORTED, controller.play(mix, notice))
        assertFalse(phone.hasSpeaker)
        phone.canPlay = true

        phone.serviceAllowed = false
        assertEquals(AmbientStart.APP_HIDDEN, controller.play(mix, notice))
        assertEverythingFreed()
        phone.serviceAllowed = true

        library.broken = true
        assertEquals(AmbientStart.UNSUPPORTED, controller.play(mix, notice))
        assertEquals(AmbientState.STOPPED, controller.state)
    }

    @Test
    fun `a speaker that fails later stops the sounds, but not newer ones`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        val oldFailure = phone.onFailure
        oldFailure()
        assertEquals(AmbientState.STOPPED, controller.state)

        controller.play(mapOf(RAIN to 1.0), notice)
        assertNotSame(oldFailure, phone.onFailure)
        oldFailure()
        assertEquals(AmbientState.PLAYING, controller.state)
    }

    @Test
    fun `stopping while the sounds load wins`() = runTest {
        val controller = controller()
        library.loadMs = 500
        val start = async { controller.play(mapOf(RAIN to 1.0), notice) }
        runCurrent()
        launch { controller.stop() }
        start.await()
        runCurrent()
        assertEquals(AmbientState.STOPPED, controller.state)
        assertEverythingFreed()
    }

    @Test
    fun `sounds that lose the speaker while another one loads stay off`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        library.loadMs = 800
        val change = async { controller.play(mapOf(RAIN to 1.0, FIREPLACE to 0.5), notice) }
        advanceTimeBy(400)
        phone.speaker(SpeakerChange.LOST)
        change.await()

        assertEquals(AmbientState.STOPPED, controller.state)
        assertEquals(1, phone.outputs.size)
        assertEverythingFreed()

        // The user can still start them again.
        controller.play(mapOf(RAIN to 1.0), notice)
        assertEquals(AmbientState.PLAYING, controller.state)
    }

    @Test
    fun `a whole slider drag cannot bring lost sounds back`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        library.loadMs = 800
        val drag =
            (1..5).map { step ->
                async { controller.play(mapOf(RAIN to 1.0, FIREPLACE to step / 10.0), notice) }
            }
        advanceTimeBy(400)
        phone.speaker(SpeakerChange.LOST)
        drag.forEach { it.await() }

        assertEquals(AmbientState.STOPPED, controller.state)
        assertEquals(1, phone.outputs.size)
        assertEverythingFreed()
    }

    @Test
    fun `sounds whose timer ends while another one loads stay off`() = runTest {
        val controller = controller()
        controller.play(mapOf(RAIN to 1.0), notice)
        controller.setSleepTimer(minute)
        advanceTimeBy(minute - 400)
        library.loadMs = 800
        controller.play(mapOf(RAIN to 1.0, FIREPLACE to 0.5), notice)

        assertEquals(AmbientState.STOPPED, controller.state)
        assertEquals(1, phone.outputs.size)
        assertEverythingFreed()
    }

    private fun assertEverythingFreed() {
        assertTrue(phone.outputs.all { it.released })
        assertFalse(phone.hasSpeaker)
        assertFalse(phone.serviceRunning)
        assertTrue(library.isEmpty)
    }

    private class FakeLibrary : LoopLibrary {
        val rain = AmbientLoop(ShortArray(2))
        val fire = AmbientLoop(ShortArray(2))
        val asked = mutableSetOf<AmbientSound>()
        var broken = false
        var loadMs = 0L
        var isEmpty = true

        override suspend fun load(sound: AmbientSound): AmbientLoop? {
            delay(loadMs)
            if (broken) return null
            asked += sound
            isEmpty = false
            return if (sound == RAIN) rain else fire
        }

        override fun forget() {
            isEmpty = true
        }
    }

    private class FakePhone : AmbientPhone {
        var speakerIsFree = true
        var canPlay = true
        var serviceAllowed = true

        var hasSpeaker = false
        var serviceRunning = false
        val outputs = mutableListOf<FakeOutput>()
        val output get() = outputs.last()
        lateinit var speaker: (SpeakerChange) -> Unit
        lateinit var onFailure: () -> Unit

        override fun takeSpeaker(onChange: (SpeakerChange) -> Unit): Boolean {
            speaker = onChange
            hasSpeaker = speakerIsFree
            return speakerIsFree
        }

        override fun giveSpeakerBack() {
            hasSpeaker = false
        }

        override fun openOutput(onFailure: () -> Unit): AmbientOutput? {
            this.onFailure = onFailure
            return if (canPlay) FakeOutput().also { outputs += it } else null
        }

        override fun startService(): Boolean {
            serviceRunning = serviceAllowed
            return serviceAllowed
        }

        override fun stopService() {
            serviceRunning = false
        }
    }

    private class FakeOutput : AmbientOutput {
        var heard = emptyMap<AmbientLoop, Float>()
        var paused = false
        var fade: Long? = null
        var released = false

        override fun setMix(mix: Map<AmbientLoop, Float>) {
            heard = mix
        }

        override fun pause() {
            paused = true
        }

        override fun resume() {
            paused = false
        }

        override fun fadeOut(durationMs: Long) {
            fade = durationMs
        }

        override fun cancelFade() {
            fade = null
        }

        override fun release() {
            released = true
        }
    }
}
