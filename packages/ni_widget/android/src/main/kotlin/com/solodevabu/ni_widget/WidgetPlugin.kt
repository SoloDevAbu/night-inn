package com.solodevabu.ni_widget

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class WidgetPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        WidgetHostApi.setUp(binding.binaryMessenger, HomeScreenWidget(binding.applicationContext))
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        WidgetHostApi.setUp(binding.binaryMessenger, null)
    }
}
