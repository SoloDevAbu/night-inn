package com.solodevabu.ni_health

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.health.connect.client.HealthConnectClient

/** What [ConnectSleepHealth] needs from the phone, so that tests can play it. */
internal interface HealthPhone {
    val packageName: String

    /** One of the SDK_ constants of [HealthConnectClient]. */
    fun sdkStatus(): Int

    /** Only while [sdkStatus] is available. */
    fun client(): HealthConnectClient

    /** Returns once the user has answered, or at once if nobody can be asked. */
    suspend fun ask(permissions: Set<String>)

    fun openInstallPage(): Boolean

    fun openSettings(): Boolean
}

internal class AndroidHealthPhone(
    private val context: Context,
    private val asker: PermissionAsker,
) : HealthPhone {
    override val packageName: String = context.packageName

    override fun sdkStatus() = HealthConnectClient.getSdkStatus(context)

    override fun client() = HealthConnectClient.getOrCreate(context)

    override suspend fun ask(permissions: Set<String>) = asker.ask(permissions)

    override fun openInstallPage(): Boolean {
        val page = "details?id=com.google.android.apps.healthdata"
        return open(
            // Goes on to set up Health Connect once it is installed.
            view("market://$page&url=healthconnect%3A%2F%2Fonboarding")
                .setPackage("com.android.vending"),
            view("https://play.google.com/store/apps/$page"),
        )
    }

    override fun openSettings(): Boolean {
        val home = Intent(HealthConnectClient.ACTION_HEALTH_CONNECT_SETTINGS)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return open(home)
        return open(
            // Straight to what Night Inn may do. Not every phone lets apps open it.
            Intent("android.health.connect.action.MANAGE_HEALTH_PERMISSIONS")
                .putExtra(Intent.EXTRA_PACKAGE_NAME, packageName),
            home,
        )
    }

    private fun view(address: String) = Intent(Intent.ACTION_VIEW, Uri.parse(address))

    /** Opens the first of [intents] that the phone can and may open. */
    private fun open(vararg intents: Intent): Boolean = intents.any { intent ->
        try {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }
}
