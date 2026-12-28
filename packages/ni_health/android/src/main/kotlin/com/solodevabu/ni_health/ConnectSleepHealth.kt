package com.solodevabu.ni_health

import android.util.Log
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.records.metadata.Device
import androidx.health.connect.client.records.metadata.Metadata
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import java.time.Duration
import java.time.Instant
import java.time.ZoneOffset
import kotlinx.coroutines.CancellationException
import androidx.health.connect.client.permission.HealthPermission as ConnectPermission

/** Reads and writes sleep in Health Connect. */
internal class ConnectSleepHealth(
    private val phone: HealthPhone,
    private val now: () -> Long,
    private val takePrivacyRequest: () -> Boolean,
) : HealthHostApi {
    override suspend fun availability() = when (phone.sdkStatus()) {
        HealthConnectClient.SDK_AVAILABLE -> HealthAvailability.AVAILABLE
        HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED ->
            HealthAvailability.NEEDS_INSTALL
        else -> HealthAvailability.UNSUPPORTED
    }

    override suspend fun openInstallPage() =
        availability() != HealthAvailability.UNSUPPORTED && phone.openInstallPage()

    override suspend fun openSettings() =
        availability() == HealthAvailability.AVAILABLE && phone.openSettings()

    override suspend fun grantedPermissions(): List<HealthPermission> {
        var granted = emptySet<String>()
        // If Health Connect does not answer, nothing can be read or written either.
        attempt { granted = it.permissionController.getGrantedPermissions() }
        return HealthPermission.entries.filter { it.connectName in granted }
    }

    override suspend fun requestPermissions(
        permissions: List<HealthPermission>,
    ): List<HealthPermission> {
        if (availability() != HealthAvailability.AVAILABLE) return emptyList()
        val missing = permissions - grantedPermissions().toSet()
        if (missing.isNotEmpty()) phone.ask(missing.map { it.connectName }.toSet())
        return grantedPermissions()
    }

    override suspend fun readSleep(fromMs: Long, toMs: Long): ReadMessage {
        val sessions = mutableListOf<SessionMessage>()
        val problem = attempt { client ->
            // Health Connect only looks at when a session starts.
            val range = TimeRangeFilter.between(
                Instant.ofEpochMilli(fromMs) - LONGEST_SESSION,
                Instant.ofEpochMilli(toMs),
            )
            var page: String? = null
            do {
                val response = client.readRecords(
                    ReadRecordsRequest(SleepSessionRecord::class, range, pageToken = page),
                )
                response.records.mapTo(sessions) { it.toMessage() }
                page = response.pageToken
            } while (page != null)
        }
        if (problem != null) return ReadMessage(emptyList(), problem)
        return ReadMessage(
            sessions
                // The first condition drops sessions shorter than a millisecond.
                .filter { it.startMs < it.endMs && it.startMs < toMs && it.endMs > fromMs }
                .sortedBy { it.startMs },
        )
    }

    override suspend fun writeSleep(session: SessionMessage) = attempt { client ->
        // The same id makes Health Connect replace the older version.
        client.insertRecords(listOf(session.toRecord(version = now())))
    }

    override suspend fun deleteAllSleep() = attempt { client ->
        // Health Connect only lets an app delete its own data.
        client.deleteRecords(SleepSessionRecord::class, TimeRangeFilter.after(Instant.EPOCH))
    }

    override fun takePrivacyRequest() = takePrivacyRequest.invoke()

    /** Runs [action] and returns what went wrong, or null. */
    private suspend fun attempt(action: suspend (HealthConnectClient) -> Unit): HealthProblem? {
        if (availability() != HealthAvailability.AVAILABLE) return HealthProblem.UNAVAILABLE
        return try {
            action(phone.client())
            null
        } catch (error: CancellationException) {
            throw error
        } catch (_: SecurityException) {
            HealthProblem.PERMISSION_MISSING
        } catch (error: Exception) {
            // Only the type, because the message can hold the user's data.
            Log.w("ni_health", "Health Connect failed: ${error.javaClass.name}")
            HealthProblem.FAILED
        }
    }

    private fun SleepSessionRecord.toMessage(): SessionMessage {
        val isOwn = metadata.dataOrigin.packageName == phone.packageName
        return SessionMessage(
            id = metadata.clientRecordId?.takeIf { isOwn } ?: metadata.id,
            startMs = startTime.toEpochMilli(),
            endMs = endTime.toEpochMilli(),
            fromNightInn = isOwn,
            awake = stages
                .filter { it.stage in AWAKE_STAGES }
                .map { AwakeMessage(it.startTime.toEpochMilli(), it.endTime.toEpochMilli()) }
                .sortedBy { it.startMs },
            startOffsetMinutes = startZoneOffset?.toMinutes(),
            endOffsetMinutes = endZoneOffset?.toMinutes(),
        )
    }

    private companion object {
        /** Health Connect refuses longer ones. */
        val LONGEST_SESSION: Duration = Duration.ofDays(1)

        val AWAKE_STAGES = setOf(
            SleepSessionRecord.STAGE_TYPE_AWAKE,
            SleepSessionRecord.STAGE_TYPE_OUT_OF_BED,
            SleepSessionRecord.STAGE_TYPE_AWAKE_IN_BED,
        )
    }
}

internal val HealthPermission.connectName: String
    get() = when (this) {
        HealthPermission.READ_SLEEP ->
            ConnectPermission.getReadPermission(SleepSessionRecord::class)
        HealthPermission.WRITE_SLEEP ->
            ConnectPermission.getWritePermission(SleepSessionRecord::class)
    }

internal fun SessionMessage.toRecord(version: Long) = SleepSessionRecord(
    startTime = Instant.ofEpochMilli(startMs),
    startZoneOffset = startOffsetMinutes?.toOffset(),
    endTime = Instant.ofEpochMilli(endMs),
    endZoneOffset = endOffsetMinutes?.toOffset(),
    metadata = Metadata.autoRecorded(
        device = Device(type = Device.TYPE_PHONE),
        clientRecordId = id,
        clientRecordVersion = version,
    ),
    stages = stages(),
)

/** The breaks with sleep in between. None if the user slept through. */
private fun SessionMessage.stages(): List<SleepSessionRecord.Stage> {
    if (awake.isEmpty()) return emptyList()
    val stages = mutableListOf<SleepSessionRecord.Stage>()
    fun add(fromMs: Long, toMs: Long, type: Int) {
        if (fromMs >= toMs) return
        stages += SleepSessionRecord.Stage(
            Instant.ofEpochMilli(fromMs),
            Instant.ofEpochMilli(toMs),
            type,
        )
    }
    var asleepFrom = startMs
    for (pause in awake) {
        add(asleepFrom, pause.startMs, SleepSessionRecord.STAGE_TYPE_SLEEPING)
        add(pause.startMs, pause.endMs, SleepSessionRecord.STAGE_TYPE_AWAKE)
        asleepFrom = pause.endMs
    }
    add(asleepFrom, endMs, SleepSessionRecord.STAGE_TYPE_SLEEPING)
    return stages
}

private fun Long.toOffset(): ZoneOffset = ZoneOffset.ofTotalSeconds(Math.toIntExact(this * 60))

private fun ZoneOffset.toMinutes(): Long = totalSeconds / 60L
