package com.solodevabu.ni_health

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class HealthPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        HealthHostApi.setUp(binding.binaryMessenger, UnsupportedSleepHealth())
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        HealthHostApi.setUp(binding.binaryMessenger, null)
    }
}
