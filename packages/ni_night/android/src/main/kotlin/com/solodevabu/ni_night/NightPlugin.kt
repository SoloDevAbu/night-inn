package com.solodevabu.ni_night

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/** Connects the Dart side of this plugin to its Android side. */
class NightPlugin : FlutterPlugin, ActivityAware {
    private var permissions: MicrophonePermissions? = null
    private var recorder: PhoneNightRecorder? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        RecordingEngine.get(binding.applicationContext).modelAsset =
            binding.flutterAssets.getAssetFilePathByName(YamnetClassifier.ASSET)
        val permissions = MicrophonePermissions(binding.applicationContext)
        val recorder = PhoneNightRecorder(binding.applicationContext, permissions)
        this.permissions = permissions
        this.recorder = recorder
        NightHostApi.setUp(binding.binaryMessenger, recorder)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NightHostApi.setUp(binding.binaryMessenger, null)
        recorder?.detach()
        recorder = null
        permissions = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        permissions?.attach(binding)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        permissions?.detach()
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()
}
