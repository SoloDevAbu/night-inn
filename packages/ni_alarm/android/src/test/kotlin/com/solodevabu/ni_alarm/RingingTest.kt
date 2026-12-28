package com.solodevabu.ni_alarm

import android.app.Activity
import android.app.AlarmManager
import android.app.Application
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ActivityInfo
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.media.AudioManager
import android.os.Looper
import android.os.SystemClock
import android.os.Vibrator
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import java.io.File
import java.time.Instant
import java.time.ZoneId
import java.util.TimeZone
import java.util.concurrent.TimeUnit
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController
import org.robolectric.android.controller.ServiceController
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.shadows.ShadowAlarmManager
import org.robolectric.shadows.ShadowMediaPlayer

/** Runs the real receiver, service and screen on a simulated phone. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [28, 36], qualifiers = "w360dp-h780dp-xhdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class RingingTest {
    private val app: Application = RuntimeEnvironment.getApplication()
    private val alarms = shadowOf(app.getSystemService(AlarmManager::class.java))
    private val center
        get() = AlarmCenter.of(app)

    private lateinit var service: ServiceController<AlarmService>

    @BeforeTest
    fun setUp() {
        TimeZone.setDefault(TimeZone.getTimeZone("Asia/Kolkata"))
        ShadowAlarmManager.setCanScheduleExactAlarms(true)
        val launcher = ComponentName(app, "com.example.Main")
        shadowOf(app.packageManager).apply {
            addOrUpdateActivity(
                ActivityInfo().apply {
                    packageName = app.packageName
                    name = launcher.className
                }
            )
            addIntentFilterForActivity(
                launcher,
                IntentFilter(Intent.ACTION_MAIN).apply { addCategory(Intent.CATEGORY_LAUNCHER) },
            )
        }
        // A clock that starts at a full minute, in the evening.
        val bootedMs = SystemClock.elapsedRealtime()
        AlarmCenter.nowMs = { START_MS + SystemClock.elapsedRealtime() - bootedMs }
        // Longer than any test, because the simulated player hangs when it starts over.
        ShadowMediaPlayer.setMediaInfoProvider { ShadowMediaPlayer.MediaInfo(HOUR_MS, 0) }
        AlarmCenter.forget()
        service = Robolectric.buildService(AlarmService::class.java)
    }

    @AfterTest
    fun tearDown() {
        AlarmCenter.nowMs = { System.currentTimeMillis() }
        AlarmCenter.forget()
    }

    private fun planIn(minutes: Long): PlanMessage {
        val at = Instant.ofEpochMilli(AlarmCenter.nowMs()).atZone(ZoneId.systemDefault())
        return plan(at.plusMinutes(minutes).toLocalDateTime().toString().take(16))
    }

    private fun receive(action: String? = null) =
        AlarmReceiver().onReceive(app, Intent(app, AlarmReceiver::class.java).setAction(action))

    private fun waitMinutes(minutes: Long) {
        shadowOf(Looper.getMainLooper()).idleFor(minutes, TimeUnit.MINUTES)
    }

    /** Lets the time come and does what Android does with the calls that follow. */
    private fun ring() {
        assertEquals(AlarmScheduling.SCHEDULED, center.schedule(planIn(minutes = 5)))
        waitMinutes(5)
        receive()
        assertEquals(AlarmPhase.RINGING, center.state.value.phase)
        startService()
    }

    private fun startService() {
        val start = assertNotNull(shadowOf(app).nextStartedService)
        assertEquals(AlarmService::class.java.name, start.component?.className)
        service.create().startCommand(0, 1)
    }

    private fun openScreen(action: String? = null): ActivityController<RingActivity> =
        Robolectric.buildActivity(RingActivity::class.java, Intent(action)).setup()

    private fun press(activity: Activity, label: String) {
        val buttons = activity.window.decorView.all().filterIsInstance<Button>()
        buttons.single { it.text == label && it.visibility == View.VISIBLE }.performClick()
        shadowOf(Looper.getMainLooper()).idle()
    }

    private fun View.all(): List<View> =
        listOf(this) +
            ((this as? ViewGroup)?.let { group ->
                (0 until group.childCount).flatMap { group.getChildAt(it).all() }
            } ?: emptyList())

    @Test
    fun `sets an alarm clock for the wall time`() {
        val plan = planIn(minutes = 5)
        center.schedule(plan)
        val alarm = alarms.scheduledAlarms.single()
        assertEquals(plan.instantIn(ZoneId.systemDefault()), alarm.triggerAtMs)
        assertNotNull(alarm.alarmClockInfo)
    }

    @Test
    fun `refuses a time that has passed and keeps the old alarm`() {
        center.schedule(planIn(minutes = 5))
        val before = center.state.value
        assertEquals(AlarmScheduling.ALREADY_PASSED, center.schedule(planIn(minutes = -5)))
        assertEquals(before, center.state.value)
    }

    @Test
    @Config(sdk = [36])
    fun `needs the permission, and comes back when it is given`() {
        center.schedule(planIn(minutes = 5))
        ShadowAlarmManager.setCanScheduleExactAlarms(false)
        assertEquals(AlarmScheduling.PERMISSION_MISSING, center.schedule(planIn(minutes = 9)))

        // Taking the permission away ends the app and removes its alarms.
        AlarmCenter.forget()
        alarms.scheduledAlarms.clear()
        ShadowAlarmManager.setCanScheduleExactAlarms(true)
        receive(AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED)
        assertEquals(1, alarms.scheduledAlarms.size)
    }

    @Test
    fun `is set again after a restart`() {
        center.schedule(planIn(minutes = 5))
        val before = center.state.value
        AlarmCenter.forget()
        alarms.scheduledAlarms.clear()

        receive(Intent.ACTION_LOCKED_BOOT_COMPLETED)
        assertEquals(before, center.state.value)
        assertEquals(before.dueMs, alarms.scheduledAlarms.single().triggerAtMs)
    }

    @Test
    fun `moves with the time zone`() {
        center.schedule(planIn(minutes = 300))
        TimeZone.setDefault(TimeZone.getTimeZone("Asia/Dubai"))
        receive(Intent.ACTION_TIMEZONE_CHANGED)
        val expected = center.state.value.plan!!.instantIn(ZoneId.of("Asia/Dubai"))
        assertEquals(expected, alarms.scheduledAlarms.single().triggerAtMs)
    }

    @Test
    fun `hears about everything that can move or remove an alarm`() {
        for (action in
            listOf(
                Intent.ACTION_LOCKED_BOOT_COMPLETED,
                Intent.ACTION_BOOT_COMPLETED,
                Intent.ACTION_MY_PACKAGE_REPLACED,
                Intent.ACTION_TIME_CHANGED,
                Intent.ACTION_TIMEZONE_CHANGED,
                AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED,
            )) {
            val receivers = app.packageManager.queryBroadcastReceivers(Intent(action), 0)
            assertTrue(
                receivers.any { it.activityInfo.name == AlarmReceiver::class.java.name },
                action,
            )
        }
    }

    @Test
    fun `rings with a notification that can stop and snooze`() {
        ring()
        val notification = shadowOf(service.get()).lastForegroundNotification
        assertEquals(listOf("Snooze", "I'm up"), notification.actions.map { it.title.toString() })
        assertNotNull(notification.fullScreenIntent)
        val channel =
            app.getSystemService(NotificationManager::class.java)
                .getNotificationChannel(AlarmNotification.CHANNEL)
        assertNull(channel.sound)
        // The stop button has to open a screen, because only that may open the app.
        assertTrue(shadowOf(notification.actions[1].actionIntent).isActivityIntent)
    }

    @Test
    fun `an ended app comes back while it rings, and not after`() {
        ring()
        val backUp = alarms.scheduledAlarms.single()
        assertEquals(AlarmCenter.nowMs() + AlarmCenter.BACK_UP_MS, backUp.triggerAtMs)
        assertNull(backUp.alarmClockInfo)

        AlarmCenter.forget()
        waitMinutes(1)
        receive()
        val restart = shadowOf(app).nextStartedService
        assertEquals(AlarmService::class.java.name, restart.component?.className)
        assertEquals(
            AlarmCenter.nowMs() + AlarmCenter.BACK_UP_MS,
            alarms.scheduledAlarms.single().triggerAtMs,
        )

        center.stop()
        assertTrue(alarms.scheduledAlarms.isEmpty())
    }

    @Test
    fun `giving up removes the back-up`() {
        ring()
        center.giveUp()
        assertTrue(alarms.scheduledAlarms.isEmpty())
    }

    private val preferencesFolder =
        File(app.createDeviceProtectedStorageContext().dataDir, "shared_prefs")

    /** Plays a phone without any space left. */
    private fun fillPhone() {
        // Even a test that runs as root cannot write into a folder that is a file.
        preferencesFolder.deleteRecursively()
        preferencesFolder.writeText("")
    }

    @Test
    fun `a full phone still rings, snoozes and stops`() {
        center.schedule(planIn(minutes = 5))
        fillPhone()
        waitMinutes(5)
        receive()
        startService()
        assertEquals(AlarmPhase.RINGING, center.state.value.phase)
        receive(AlarmReceiver.ACTION_SNOOZE)
        assertEquals(AlarmPhase.SNOOZED, center.state.value.phase)
        center.stop()
        assertNotNull(center.state.value.stoppedMs)

        // Saved as soon as there is space again.
        preferencesFolder.delete()
        val stopped = center.state.value
        center.refresh()
        AlarmCenter.forget()
        assertEquals(stopped, center.state.value)
    }

    @Test
    fun `a full phone says that it cannot set an alarm`() {
        fillPhone()
        assertFailsWith<IllegalStateException> { center.schedule(planIn(minutes = 5)) }
        assertEquals(AlarmPhase.NONE, center.state.value.phase)
        assertTrue(alarms.scheduledAlarms.isEmpty())
    }

    @Test
    @Config(sdk = [36])
    fun `rings as media once the permission is gone`() {
        ring()
        assertEquals(
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED,
            service.get().foregroundServiceType,
        )
        ShadowAlarmManager.setCanScheduleExactAlarms(false)
        service.startCommand(0, 2)
        assertEquals(
            ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            service.get().foregroundServiceType,
        )
    }

    @Test
    fun `survives when Android refuses the service`() {
        center.schedule(planIn(minutes = 5))
        waitMinutes(5)
        receive()
        val refused = service.create().get()
        shadowOf(refused).setThrowInStartForeground(IllegalStateException("Not now"))
        service.startCommand(0, 1)
        assertTrue(shadowOf(refused).isStoppedBySelf)
        assertEquals(AlarmPhase.RINGING, center.state.value.phase)
        assertEquals(1, alarms.scheduledAlarms.size)

        // Nothing else would remove the notification that stands in for the service.
        val notifications = app.getSystemService(NotificationManager::class.java)
        assertEquals(AlarmNotification.ID, notifications.activeNotifications.single().id)
        center.stop()
        assertTrue(notifications.activeNotifications.isEmpty())

        // A refusal that comes after the end shows nothing.
        service.startCommand(0, 2)
        assertTrue(notifications.activeNotifications.isEmpty())
    }

    @Test
    fun `keeps playing when Android refuses the service later`() {
        ring()
        val playing = service.get()
        shadowOf(playing).setThrowInStartForeground(IllegalStateException("Not now"))
        service.startCommand(0, 2)
        assertFalse(shadowOf(playing).isStoppedBySelf)
        center.stop()
        assertTrue(shadowOf(playing).isStoppedBySelf)
    }

    @Test
    fun `knows when the phone would keep it silent`() = runBlocking {
        val host = GentleAlarmHost(app) { null }
        val audio = app.getSystemService(AudioManager::class.java)
        audio.setStreamVolume(AudioManager.STREAM_ALARM, 4, 0)
        assertEquals(emptyList(), host.silences())
        audio.setStreamVolume(AudioManager.STREAM_ALARM, 0, 0)
        app.getSystemService(NotificationManager::class.java)
            .setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_NONE)
        assertEquals(AlarmSilence.entries.toList(), host.silences())
    }

    @Test
    fun `gets louder and then vibrates`() {
        val players = mutableListOf<ShadowMediaPlayer>()
        ShadowMediaPlayer.setCreateListener { _, shadow -> players += shadow }
        val vibrator = shadowOf(app.getSystemService(Vibrator::class.java))
        ring()
        val player = players.single()
        assertEquals(0f, player.leftVolume)
        shadowOf(Looper.getMainLooper()).idleFor(30, TimeUnit.SECONDS)
        assertEquals(0.25f, player.leftVolume, absoluteTolerance = 0.01f)
        assertFalse(vibrator.isVibrating)
        waitMinutes(1)
        assertEquals(1f, player.leftVolume)
        assertTrue(vibrator.isVibrating)

        service.destroy()
        assertEquals(ShadowMediaPlayer.State.END, player.state)
        assertFalse(vibrator.isVibrating)
    }

    @Test
    fun `vibrates at once when no sound can be played`() {
        ShadowMediaPlayer.setMediaInfoProvider { throw IllegalArgumentException("Broken") }
        ring()
        assertTrue(shadowOf(app.getSystemService(Vibrator::class.java)).isVibrating)
    }

    @Test
    fun `snoozing ends the sound and rings again`() {
        ring()
        receive(AlarmReceiver.ACTION_SNOOZE)
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(shadowOf(service.get()).isStoppedBySelf)
        assertEquals(AlarmPhase.SNOOZED, center.state.value.phase)
        assertEquals(center.state.value.dueMs, alarms.scheduledAlarms.single().triggerAtMs)

        waitMinutes(5)
        receive()
        assertEquals(AlarmPhase.RINGING, center.state.value.phase)
    }

    @Test
    fun `gives up after ten minutes`() {
        ring()
        waitMinutes(9)
        assertEquals(AlarmPhase.RINGING, center.state.value.phase)
        waitMinutes(1)
        assertNotNull(center.state.value.missedMs)
        assertTrue(shadowOf(service.get()).isStoppedBySelf)
    }

    @Test
    fun `a service that starts too late ends itself`() {
        center.schedule(planIn(minutes = 5))
        service.create().startCommand(0, 1)
        assertNotNull(shadowOf(service.get()).lastForegroundNotification)
        assertTrue(shadowOf(service.get()).isStoppedBySelf)
    }

    @Test
    fun `the stop button on the screen opens the app`() {
        ring()
        val activity = openScreen().get()
        press(activity, "I'm up")
        assertNotNull(center.state.value.stoppedMs)
        assertEquals("com.example.Main", shadowOf(activity).nextStartedActivity.component?.className)
        assertTrue(activity.isFinishing)
    }

    @Test
    fun `the stop button in the notification opens the app`() {
        ring()
        val activity = openScreen(RingActivity.ACTION_STOP).get()
        assertNotNull(center.state.value.stoppedMs)
        assertEquals("com.example.Main", shadowOf(activity).nextStartedActivity.component?.className)
    }

    @Test
    fun `a locked phone is unlocked before the app opens`() {
        ring()
        val keyguard = shadowOf(app.getSystemService(KeyguardManager::class.java))
        keyguard.setKeyguardLocked(true)
        val activity = openScreen().get()
        press(activity, "I'm up")
        assertNotNull(center.state.value.stoppedMs)
        assertNull(shadowOf(activity).nextStartedActivity)
        assertFalse(activity.isFinishing)

        keyguard.setKeyguardLocked(false)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals("com.example.Main", shadowOf(activity).nextStartedActivity.component?.className)
    }

    @Test
    fun `the screen closes when the alarm ends elsewhere`() {
        ring()
        val activity = openScreen().get()
        center.snooze()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(activity.isFinishing)
    }

    @Test
    fun `offers no snooze when none is left`() {
        ring()
        service.destroy()
        repeat(2) {
            center.snooze()
            waitMinutes(5)
            receive()
        }
        assertEquals(0, center.state.value.snoozesLeft)
        val activity = openScreen().get()
        val shown =
            activity.window.decorView.all().filterIsInstance<Button>().filter {
                it.visibility == View.VISIBLE
            }
        assertEquals(listOf("I'm up"), shown.map { it.text })
        // Set NI_ALARM_SHOTS to a folder to look at the screen.
        System.getenv("NI_ALARM_SHOTS")?.let { shoot(activity, File(it, "last.png")) }
    }

    @Test
    fun `draws the screen`() {
        ring()
        val activity = openScreen().get()
        val start = assertNotNull(shoot(activity, null))
        waitMinutes(1)
        val risen = assertNotNull(shoot(activity, null))
        assertFalse(start.sameAs(risen), "The sun should have come up")
        System.getenv("NI_ALARM_SHOTS")?.let {
            save(start, File(it, "start.png"))
            save(risen, File(it, "risen.png"))
        }
    }

    private fun shoot(activity: Activity, file: File?): Bitmap {
        val view = activity.window.decorView
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        file?.let { save(bitmap, it) }
        return bitmap
    }

    private fun save(bitmap: Bitmap, file: File) {
        file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    @Test
    fun `tells the app the state and its changes`() = runBlocking {
        val host = GentleAlarmHost(app) { null }
        assertEquals(AlarmPhase.NONE, host.statuses().first().phase)
        host.schedule(planIn(minutes = 5))
        val status = host.statuses().first()
        assertEquals(AlarmPhase.SCHEDULED, status.phase)
        assertEquals(START_MS + 5 * 60_000, status.nextRingMs)
        assertFalse(host.requestPermission(AlarmPermission.NOTIFICATIONS))
        host.cancel()
        assertTrue(alarms.scheduledAlarms.isEmpty())
    }

    private companion object {
        const val HOUR_MS = 3_600_000
        val START_MS = Instant.parse("2026-12-28T17:00:00Z").toEpochMilli()
    }
}
