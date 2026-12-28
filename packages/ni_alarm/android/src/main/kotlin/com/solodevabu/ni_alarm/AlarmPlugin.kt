package com.solodevabu.ni_alarm

import android.app.Activity
import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.onStart

/** Connects the Dart side of this plugin to its Android side. */
class AlarmPlugin : FlutterPlugin, ActivityAware {
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val host = GentleAlarmHost(binding.applicationContext) { activity }
        AlarmHostApi.setUp(binding.binaryMessenger, host)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        AlarmHostApi.setUp(binding.binaryMessenger, null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }
}

internal class GentleAlarmHost(context: Context, private val activity: () -> Activity?) :
    AlarmHostApi {
    private val center = AlarmCenter.of(context)
    private val permissions = AlarmPermissions(context)

    override suspend fun missingPermissions() = permissions.missing()

    override suspend fun requestPermission(permission: AlarmPermission) =
        activity()?.let { permissions.request(permission, it) } ?: false

    override suspend fun silences() = permissions.silences()

    override suspend fun schedule(plan: PlanMessage) = center.schedule(plan)

    override suspend fun cancel() = center.cancel()

    override suspend fun snooze() = center.snooze()

    override suspend fun stop() = center.stop()

    override fun statuses(): Flow<StatusMessage> =
        center.state.onStart { center.refresh() }.map { it.toMessage() }.distinctUntilChanged()
}
