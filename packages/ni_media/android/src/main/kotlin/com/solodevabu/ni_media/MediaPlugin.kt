package com.solodevabu.ni_media

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class MediaPlugin : FlutterPlugin {
    private var exporter: PhoneRevealExporter? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        val files = ExportFiles(context.cacheDir, System::currentTimeMillis)
        exporter = PhoneRevealExporter(context, files)
        MediaHostApi.setUp(binding.binaryMessenger, exporter)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        MediaHostApi.setUp(binding.binaryMessenger, null)
        exporter?.detach()
        exporter = null
    }
}
