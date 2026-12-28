package com.solodevabu.ni_blocking

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import android.provider.AlarmClock
import android.provider.Settings
import android.telecom.TelecomManager
import java.io.ByteArrayOutputStream
import java.text.Collator
import kotlin.math.roundToInt

/** The apps on the phone, and which of them must never be blocked. */
internal class PhoneApps(private val context: Context) {
    private val packages = context.packageManager

    /** Apps that the user may choose, sorted by name in the phone's language. */
    fun blockable(): List<AppMessage> {
        val protected = protectedApps()
        val byName = Collator.getInstance()
        return packages
            .queryIntentActivities(launcherIntent(), 0)
            .distinctBy { it.activityInfo.packageName }
            .filter { it.activityInfo.packageName !in protected }
            .map {
                AppMessage(
                    id = it.activityInfo.packageName,
                    name = it.activityInfo.applicationInfo.loadLabel(packages).toString(),
                )
            }
            .sortedWith { a, b -> byName.compare(a.name, b.name) }
    }

    /** The ids of [chosen] that are installed and may be blocked. */
    fun blockableOf(chosen: Collection<String>): List<String> {
        val protected = protectedApps()
        return chosen.distinct().filter {
            it !in protected &&
                packages.queryIntentActivities(launcherIntent().setPackage(it), 0).isNotEmpty()
        }
    }

    /** A PNG, or null if the app is gone. */
    fun icon(appId: String): ByteArray? {
        val icon =
            try {
                packages.getApplicationIcon(appId)
            } catch (_: PackageManager.NameNotFoundException) {
                return null
            }
        val size = (ICON_DP * context.resources.displayMetrics.density).roundToInt()
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        icon.setBounds(0, 0, size, size)
        icon.draw(Canvas(bitmap))
        return ByteArrayOutputStream().use {
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)
            bitmap.recycle()
            it.toByteArray()
        }
    }

    /**
     * Apps that must stay usable whatever the user chose: this app, the phone, emergency help,
     * settings, clocks (someone's alarm may be ringing) and the home screen.
     */
    fun protectedApps(): Set<String> = buildSet {
        addAll(ALWAYS_USABLE)
        add(context.packageName)
        addAll(appsFor(homeIntent()))
        addAll(appsFor(Intent(Settings.ACTION_SETTINGS)))
        addAll(appsFor(Intent(AlarmClock.ACTION_SHOW_ALARMS)))
        addAll(appsFor(Intent(ACTION_EMERGENCY_ASSISTANCE)))
        val telecom = context.getSystemService(TelecomManager::class.java)
        telecom?.defaultDialerPackage?.let(::add)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            telecom?.systemDialerPackage?.let(::add)
        }
        // Android falls back to the phone app that came with the phone, for emergency calls too.
        // Before Android 10 there is no direct way to ask which one that is.
        packages.queryIntentActivities(Intent(Intent.ACTION_DIAL), 0)
            .map { it.activityInfo }
            .filter { it.applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM != 0 }
            .forEach { add(it.packageName) }
    }

    /** Whether [appId] is a home screen. Settings is a stand-in for one on some phones. */
    fun isHome(appId: String) =
        appId in appsFor(homeIntent()) && appId !in appsFor(Intent(Settings.ACTION_SETTINGS))

    /** Leaves whatever app is open. The overlay permission allows this from the background. */
    fun goHome() = open(homeIntent())

    fun open(appId: String) {
        packages.getLaunchIntentForPackage(appId)?.let(::open)
    }

    private fun open(intent: Intent) {
        try {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: ActivityNotFoundException) {
            // The app or home screen was just removed. The block screen works without it.
        } catch (_: SecurityException) {
            // Some phones let only the system start certain apps.
        }
    }

    private fun appsFor(intent: Intent) =
        packages.queryIntentActivities(intent, 0).map { it.activityInfo.packageName }

    private fun launcherIntent() =
        Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)

    private fun homeIntent() = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)

    private companion object {
        const val ICON_DP = 48

        // Hidden in the SDK. The app that shares medical information and calls for help.
        const val ACTION_EMERGENCY_ASSISTANCE = "android.telephony.action.EMERGENCY_ASSISTANCE"

        /** Parts of the system that show calls, permission questions and the lock screen. */
        val ALWAYS_USABLE =
            setOf(
                "android",
                "com.android.phone",
                "com.android.server.telecom",
                "com.android.systemui",
                "com.android.emergency",
                "com.google.android.apps.safetyhub",
                "com.samsung.android.incallui",
            )
    }
}
