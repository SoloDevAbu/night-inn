package com.solodevabu.ni_widget

import android.appwidget.AppWidgetHost
import android.appwidget.AppWidgetHostView
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.Bundle
import android.os.ParcelFileDescriptor
import android.view.View
import android.view.ViewGroup
import androidx.test.platform.app.InstrumentationRegistry
import java.io.ByteArrayOutputStream
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue
import kotlinx.coroutines.runBlocking

/** Plays the launcher, and looks at what Android really shows there. */
class RealWidgetTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val manager = AppWidgetManager.getInstance(context)
    private lateinit var host: AppWidgetHost
    private lateinit var view: AppWidgetHostView

    @BeforeTest
    fun place() {
        shell("appwidget grantbind --package ${context.packageName} --user 0")
        val provider = ComponentName(context, InnWidgetReceiver::class.java)
        instrumentation.runOnMainSync {
            host = AppWidgetHost(context, 1)
            host.startListening()
            val id = host.allocateAppWidgetId()
            val size =
                Bundle().apply {
                    putInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320)
                    putInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 320)
                    putInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 240)
                    putInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 240)
                }
            assertTrue(manager.bindAppWidgetIdIfAllowed(id, provider, size))
            view = host.createView(context, id, manager.getAppWidgetInfo(id))
        }
    }

    @AfterTest
    fun remove() {
        instrumentation.runOnMainSync {
            host.stopListening()
            host.deleteHost()
        }
        WidgetCenter.nowMs = { System.currentTimeMillis() }
        shell("appwidget revokebind --package ${context.packageName} --user 0")
    }

    @Test
    fun showsThePlanAndFollowsTheClock() = runBlocking {
        val start = System.currentTimeMillis()
        val content = { name: String ->
            InnWidgetContent(title = "Night Inn", message = name, label = name, picture = name)
        }
        val entries =
            listOf(
                EntryMessage(start, content("dusk")),
                EntryMessage(start + 3_600_000, content("night")),
            )
        val pictures = mapOf("dusk" to picture(Color.RED), "night" to picture(Color.BLUE))

        assertEquals(WidgetUpdate.UPDATED, HomeScreenWidget(context).update(entries, pictures))
        assertEquals(Color.RED, colorOnceShown("dusk"))

        // While Glance still works on the widget, and with the text and picture both new.
        WidgetCenter.nowMs = { start + 3_600_000 }
        assertTrue(WidgetCenter.of(context).refresh())
        assertEquals(Color.BLUE, colorOnceShown("night"))
    }

    /** Waits until the widget says [label], and returns the color of its picture. */
    private fun colorOnceShown(label: String): Int {
        val deadline = System.currentTimeMillis() + 60_000
        while (System.currentTimeMillis() < deadline) {
            var color: Int? = null
            instrumentation.runOnMainSync {
                if (find(view, label) != null) {
                    val exactly = { size: Int ->
                        View.MeasureSpec.makeMeasureSpec(size, View.MeasureSpec.EXACTLY)
                    }
                    view.measure(exactly(640), exactly(480))
                    view.layout(0, 0, 640, 480)
                    val drawn = Bitmap.createBitmap(640, 480, Bitmap.Config.ARGB_8888)
                    view.draw(Canvas(drawn))
                    color = drawn.getPixel(320, 100)
                }
            }
            color?.let { return it }
            Thread.sleep(200)
        }
        return assertNotNull(null, "The widget never said $label")
    }

    private fun find(view: View, label: String): View? {
        if (view.contentDescription == label) return view
        if (view !is ViewGroup) return null
        return (0 until view.childCount).firstNotNullOfOrNull { find(view.getChildAt(it), label) }
    }

    private fun picture(color: Int): InnWidgetPicture {
        val bitmap = Bitmap.createBitmap(100, 100, Bitmap.Config.ARGB_8888)
        bitmap.eraseColor(color)
        val png = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, png)
        return InnWidgetPicture(png.toByteArray(), 0, 0, 100, 100)
    }

    private fun shell(command: String) =
        ParcelFileDescriptor.AutoCloseInputStream(
                instrumentation.uiAutomation.executeShellCommand(command)
            )
            .use { it.readBytes() }
}
