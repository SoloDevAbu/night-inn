package com.solodevabu.ni_widget

import android.app.AlarmManager
import android.app.Application
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Typeface
import java.io.ByteArrayOutputStream
import java.io.File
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
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** Runs the real storage, clock and drawing on a simulated phone. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [28, 36], qualifiers = "w360dp-h780dp-xhdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class WidgetOnPhoneTest {
    private val app: Application = RuntimeEnvironment.getApplication()
    private val alarms = shadowOf(app.getSystemService(AlarmManager::class.java))
    private val widgets = shadowOf(AppWidgetManager.getInstance(app))
    private val provider = ComponentName(app, InnWidgetReceiver::class.java)
    private val center
        get() = WidgetCenter.of(app)

    private var now = 1_000_000L

    @BeforeTest
    fun setUp() {
        WidgetCenter.nowMs = { now }
        WidgetCenter.forget()
        shadowOf(app.packageManager).setSystemFeature(PackageManager.FEATURE_APP_WIDGETS, true)
    }

    @AfterTest
    fun tearDown() {
        WidgetCenter.nowMs = { System.currentTimeMillis() }
        WidgetCenter.forget()
    }

    private fun pictureOf(bitmap: Bitmap, focus: IntArray = intArrayOf(0, 0, 1, 1)) =
        InnWidgetPicture(
            png =
                ByteArrayOutputStream()
                    .also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
                    .toByteArray(),
            focusLeft = focus[0].toLong(),
            focusTop = focus[1].toLong(),
            focusWidth = focus[2].toLong(),
            focusHeight = focus[3].toLong(),
        )

    /** The assets of the app are not there in the tests of a plugin. */
    private fun painter() =
        WidgetPainter(app) { Typeface.createFromFile(File("../../../assets/fonts/$it")) }

    private fun plain(color: Int, width: Int = 4, height: Int = 4) =
        Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(color) }

    @Test
    fun `keeps the plan over the end of the app`() {
        assertNull(WidgetStore(app).load())
        val picture = pictureOf(plain(Color.RED), intArrayOf(1, 2, 3, 4))
        val plan = planOf(5L to "Gute Nacht 🌙", 9L to "später", pictures = mapOf("später" to picture))
        WidgetStore(app).save(plan)

        val loaded = assertNotNull(WidgetStore(app).load())
        assertEquals(plan.entries, loaded.entries)
        val kept = loaded.pictures.getValue("später")
        assertContentEquals(picture.png, kept.png)
        assertEquals(
            listOf(1L, 2L, 3L, 4L),
            listOf(kept.focusLeft, kept.focusTop, kept.focusWidth, kept.focusHeight),
        )
    }

    @Test
    fun `a broken file counts as none`() {
        val file = File(app.filesDir, "ni_widget.bin")
        WidgetStore(app).save(planOf(5L to "night"))
        val whole = file.readBytes()
        for (broken in listOf(ByteArray(0), whole.copyOf(20), ByteArray(40) { 0x7f })) {
            file.writeBytes(broken)
            assertNull(WidgetStore(app).load())
        }
    }

    @Test
    fun `follows the plan with an alarm that does not wake the phone`() = runBlocking {
        val pictures = mapOf("night" to pictureOf(plain(Color.BLUE)))
        WidgetStore(app).save(planOf(now to "dusk", now + 60_000 to "night", pictures = pictures))
        center.sync()
        assertEquals("dusk", center.scene.value?.message)
        val alarm = assertNotNull(alarms.peekNextScheduledAlarm())
        assertEquals(now + 60_000, alarm.triggerAtMs)
        assertEquals(AlarmManager.RTC, alarm.type)

        // The process may have ended in between.
        WidgetCenter.forget()
        now += 60_000
        center.sync()
        val scene = assertNotNull(center.scene.value)
        assertEquals("night", scene.message)
        assertEquals("night, seen", scene.label)
        assertEquals(Color.BLUE, scene.picture.bitmap.getPixel(0, 0))
        assertNull(alarms.peekNextScheduledAlarm(), "nothing comes after the last entry")
    }

    @Test
    fun `invites to open the app before there is a plan`() = runBlocking {
        center.sync()
        val scene = assertNotNull(center.scene.value)
        assertEquals("Tap to open your inn", scene.message)
        assertEquals(272, scene.picture.bitmap.width)
        assertNull(alarms.peekNextScheduledAlarm())
    }

    @Test
    fun `does no work without a widget, but keeps the plan`() = runBlocking {
        val host = HomeScreenWidget(app)
        val plan = planOf(now to "dusk", now + 60_000 to "night")
        assertEquals(WidgetUpdate.NOT_PLACED, host.update(plan.entries, plan.pictures))
        assertNull(center.scene.value)
        assertNull(alarms.peekNextScheduledAlarm())
        assertNotNull(WidgetStore(app).load())
        Unit
    }

    @Test
    fun `says when the phone has no widgets`() = runBlocking {
        shadowOf(app.packageManager).setSystemFeature(PackageManager.FEATURE_APP_WIDGETS, false)
        val host = HomeScreenWidget(app)
        val plan = planOf(now to "dusk")
        assertEquals(WidgetUpdate.UNSUPPORTED, host.update(plan.entries, plan.pictures))
        assertFalse(host.canRequestPin())
        assertFalse(host.requestPin())
    }

    @Test
    fun `offers the widget if the launcher can`() = runBlocking {
        val host = HomeScreenWidget(app)
        widgets.setRequestPinAppWidgetSupported(false)
        assertFalse(host.requestPin())
        widgets.setRequestPinAppWidgetSupported(true)
        assertTrue(host.canRequestPin())
        assertTrue(host.requestPin())
        assertTrue(center.isPlaced)
        assertEquals(1, AppWidgetManager.getInstance(app).getAppWidgetIds(provider).size)
    }

    @Test
    fun `enlarges by whole pixels and keeps the focus in view`() {
        // Every art pixel has a color of its own.
        val art = plain(Color.BLACK, 60, 50)
        for (x in 0 until 60) for (y in 0 until 50) art.setPixel(x, y, Color.rgb(x, y, 200))
        val picture = ScenePicture(art, focusLeft = 10, focusTop = 5, focusWidth = 20, focusHeight = 30)
        for ((width, height) in listOf(640 to 480, 300 to 500, 700 to 300, 200 to 200)) {
            val drawn = painter().paint(WidgetScene("Inn", "Hi", "", picture), width, height)
            assertEquals(width to height, drawn.width to drawn.height)
            var scale = 0
            // From the bottom of the picture up, one column in the middle.
            var y = height - 1
            while (Color.blue(drawn.getPixel(0, y)) != 200) y--
            val bottom = Color.green(drawn.getPixel(0, y))
            while (y >= 0 && Color.green(drawn.getPixel(0, y)) == bottom) {
                scale++
                y--
            }
            assertTrue(scale >= 1)
            // The next art row has the same height.
            assertEquals(bottom - 1, Color.green(drawn.getPixel(0, y)))
            assertEquals(bottom - 1, Color.green(drawn.getPixel(0, y - scale + 1)))
            assertEquals(bottom - 2, Color.green(drawn.getPixel(0, y - scale)))
            // No gap at any edge.
            for (x in listOf(0, width / 2, width - 1)) {
                assertEquals(200, Color.blue(drawn.getPixel(x, 0)), "$width x $height at $x")
            }
            // The ground floor stays, even on a low widget.
            assertTrue(bottom >= 34, "$width x $height ends at $bottom")
        }
    }

    @Test
    fun `stays below the size that Android allows`() {
        val drawn = painter().paint(scene(), 1440, 1500)
        // Upright, sideways and one more.
        assertTrue(3L * drawn.byteCount <= 720L * 1560 * 4 * 3 / 2)
    }

    @Test
    fun `leaves room for the inn at every size and text size`() {
        val folder = File("../../../build/ni_widget/images").apply { mkdirs() }
        for ((textSize, most) in listOf(1f to 0.55, 2f to 0.8)) {
            RuntimeEnvironment.setFontScale(textSize)
            for ((width, height) in listOf(320 to 240, 160 to 130, 320 to 110, 110 to 110)) {
                val drawn = painter().paint(scene(), width * 2, height * 2)
                val name = "${RuntimeEnvironment.getApiLevel()}_${width}x${height}_$textSize"
                File(folder, "$name.png").outputStream().use {
                    drawn.compress(Bitmap.CompressFormat.PNG, 100, it)
                }
                val sign = (0 until height * 2).count { drawn.getPixel(0, it) == PANEL }
                assertTrue(sign > 0 && sign <= most * height * 2, "$name has a sign of $sign")
            }
        }
    }

    /** The whole inn, as the app paints it. */
    private fun scene(): WidgetScene {
        val art = BitmapFactory.decodeFile("../../../test/features/home_widget/goldens/night.png")
        return WidgetScene(
            "The Sleepy Bat",
            "Bedtime! Open the inn.",
            "",
            ScenePicture(art, focusLeft = 40, focusTop = 152, focusWidth = 192, focusHeight = 224),
        )
    }

    private companion object {
        const val PANEL = 0xFF2A2350.toInt()
    }
}
