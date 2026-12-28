package com.solodevabu.ni_health

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/** Shows nothing itself, but opens Night Inn, which then explains its use of the data. */
class PrivacyRequestActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        packageManager.getLaunchIntentForPackage(packageName)?.let { app ->
            startActivity(
                app.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                    .putExtra(EXTRA_PRIVACY_REQUEST, true),
            )
        }
        finish()
    }

    internal companion object {
        const val EXTRA_PRIVACY_REQUEST = "com.solodevabu.ni_health.PRIVACY_REQUEST"
    }
}
