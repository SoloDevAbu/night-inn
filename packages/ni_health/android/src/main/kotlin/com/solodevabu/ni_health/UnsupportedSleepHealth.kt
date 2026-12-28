package com.solodevabu.ni_health

/** Refuses everything, so the app can tell the user instead of failing. */
internal class UnsupportedSleepHealth : HealthHostApi {
    override suspend fun availability() = HealthAvailability.UNSUPPORTED

    override suspend fun openInstallPage() = false

    override suspend fun grantedPermissions() = emptyList<HealthPermission>()

    override suspend fun requestPermissions() = emptyList<HealthPermission>()

    override suspend fun readSleep(fromMs: Long, toMs: Long) =
        ReadMessage(sessions = emptyList(), problem = HealthProblem.UNAVAILABLE)

    override suspend fun writeSleep(session: SessionMessage) = HealthProblem.UNAVAILABLE

    override suspend fun deleteSleep(id: String) = HealthProblem.UNAVAILABLE
}
