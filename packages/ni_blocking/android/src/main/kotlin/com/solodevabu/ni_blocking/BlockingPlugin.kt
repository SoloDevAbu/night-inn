package com.solodevabu.ni_blocking

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class BlockingPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        BlockingHostApi.setUp(binding.binaryMessenger, UnsupportedAppBlocker())
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        BlockingHostApi.setUp(binding.binaryMessenger, null)
    }
}
