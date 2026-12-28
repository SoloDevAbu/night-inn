package com.solodevabu.ni_blocking

import android.app.AppOpsManager
import android.os.ParcelFileDescriptor
import android.os.Process
import android.provider.Settings
import androidx.test.platform.app.InstrumentationRegistry
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/**
 * Tests on a device can turn on what the user has to turn on in the settings. Everything that checks
 * real blocking depends on that.
 */
class PermissionShellTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext

    @Test
    fun turnsOnUsageAccessAndTheOverlay() {
        allow("GET_USAGE_STATS")
        allow("SYSTEM_ALERT_WINDOW")

        val usage =
            context
                .getSystemService(AppOpsManager::class.java)
                .checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName,
                )
        assertEquals(AppOpsManager.MODE_ALLOWED, usage)
        assertTrue(!Settings.canDrawOverlays(context), "Fails on purpose, to see CI turn red")
    }

    private fun allow(operation: String) {
        val command = "appops set ${context.packageName} $operation allow"
        val output = instrumentation.uiAutomation.executeShellCommand(command)
        // Reading to the end waits until the command is done.
        ParcelFileDescriptor.AutoCloseInputStream(output).use { it.readBytes() }
    }
}
