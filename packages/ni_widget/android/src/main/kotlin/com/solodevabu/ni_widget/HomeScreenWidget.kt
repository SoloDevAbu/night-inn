package com.solodevabu.ni_widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager

/** Answers the Dart side. */
internal class HomeScreenWidget(private val context: Context) : WidgetHostApi {
    private val isSupported
        get() = context.packageManager.hasSystemFeature(PackageManager.FEATURE_APP_WIDGETS)

    override suspend fun update(
        entries: List<EntryMessage>,
        pictures: Map<String, InnWidgetPicture>,
    ): WidgetUpdate {
        if (!isSupported) return WidgetUpdate.UNSUPPORTED
        val isPlaced = WidgetCenter.of(context).replace(WidgetPlan(entries, pictures))
        return if (isPlaced) WidgetUpdate.UPDATED else WidgetUpdate.NOT_PLACED
    }

    override suspend fun canRequestPin(): Boolean =
        isSupported && AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported

    override suspend fun requestPin(): Boolean {
        if (!canRequestPin()) return false
        return try {
            AppWidgetManager.getInstance(context)
                .requestPinAppWidget(
                    ComponentName(context, InnWidgetReceiver::class.java),
                    null,
                    null,
                )
        } catch (_: IllegalStateException) {
            // The user left the app in the meantime.
            false
        }
    }
}
