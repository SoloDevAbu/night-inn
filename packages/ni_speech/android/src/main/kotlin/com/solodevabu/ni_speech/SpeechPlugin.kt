package com.solodevabu.ni_speech

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class SpeechPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SpeechHostApi.setUp(binding.binaryMessenger, UnsupportedSpeechToText())
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SpeechHostApi.setUp(binding.binaryMessenger, null)
    }
}
