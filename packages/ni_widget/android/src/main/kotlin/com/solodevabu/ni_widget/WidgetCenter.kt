package com.solodevabu.ni_widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import androidx.glance.appwidget.updateAll
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/**
 * Decides what the widgets show. Glance, the clock and the app all come here.
 *
 * An alarm that does not wake the phone switches to the next entry. So a phone that lies on the
 * bedside table all night does nothing, and shows the morning when it is picked up.
 */
internal class WidgetCenter private constructor(private val context: Context) {
    private val store = WidgetStore(context)
    private val lock = Mutex()
    private val current = MutableStateFlow<WidgetScene?>(null)

    /** Null until [sync] has run once. */
    val scene: StateFlow<WidgetScene?> = current.asStateFlow()

    val isPlaced: Boolean
        get() =
            AppWidgetManager.getInstance(context)
                .getAppWidgetIds(ComponentName(context, InnWidgetReceiver::class.java))
                .isNotEmpty()

    /** Replaces the plan. Returns whether there is a widget that shows it. */
    suspend fun replace(plan: WidgetPlan): Boolean {
        withContext(Dispatchers.IO) { lock.withLock { store.save(plan) } }
        return refresh()
    }

    /** Draws every placed widget for this moment. Returns whether there is one. */
    suspend fun refresh(): Boolean {
        if (!isPlaced) return false
        sync()
        // A widget that Glance is still working on follows [scene], and this starts the others.
        InnGlanceWidget().updateAll(context)
        return true
    }

    /** Brings [scene] up to date and sets the alarm for the next change. */
    suspend fun sync() =
        withContext(Dispatchers.IO) {
            lock.withLock {
                val now = nowMs()
                val plan = store.load()
                current.value = plan?.let { sceneOf(it, it.at(now)) } ?: emptyScene()
                val next = plan?.nextChangeMs(now)
                if (next == null) forgetClock() else setClock(next)
            }
        }

    fun forgetClock() = alarms().cancel(clock())

    private fun setClock(ms: Long) =
        alarms().setWindow(AlarmManager.RTC, ms, WINDOW_MS, clock())

    private fun alarms() = context.getSystemService(AlarmManager::class.java)

    private fun clock(): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, ClockReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun sceneOf(plan: WidgetPlan, content: InnWidgetContent): WidgetScene {
        val picture = content.picture?.let { plan.pictures[it] }
        val bitmap = picture?.png?.let { BitmapFactory.decodeByteArray(it, 0, it.size) }
        return WidgetScene(
            title = content.title,
            message = content.message,
            label = content.label,
            picture =
                if (picture == null || bitmap == null) builtInPicture()
                else
                    ScenePicture(
                        bitmap,
                        focusLeft = picture.focusLeft.toInt(),
                        focusTop = picture.focusTop.toInt(),
                        focusWidth = picture.focusWidth.toInt(),
                        focusHeight = picture.focusHeight.toInt(),
                    ),
        )
    }

    private fun emptyScene(): WidgetScene {
        val title = context.getString(R.string.ni_widget_name)
        val message = context.getString(R.string.ni_widget_empty)
        return WidgetScene(title, message, "$title. $message", builtInPicture())
    }

    private fun builtInPicture(): ScenePicture {
        val bitmap =
            BitmapFactory.decodeResource(
                context.resources,
                R.drawable.ni_widget_inn,
                BitmapFactory.Options().apply { inScaled = false },
            )
        return ScenePicture(bitmap, 0, 0, bitmap.width, bitmap.height)
    }

    companion object {
        /** The shortest that Android allows for an alarm that need not be exact. */
        const val WINDOW_MS = 10 * 60 * 1000L

        /** The phone's clock. Only tests replace it. */
        var nowMs: () -> Long = { System.currentTimeMillis() }

        private var instance: WidgetCenter? = null

        /** One for the whole process, because Flutter, the receivers and Glance share it. */
        @Synchronized
        fun of(context: Context): WidgetCenter =
            instance ?: WidgetCenter(context.applicationContext).also { instance = it }

        /** Plays the end of the process in tests. */
        @Synchronized
        fun forget() {
            instance = null
        }
    }
}
