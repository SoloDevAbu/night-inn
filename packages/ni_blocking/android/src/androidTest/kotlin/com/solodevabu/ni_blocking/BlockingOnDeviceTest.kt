package com.solodevabu.ni_blocking

import android.content.Context
import android.content.Intent
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.provider.Settings
import android.telecom.TelecomManager
import android.view.KeyEvent
import android.view.accessibility.AccessibilityNodeInfo
import androidx.test.platform.app.InstrumentationRegistry
import java.util.UUID
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking

/** Blocks a real app on a real system, with the permissions that a user would give. */
class BlockingOnDeviceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context: Context = instrumentation.targetContext
    private val apps = PhoneApps(context)
    private val blocker = AndroidAppBlocker(context) { null }
    private val night = UUID.randomUUID().toString()

    /** Any app that comes with the system will do. */
    private val app = apps.blockable().first().id

    @BeforeTest
    fun givePermissions() {
        allow("GET_USAGE_STATS")
        allow("SYSTEM_ALERT_WINDOW")
        // Lets the test start the service, although it has no screen of its own.
        shell("cmd deviceidle whitelist +${context.packageName}")
        shell("input keyevent KEYCODE_WAKEUP")
        shell("wm dismiss-keyguard")
        apps.goHome()
    }

    @AfterTest
    fun stop() {
        onMain { blocker.stop() }
        waitFor("the service to end") { !BlockingService.running }
        shell("am force-stop $app")
        onMain { blocker.deleteEvents(night) }
    }

    @Test
    fun coversABlockedAppUntilItIsUnlocked() {
        assertEquals(BlockingStart.STARTED, start())

        openApp()
        waitFor("the block screen") { find(TITLE) != null }
        waitFor("the app to be left") { apps.isHome(front()) }
        assertNotNull(find(MESSAGE))
        assertEquals(listOf(BlockingEventKind.ATTEMPT), kinds())

        tap(CLOSE)
        waitFor("the block screen to go") { find(TITLE) == null }

        openApp()
        waitFor("the block screen again") { find(TITLE) != null }
        assertEquals(2, kinds().size)

        tap(UNLOCK)
        waitFor("the unlocked app") { front() == app && find(TITLE) == null }
        assertNull(onMain { blocker.activePlan() })
        assertEquals(BlockingEventKind.EMERGENCY_UNLOCK, kinds().last())
        // Long enough for several looks.
        SystemClock.sleep(3_000)
        assertNull(find(TITLE))
        assertEquals(3, kinds().size)
    }

    @Test
    fun measuresTheTimeInChosenAppsOnly() {
        val from = System.currentTimeMillis()
        openApp()
        waitFor("the app") { front() == app }
        SystemClock.sleep(1_000)
        val later = System.currentTimeMillis()
        SystemClock.sleep(3_000)
        apps.goHome()
        waitFor("the app to be left") { apps.isHome(front()) }
        fun used(appIds: List<String>, since: Long = from) =
            onMain { blocker.timeInApps(appIds, since, System.currentTimeMillis()) }

        // The entries reach the log a little late.
        waitFor("the time in the app") { used(listOf(app)).sumOf { it.toMs - it.fromMs } >= 2_000 }
        assertTrue(used(listOf(app)).all { it.fromMs >= from && it.toMs > it.fromMs })
        assertTrue(used(listOf("com.example.gone")).isEmpty())

        // It was in front already, as after an unlock from the notice.
        val rest = used(listOf(app), since = later)
        assertTrue(rest.sumOf { it.toMs - it.fromMs } >= 2_000)
        assertTrue(rest.all { it.fromMs >= later })
    }

    @Test
    fun theBackButtonClosesTheBlockScreen() {
        start()
        openApp()
        waitFor("the block screen") { find(TITLE) != null }
        shell("input keyevent ${KeyEvent.KEYCODE_BACK}")
        waitFor("the block screen to go") { find(TITLE) == null }
        assertNotNull(onMain { blocker.activePlan() })
    }

    @Test
    fun settingsStayUsableAndHideTheBlockScreen() {
        start()
        openApp()
        waitFor("the block screen") { find(TITLE) != null }
        shell("am start -a ${Settings.ACTION_SETTINGS}")
        waitFor("the block screen to go") { find(TITLE) == null }
        assertEquals(1, kinds().size)
    }

    @Test
    fun theNoticeUnlocksToo() {
        start()
        BlockingReceiver.unlockIntent(context).send()
        waitFor("the plan to end") { BlockingEngine.of(context).current() == null }
        waitFor("the service to end") { !BlockingService.running }
        openApp()
        waitFor("the app") { front() == app }
        SystemClock.sleep(2_000)
        assertNull(find(TITLE))
    }

    @Test
    fun comesBackAfterTheServiceWasEnded() {
        start()
        waitFor("the service") { BlockingService.running }
        context.stopService(Intent(context, BlockingService::class.java))
        waitFor("the service to end") { !BlockingService.running }
        assertNotNull(BlockingEngine.of(context).current())

        BlockingReceiver.checkIntent(context).send()

        waitFor("the service to come back") { BlockingService.running }
        openApp()
        waitFor("the block screen") { find(TITLE) != null }
        assertEquals(listOf(BlockingEventKind.ATTEMPT), kinds())
    }

    @Test
    fun staysOffWithoutAPlan() {
        onMain { BlockingReceiver().onReceive(context, Intent(Intent.ACTION_BOOT_COMPLETED)) }
        SystemClock.sleep(2_000)
        assertFalse(BlockingService.running)
    }

    @Test
    fun endsByItselfInTheMorning() {
        val end = System.currentTimeMillis() + 5_000
        start(untilMs = end)
        openApp()
        waitFor("the block screen") { find(TITLE) != null }
        waitFor("the service to end") { !BlockingService.running }
        assertNull(find(TITLE))
        assertEquals(BlockingEventKind.FINISHED, kinds().last())
    }

    @Test
    fun losingAPermissionIsAnInterruption() {
        start()
        waitFor("the service") { BlockingService.running }
        shell("appops set ${context.packageName} GET_USAGE_STATS ignore")
        waitFor("the interruption") { kinds() == listOf(BlockingEventKind.INTERRUPTED) }
        assertEquals(BlockingStart.PERMISSION_MISSING, start())
        assertTrue(BlockingPermission.USAGE_ACCESS in onMain { blocker.missingPermissions() })

        allow("GET_USAGE_STATS")
        openApp()
        waitFor("the block screen") { find(TITLE) != null }
    }

    @Test
    fun neverOffersWhatMustStayUsable() {
        val offered = apps.blockable().map { it.id }.toSet()
        val dialer = context.getSystemService(TelecomManager::class.java).defaultDialerPackage
        val settings = component(Intent(Settings.ACTION_SETTINGS))
        val home =
            component(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME))
        for (id in listOfNotNull(dialer, settings, home, context.packageName)) {
            assertFalse(id in offered, "$id is offered")
            assertEquals(BlockingStart.NOTHING_TO_BLOCK, start(listOf(id)))
        }
        assertNull(onMain { blocker.activePlan() })
    }

    @Test
    fun hasAnIconForEveryApp() {
        val png = byteArrayOf(0x89.toByte(), 'P'.code.toByte(), 'N'.code.toByte())
        val icon = assertNotNull(onMain { blocker.appIcon(app) })
        assertContentEquals(png, icon.copyOf(3))
        assertNull(onMain { blocker.appIcon("com.example.gone") })
    }

    private fun start(
        appIds: List<String> = listOf(app),
        untilMs: Long = System.currentTimeMillis() + 3_600_000,
    ) =
        onMain {
            blocker.start(
                PlanMessage(
                    night,
                    appIds,
                    untilMs,
                    BlockScreen(TITLE, MESSAGE, CLOSE, UNLOCK),
                    BlockingNotice("Night Inn", "Apps are closed", "Unlock now"),
                )
            )
        }

    private fun openApp() {
        val component = context.packageManager.getLaunchIntentForPackage(app)!!.component!!
        shell("am start -n ${component.flattenToShortString()}")
    }

    private fun component(intent: Intent) =
        context.packageManager.resolveActivity(intent, 0)?.activityInfo?.packageName

    private fun front(): String {
        val now = System.currentTimeMillis()
        return UsageLog(context).latest(now - 60_000, now + 10_000)?.appId.orEmpty()
    }

    private fun kinds() = onMain { blocker.events(night) }.map { it.kind }

    private fun find(text: String): AccessibilityNodeInfo? =
        instrumentation.uiAutomation.rootInActiveWindow
            ?.findAccessibilityNodeInfosByText(text)
            ?.firstOrNull()

    private fun tap(text: String) {
        assertTrue(assertNotNull(find(text)).performAction(AccessibilityNodeInfo.ACTION_CLICK))
    }

    private fun <T> onMain(call: suspend () -> T): T {
        var result: Result<T>? = null
        instrumentation.runOnMainSync { result = runCatching { runBlocking { call() } } }
        return result!!.getOrThrow()
    }

    private fun waitFor(what: String, done: () -> Boolean) {
        val deadline = SystemClock.elapsedRealtime() + 20_000
        while (!done()) {
            assertTrue(SystemClock.elapsedRealtime() < deadline, "Waited too long for $what")
            SystemClock.sleep(100)
        }
    }

    private fun allow(operation: String) =
        shell("appops set ${context.packageName} $operation allow")

    private fun shell(command: String) {
        val output = instrumentation.uiAutomation.executeShellCommand(command)
        // Reading to the end waits until the command is done.
        ParcelFileDescriptor.AutoCloseInputStream(output).use { it.readBytes() }
    }

    private companion object {
        const val TITLE = "The inn is closed"
        const val MESSAGE = "Your guests are asleep"
        const val CLOSE = "Good night"
        const val UNLOCK = "Emergency"
    }
}
