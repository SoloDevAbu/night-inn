package com.solodevabu.ni_health

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Build
import androidx.health.connect.client.PermissionController
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CompletableDeferred

/** Shows the permission screen of Health Connect. Runs on the main thread only. */
internal class PermissionAsker :
    PluginRegistry.ActivityResultListener,
    PluginRegistry.RequestPermissionsResultListener {
    private var activity: Activity? = null
    private var answer: CompletableDeferred<Unit>? = null

    fun attach(activity: Activity) {
        this.activity = activity
    }

    /** Pass true if the activity is about to come back, as after turning the phone. */
    fun detach(comesBack: Boolean) {
        activity = null
        if (!comesBack) finish()
    }

    /** Returns when the screen has closed. What was granted has to be looked up. */
    suspend fun ask(permissions: Set<String>) {
        // Android shows one such screen at a time.
        answer?.let { return it.await() }
        val activity = activity ?: return
        val pending = CompletableDeferred<Unit>()
        answer = pending
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            activity.requestPermissions(permissions.toTypedArray(), REQUEST_CODE)
        } else {
            val screen = PermissionController.createRequestPermissionResultContract()
                .createIntent(activity, permissions)
            try {
                activity.startActivityForResult(screen, REQUEST_CODE)
            } catch (_: ActivityNotFoundException) {
                // Health Connect was removed a moment ago.
                finish()
            }
        }
        pending.await()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) =
        finishIfMine(requestCode)

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) = finishIfMine(requestCode)

    private fun finishIfMine(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        finish()
        return true
    }

    private fun finish() {
        val done = answer
        answer = null
        done?.complete(Unit)
    }

    private companion object {
        /** Differs from the codes of the other plugins. */
        const val REQUEST_CODE = 0x4E48
    }
}
