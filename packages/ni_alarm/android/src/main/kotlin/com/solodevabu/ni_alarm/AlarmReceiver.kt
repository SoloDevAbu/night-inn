package com.solodevabu.ni_alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Called when it is time, and when the phone has forgotten the alarm or may ring it at the wrong
 * moment: after a restart, an update, a clock change, a new time zone or a new permission. Each time
 * the answer is the same.
 */
internal class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val center = AlarmCenter.of(context)
        if (intent.action == ACTION_SNOOZE) center.snooze() else center.refresh()
    }

    companion object {
        const val ACTION_SNOOZE = "com.solodevabu.ni_alarm.SNOOZE"
    }
}
