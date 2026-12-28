package com.solodevabu.ni_blocking

import android.app.Activity
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/** Connects the Dart side of this plugin to its Android side. */
class BlockingPlugin : FlutterPlugin, ActivityAware {
    private var activity: Activity? = null
    private var blocker: AndroidAppBlocker? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val blocker = AndroidAppBlocker(binding.applicationContext) { activity }
        this.blocker = blocker
        BlockingHostApi.setUp(binding.binaryMessenger, blocker)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        BlockingHostApi.setUp(binding.binaryMessenger, null)
        blocker = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        // The user opened the app, so Android lets the service start again.
        blocker?.resume()
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }
}
