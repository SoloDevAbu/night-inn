package com.solodevabu.ni_sounds

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** Connects the Dart side of this plugin to its Android side. */
class SoundsPlugin : FlutterPlugin {
    private var effects: EffectPool? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SoundsHostApi.setUp(binding.binaryMessenger, Ambient.controller(binding.applicationContext))
        effects = EffectPool(binding.applicationContext).also { EffectsHostApi.setUp(binding.binaryMessenger, it) }
    }

    /** The loops go on, because the user may close the app and fall asleep. */
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SoundsHostApi.setUp(binding.binaryMessenger, null)
        EffectsHostApi.setUp(binding.binaryMessenger, null)
        effects?.release()
        effects = null
    }
}
