package com.solodevabu.ni_speech

import android.os.Process
import io.flutter.embedding.engine.plugins.FlutterPlugin
import java.util.concurrent.Executors
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.launch

/** Connects the Dart side of this plugin to its Android side. */
class SpeechPlugin : FlutterPlugin {
    private var speech: PhoneSpeechToText? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val model = binding.flutterAssets.getAssetFilePathByName(WhisperEngine.ASSET)
        val engines = WhisperEngine.Loader(binding.applicationContext, model)
        speech = PhoneSpeechToText(engines, worker, main)
        SpeechHostApi.setUp(binding.binaryMessenger, speech)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SpeechHostApi.setUp(binding.binaryMessenger, null)
        // Nobody waits for the words anymore.
        val speech = speech ?: return
        this.speech = null
        main.launch { speech.cancelAll() }
    }

    private companion object {
        val main = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

        /** Lives as long as the app, so that the model is never loaded twice at the same time. */
        val worker = Executors.newSingleThreadExecutor { work ->
            Thread({
                // The screen goes first. The threads of the model inherit this.
                Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT + 5)
                work.run()
            }, "ni_speech")
        }.asCoroutineDispatcher()
    }
}
