package com.solodevabu.ni_night

import android.Manifest.permission.POST_NOTIFICATIONS
import android.Manifest.permission.RECORD_AUDIO
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.SystemClock
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CompletableDeferred

/** Asks for the microphone and remembers whether Android still shows the question. */
internal class MicrophonePermissions(private val context: Context) :
    PluginRegistry.RequestPermissionsResultListener {
    private val saved = context.getSharedPreferences("ni_night", Context.MODE_PRIVATE)
    private var binding: ActivityPluginBinding? = null
    private var question: CompletableDeferred<Unit>? = null

    fun attach(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    fun detach() {
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
        // The answer cannot arrive any more.
        question?.complete(Unit)
    }

    fun current(): MicrophonePermission = when {
        isGranted() -> MicrophonePermission.GRANTED
        saved.getBoolean(IS_FINAL, false) -> MicrophonePermission.DENIED_FOREVER
        else -> MicrophonePermission.DENIED
    }

    suspend fun request(): MicrophonePermission {
        val activity = binding?.activity
        if (isGranted() || activity == null) return current()
        question?.let {
            it.await()
            return current()
        }
        val wasRefusedBefore = activity.shouldShowRequestPermissionRationale(RECORD_AUDIO)
        val askedMs = SystemClock.elapsedRealtime()
        val asked = CompletableDeferred<Unit>()
        question = asked
        activity.requestPermissions(wanted(), REQUEST_CODE)
        asked.await()
        question = null
        if (!isGranted()) {
            val canAskAgain = activity.shouldShowRequestPermissionRationale(RECORD_AUDIO)
            // Closing the question without an answer looks the same as a final no, except that a
            // final no is given at once, without showing anything.
            val wasShown = SystemClock.elapsedRealtime() - askedMs >= SHOWN_MS
            val isFinal = !canAskAgain && (wasRefusedBefore || !wasShown)
            saved.edit().putBoolean(IS_FINAL, isFinal).apply()
        } else {
            // Android asks again after a permission was given and taken away.
            saved.edit().remove(IS_FINAL).apply()
        }
        return current()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE) return false
        question?.complete(Unit)
        return true
    }

    private fun isGranted() =
        context.checkSelfPermission(RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    private fun wanted(): Array<String> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            arrayOf(RECORD_AUDIO, POST_NOTIFICATIONS)
        } else {
            arrayOf(RECORD_AUDIO)
        }

    private companion object {
        const val IS_FINAL = "microphone_final"
        const val REQUEST_CODE = 0x4E49
        const val SHOWN_MS = 400L
    }
}
