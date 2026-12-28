package com.solodevabu.ni_health

import android.content.Intent
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry

/** Connects the Dart side of this plugin to its Android side. */
class HealthPlugin : FlutterPlugin, ActivityAware, PluginRegistry.NewIntentListener {
    private val asker = PermissionAsker()
    private var binding: ActivityPluginBinding? = null
    private var privacyRequested = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        HealthHostApi.setUp(
            binding.binaryMessenger,
            ConnectSleepHealth(
                AndroidHealthPhone(binding.applicationContext, asker),
                now = System::currentTimeMillis,
                takePrivacyRequest = { privacyRequested.also { privacyRequested = false } },
            ),
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        HealthHostApi.setUp(binding.binaryMessenger, null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attach(binding)
        notePrivacyRequest(binding.activity.intent)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        attach(binding)

    override fun onDetachedFromActivityForConfigChanges() = detach(comesBack = true)

    override fun onDetachedFromActivity() = detach(comesBack = false)

    override fun onNewIntent(intent: Intent): Boolean {
        notePrivacyRequest(intent)
        // Other plugins may want to see it too.
        return false
    }

    private fun attach(binding: ActivityPluginBinding) {
        this.binding = binding
        asker.attach(binding.activity)
        binding.addActivityResultListener(asker)
        binding.addRequestPermissionsResultListener(asker)
        binding.addOnNewIntentListener(this)
    }

    private fun detach(comesBack: Boolean) {
        binding?.removeActivityResultListener(asker)
        binding?.removeRequestPermissionsResultListener(asker)
        binding?.removeOnNewIntentListener(this)
        binding = null
        asker.detach(comesBack)
    }

    private fun notePrivacyRequest(intent: Intent?) {
        if (intent?.getBooleanExtra(PrivacyRequestActivity.EXTRA_PRIVACY_REQUEST, false) != true) {
            return
        }
        // Android passes the old intent again when the app is reopened from the
        // list of recent apps.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0) {
            privacyRequested = true
        }
        intent.removeExtra(PrivacyRequestActivity.EXTRA_PRIVACY_REQUEST)
    }
}
