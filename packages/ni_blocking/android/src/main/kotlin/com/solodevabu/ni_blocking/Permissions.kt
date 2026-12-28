package com.solodevabu.ni_blocking

import android.Manifest
import android.app.Activity
import android.app.ActivityManager
import android.app.AppOpsManager
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings

/** Checks and asks for what blocking needs. */
internal class Permissions(private val context: Context) {
    /** False on phones with little memory, where Android 10 and later allow no overlay. */
    fun canEverBlock(): Boolean {
        val lowMemory = context.getSystemService(ActivityManager::class.java).isLowRamDevice
        return !lowMemory ||
            Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            Settings.canDrawOverlays(context)
    }

    fun canBlock() = hasUsageAccess() && Settings.canDrawOverlays(context)

    fun missing(): List<BlockingPermission> =
        BlockingPermission.entries.filterNot {
            when (it) {
                BlockingPermission.USAGE_ACCESS -> hasUsageAccess()
                BlockingPermission.OVERLAY -> Settings.canDrawOverlays(context)
                BlockingPermission.NOTIFICATIONS ->
                    context
                        .getSystemService(NotificationManager::class.java)
                        .areNotificationsEnabled()
                BlockingPermission.UNRESTRICTED_BATTERY ->
                    context
                        .getSystemService(PowerManager::class.java)
                        .isIgnoringBatteryOptimizations(context.packageName)
            }
        }

    /** Returns whether something opened. */
    fun request(permission: BlockingPermission, activity: Activity?): Boolean =
        when (permission) {
            // Android 10 and later open this app's own page, older phones the list of all apps.
            BlockingPermission.USAGE_ACCESS ->
                open(activity, Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS, thisApp())) ||
                    open(activity, Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
            BlockingPermission.OVERLAY ->
                open(activity, Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, thisApp())) ||
                    open(activity, Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION))
            BlockingPermission.NOTIFICATIONS -> requestNotifications(activity)
            // The app's own page leads to its battery setting. The direct question needs a
            // permission that Google Play allows few apps to have.
            BlockingPermission.UNRESTRICTED_BATTERY ->
                open(activity, Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, thisApp()))
        }

    private fun requestNotifications(activity: Activity?): Boolean {
        val permission = Manifest.permission.POST_NOTIFICATIONS
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                activity != null &&
                activity.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED
        ) {
            // Android stops asking after two refusals, and then only the settings help.
            val memory = context.getSharedPreferences("ni_blocking", Context.MODE_PRIVATE)
            val asked = memory.getBoolean(ASKED, false)
            if (!asked || activity.shouldShowRequestPermissionRationale(permission)) {
                memory.edit().putBoolean(ASKED, true).apply()
                activity.requestPermissions(arrayOf(permission), REQUEST_CODE)
                return true
            }
        }
        return open(
            activity,
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName),
        )
    }

    @Suppress("DEPRECATION") // Android offers no newer way to ask.
    private fun hasUsageAccess(): Boolean {
        val operations = context.getSystemService(AppOpsManager::class.java)
        val uid = Process.myUid()
        val mode =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                operations.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    uid,
                    context.packageName,
                )
            } else {
                operations.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    uid,
                    context.packageName,
                )
            }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun thisApp() = Uri.fromParts("package", context.packageName, null)

    private fun open(activity: Activity?, intent: Intent): Boolean =
        try {
            if (activity != null) {
                activity.startActivity(intent)
            } else {
                context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }

    private companion object {
        const val ASKED = "asked_for_notifications"
        const val REQUEST_CODE = 0x4E42 // Nobody waits for the answer.
    }
}
