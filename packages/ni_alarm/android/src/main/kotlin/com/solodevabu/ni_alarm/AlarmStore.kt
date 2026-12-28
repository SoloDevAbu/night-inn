package com.solodevabu.ni_alarm

import android.content.Context
import android.content.SharedPreferences

/** Keeps the alarm on the phone, where it can be read even before the first unlock. */
internal class AlarmStore(context: Context) {
    private val preferences: SharedPreferences =
        context.createDeviceProtectedStorageContext()
            .getSharedPreferences("ni_alarm", Context.MODE_PRIVATE)

    fun load(): AlarmState {
        val phase = preferences.getString("phase", null) ?: return AlarmState()
        return AlarmState(
            phase = AlarmPhase.valueOf(phase),
            plan = loadPlan(),
            snoozesLeft = preferences.getLong("snoozesLeft", 0),
            dueMs = long("dueMs"),
            stoppedMs = long("stoppedMs"),
            missedMs = long("missedMs"),
            canReturn = preferences.getBoolean("canReturn", false),
        )
    }

    /**
     * Written at once, because the process may end right after an alarm. Returns false if the phone
     * could not, such as when its storage is full.
     */
    fun save(state: AlarmState): Boolean {
        val editor =
            preferences
                .edit()
                .clear()
                .putString("phase", state.phase.name)
                .putLong("snoozesLeft", state.snoozesLeft)
                .putBoolean("canReturn", state.canReturn)
        state.dueMs?.let { editor.putLong("dueMs", it) }
        state.stoppedMs?.let { editor.putLong("stoppedMs", it) }
        state.missedMs?.let { editor.putLong("missedMs", it) }
        state.plan?.let {
            editor
                .putString("nightId", it.nightId)
                .putString("localTime", it.localTime)
                .putLong("rampMs", it.rampMs)
                .putLong("snoozeMs", it.snoozeMs)
                .putLong("maxSnoozes", it.maxSnoozes)
                .putLong("ringForMs", it.ringForMs)
                .putBoolean("vibrate", it.vibrate)
                .putString("title", it.text.title)
                .putString("stopLabel", it.text.stopLabel)
                .putString("snoozeLabel", it.text.snoozeLabel)
        }
        return editor.commit()
    }

    private fun loadPlan(): PlanMessage? {
        val nightId = preferences.getString("nightId", null) ?: return null
        return PlanMessage(
            nightId = nightId,
            localTime = preferences.getString("localTime", null)!!,
            rampMs = preferences.getLong("rampMs", 0),
            snoozeMs = preferences.getLong("snoozeMs", 0),
            maxSnoozes = preferences.getLong("maxSnoozes", 0),
            ringForMs = preferences.getLong("ringForMs", 0),
            vibrate = preferences.getBoolean("vibrate", true),
            text =
                AlarmText(
                    title = preferences.getString("title", null)!!,
                    stopLabel = preferences.getString("stopLabel", null)!!,
                    snoozeLabel = preferences.getString("snoozeLabel", null)!!,
                ),
        )
    }

    private fun long(key: String): Long? =
        if (preferences.contains(key)) preferences.getLong(key, 0) else null
}
