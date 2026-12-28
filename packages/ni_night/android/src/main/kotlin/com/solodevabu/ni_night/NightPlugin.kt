package com.solodevabu.ni_night

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class NightPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NightHostApi.setUp(binding.binaryMessenger, UnsupportedNightRecorder())
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NightHostApi.setUp(binding.binaryMessenger, null)
    }
}
