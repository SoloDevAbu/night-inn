package com.solodevabu.ni_health

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/** Connects the Dart side of this plugin to its Android side. */
class HealthPlugin : FlutterPlugin, ActivityAware {
    private val asker = PermissionAsker()
    private var binding: ActivityPluginBinding? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        HealthHostApi.setUp(
            binding.binaryMessenger,
            ConnectSleepHealth(
                AndroidHealthPhone(binding.applicationContext, asker),
                now = System::currentTimeMillis,
            ),
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        HealthHostApi.setUp(binding.binaryMessenger, null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.binding = binding
        asker.attach(binding.activity)
        binding.addActivityResultListener(asker)
        binding.addRequestPermissionsResultListener(asker)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = detach(comesBack = true)

    override fun onDetachedFromActivity() = detach(comesBack = false)

    private fun detach(comesBack: Boolean) {
        binding?.removeActivityResultListener(asker)
        binding?.removeRequestPermissionsResultListener(asker)
        binding = null
        asker.detach(comesBack)
    }
}
