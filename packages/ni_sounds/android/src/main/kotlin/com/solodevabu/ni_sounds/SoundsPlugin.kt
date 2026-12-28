package com.solodevabu.ni_sounds

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class SoundsPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SoundsHostApi.setUp(binding.binaryMessenger, Ambient.controller(binding.applicationContext))
    }

    /** The sounds go on, because the user may close the app and fall asleep. */
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SoundsHostApi.setUp(binding.binaryMessenger, null)
    }
}
