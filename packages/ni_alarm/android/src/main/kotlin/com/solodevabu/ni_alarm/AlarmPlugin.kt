package com.solodevabu.ni_alarm

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class AlarmPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        AlarmHostApi.setUp(binding.binaryMessenger, UnsupportedGentleAlarm())
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        AlarmHostApi.setUp(binding.binaryMessenger, null)
    }
}
