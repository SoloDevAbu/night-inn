package com.solodevabu.ni_widget

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/** How Android and the launcher reach the widget. */
internal class InnWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget = InnGlanceWidget()

    /** The last widget is gone. */
    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        WidgetCenter.of(context).forgetClock()
    }
}

/** Called when the next entry is due, and when the phone's clock was changed. */
internal class ClockReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        CoroutineScope(Dispatchers.Default).launch {
            try {
                WidgetCenter.of(context).refresh()
            } finally {
                pending.finish()
            }
        }
    }
}
