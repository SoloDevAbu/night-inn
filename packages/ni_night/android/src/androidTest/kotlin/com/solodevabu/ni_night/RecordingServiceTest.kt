package com.solodevabu.ni_night

import android.Manifest.permission.POST_NOTIFICATIONS
import android.Manifest.permission.RECORD_AUDIO
import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.media.AudioManager
import android.os.SystemClock
import android.service.notification.StatusBarNotification
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout

/** Uses the real service and microphone. An emulator's microphone hears silence. */
class RecordingServiceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val engine = onMain { RecordingEngine.get(context).also { it.modelAsset = TEST_MODEL } }
    private lateinit var activity: Activity

    @BeforeTest
    fun openApp() {
        for (permission in listOf(RECORD_AUDIO, POST_NOTIFICATIONS)) {
            instrumentation.uiAutomation.grantRuntimePermission(context.packageName, permission)
        }
        activity = instrumentation.startActivitySync(
            Intent(context, EmptyActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    @AfterTest
    fun closeApp() {
        onMain { engine.deleteAll() }
        // If it did not open, that is the error to show, and not this one.
        if (::activity.isInitialized) instrumentation.runOnMainSync { activity.finish() }
    }

    private fun <T> onMain(action: suspend () -> T): T =
        runBlocking { withContext(Dispatchers.Main) { withTimeout(30_000) { action() } } }

    private fun plan(nightId: String, seconds: Int = 600) = PlanMessage(
        nightId = nightId,
        untilMs = System.currentTimeMillis() + seconds * 1000,
        maxClipBytes = 10_000_000,
        notice = RecordingNotice("Night Inn", "Listening", "Stop"),
    )

    private fun notice(): StatusBarNotification? =
        context.getSystemService(NotificationManager::class.java).activeNotifications.singleOrNull()

    /** The notice comes and goes a moment after the service. */
    private fun waitForNotice(isShown: Boolean) {
        repeat(50) {
            if ((notice() != null) == isShown) return
            SystemClock.sleep(100)
        }
        throw AssertionError(if (isShown) "No notice" else "The notice stays")
    }

    @Test
    fun recordsUntilTheNightIsOver() {
        assertEquals(RecordingStart.STARTED, onMain { engine.start(plan("short", seconds = 5)) })
        assertEquals("short", onMain { engine.activeNight })
        waitForNotice(isShown = true)

        onMain { engine.states.first { it == RecorderState.IDLE } }
        val report = assertNotNull(onMain { engine.report("short") })
        assertEquals(RecordingEnd.FINISHED, report.end)
        assertNull(onMain { engine.activeNight })
        waitForNotice(isShown = false)
    }

    @Test
    fun theButtonOnTheNoticeStopsIt() {
        assertEquals(RecordingStart.STARTED, onMain { engine.start(plan("stopped")) })
        waitForNotice(isShown = true)
        notice()!!.notification.actions.single().actionIntent.send()

        onMain { engine.states.first { it == RecorderState.IDLE } }
        assertEquals(RecordingEnd.STOPPED, onMain { engine.report("stopped") }?.end)
        waitForNotice(isShown = false)
    }

    @Test
    fun anotherNightTakesOver() {
        assertEquals(RecordingStart.STARTED, onMain { engine.start(plan("one")) })
        assertEquals(RecordingStart.STARTED, onMain { engine.start(plan("two")) })
        assertEquals("two", onMain { engine.activeNight })
        assertEquals(RecordingEnd.STOPPED, onMain { engine.report("one") }?.end)
        assertEquals(
            RecordingStart.ALREADY_OVER,
            onMain { engine.start(plan("three", seconds = -1)) },
        )
        assertEquals("two", onMain { engine.activeNight })
        waitForNotice(isShown = true)
        onMain { engine.stop() }
        assertNull(onMain { engine.activeNight })
    }

    @Test
    fun pausesDuringACall() {
        val audio = context.getSystemService(AudioManager::class.java)
        assertEquals(RecordingStart.STARTED, onMain { engine.start(plan("call")) })
        try {
            audio.mode = AudioManager.MODE_IN_COMMUNICATION
            onMain { engine.states.first { it == RecorderState.PAUSED } }
        } finally {
            audio.mode = AudioManager.MODE_NORMAL
        }
        onMain { engine.states.first { it == RecorderState.RECORDING } }
        onMain { engine.stop() }
        assertTrue(assertNotNull(onMain { engine.report("call") }).missedMs > 0)
    }

    @Test
    fun doesNotStartInTheBackground() {
        instrumentation.runOnMainSync { activity.moveTaskToBack(true) }
        SystemClock.sleep(2_000)
        assertEquals(RecordingStart.NOT_IN_FRONT, onMain { engine.start(plan("hidden")) })
        assertNull(onMain { engine.activeNight })
        assertNull(notice())
    }

    @Test
    fun deletingEverythingStopsIt() {
        assertEquals(RecordingStart.STARTED, onMain { engine.start(plan("gone")) })
        onMain { engine.deleteAll() }
        assertNull(onMain { engine.activeNight })
        assertNull(onMain { engine.report("gone") })
    }

    @Test
    fun playsAClip() {
        val file = File(context.cacheDir, "clip.wav")
        file.writeBytes(WavFile.encode(loadTestSound("talking").copyOf(SAMPLE_RATE)))
        val player = onMain { ClipPlayer(context) }
        assertEquals(ClipPlayback.FINISHED, onMain { player.play("a", file) })

        val stopped = onMain {
            val playback = startPlaying(file, player)
            player.stop()
            playback.await()
        }
        assertEquals(ClipPlayback.STOPPED, stopped)

        file.writeText("not a sound")
        assertEquals(ClipPlayback.FAILED, onMain { player.play("a", file) })
        assertTrue(file.delete())
        assertEquals(ClipPlayback.MISSING, onMain { player.play("a", file) })
    }

    /** Starts playing before it returns. */
    private fun startPlaying(file: File, player: ClipPlayer) =
        CoroutineScope(Dispatchers.Main.immediate).async { player.play("a", file) }
}
