package com.solodevabu.ni_alarm

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.provider.Settings

internal class AlarmPermissions(private val context: Context) {
    private val notifications = context.getSystemService(NotificationManager::class.java)
    private val audio = context.getSystemService(AudioManager::class.java)
    private val asked = context.getSharedPreferences("ni_alarm_asked", Context.MODE_PRIVATE)

    fun missing(): List<AlarmPermission> = AlarmPermission.entries.filterNot(::has)

    private fun has(permission: AlarmPermission): Boolean =
        when (permission) {
            AlarmPermission.EXACT_ALARMS -> AlarmCenter.of(context).canSchedule
            AlarmPermission.NOTIFICATIONS ->
                notifications.areNotificationsEnabled() && !isChannelOff()
            AlarmPermission.FULL_SCREEN ->
                Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
                    notifications.canUseFullScreenIntent()
        }

    private fun isChannelOff() =
        notifications.getNotificationChannel(AlarmNotification.CHANNEL)?.importance ==
            NotificationManager.IMPORTANCE_NONE

    fun silences(): List<AlarmSilence> = buildList {
        if (audio.getStreamVolume(AudioManager.STREAM_ALARM) == 0) add(AlarmSilence.VOLUME)
        val filter = notifications.currentInterruptionFilter
        if (filter == NotificationManager.INTERRUPTION_FILTER_NONE) {
            add(AlarmSilence.TOTAL_SILENCE)
        }
    }

    fun request(permission: AlarmPermission, activity: Activity): Boolean =
        when (permission) {
            AlarmPermission.EXACT_ALARMS ->
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                    open(activity, Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
            AlarmPermission.NOTIFICATIONS -> requestNotifications(activity)
            AlarmPermission.FULL_SCREEN ->
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
                    open(activity, Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
        }

    private fun requestNotifications(activity: Activity): Boolean {
        if (canAskForNotifications(activity)) {
            asked.edit().putBoolean(ASKED, true).apply()
            activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
            return true
        }
        val settings =
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
        return start(activity, settings)
    }

    /** Android answers for the user, without a question, once they have refused twice. */
    private fun canAskForNotifications(activity: Activity): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return false
        val permission = Manifest.permission.POST_NOTIFICATIONS
        if (context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) {
            return false
        }
        return !asked.getBoolean(ASKED, false) ||
            activity.shouldShowRequestPermissionRationale(permission)
    }

    private fun open(activity: Activity, action: String) =
        start(activity, Intent(action, Uri.fromParts("package", context.packageName, null)))

    private fun start(activity: Activity, intent: Intent): Boolean =
        try {
            activity.startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }

    private companion object {
        const val ASKED = "notifications"
    }
}
