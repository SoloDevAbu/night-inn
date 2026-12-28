package com.solodevabu.ni_health

import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.PermissionController
import androidx.health.connect.client.aggregate.AggregationResult
import androidx.health.connect.client.aggregate.AggregationResultGroupedByDuration
import androidx.health.connect.client.aggregate.AggregationResultGroupedByPeriod
import androidx.health.connect.client.records.Record
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.records.SleepSessionRecord.Stage
import androidx.health.connect.client.records.metadata.DataOrigin
import androidx.health.connect.client.records.metadata.Device
import androidx.health.connect.client.records.metadata.Metadata
import androidx.health.connect.client.request.AggregateGroupByDurationRequest
import androidx.health.connect.client.request.AggregateGroupByPeriodRequest
import androidx.health.connect.client.request.AggregateRequest
import androidx.health.connect.client.request.ChangesTokenRequest
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.response.ChangesResponse
import androidx.health.connect.client.response.InsertRecordsResponse
import androidx.health.connect.client.response.ReadRecordResponse
import androidx.health.connect.client.response.ReadRecordsResponse
import androidx.health.connect.client.time.TimeRangeFilter
import java.io.IOException
import java.time.Instant
import java.time.ZoneOffset
import kotlin.reflect.KClass
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.runBlocking

private const val NIGHT_INN = "com.solodevabu.nightinn"
private const val HOUR = 3_600_000L

class ConnectSleepHealthTest {
    private val phone = FakePhone()
    private var time = 1_000L
    private val health = ConnectSleepHealth(phone, now = { time })

    private fun session(
        startMs: Long = 100 * HOUR,
        endMs: Long = 108 * HOUR,
        awake: List<AwakeMessage> = emptyList(),
    ) = SessionMessage(
        id = "night-1",
        startMs = startMs,
        endMs = endMs,
        fromNightInn = true,
        awake = awake,
        startOffsetMinutes = 330,
        endOffsetMinutes = -180,
    )

    @Test
    fun `tells apart what is missing`() = runBlocking {
        assertEquals(HealthAvailability.AVAILABLE, health.availability())
        phone.status = HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED
        assertEquals(HealthAvailability.NEEDS_INSTALL, health.availability())
        phone.status = HealthConnectClient.SDK_UNAVAILABLE
        assertEquals(HealthAvailability.UNSUPPORTED, health.availability())
    }

    @Test
    fun `never touches Health Connect while it is missing`() = runBlocking {
        phone.status = HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED

        assertEquals(HealthProblem.UNAVAILABLE, health.readSleep(0, 1).problem)
        assertEquals(HealthProblem.UNAVAILABLE, health.writeSleep(session()))
        assertEquals(HealthProblem.UNAVAILABLE, health.deleteAllSleep())
        assertEquals(
            HealthProblem.UNAVAILABLE,
            health.requestPermissions(HealthPermission.entries).problem,
        )
        assertEquals(emptyList(), phone.asked)
        assertFalse(health.openSettings())
        assertTrue(health.openInstallPage())
        assertEquals(0, phone.clients)

        phone.status = HealthConnectClient.SDK_UNAVAILABLE
        assertFalse(health.openInstallPage())
    }

    @Test
    fun `asks only for what is needed and missing`() = runBlocking {
        val read = "android.permission.health.READ_SLEEP"
        val write = "android.permission.health.WRITE_SLEEP"
        phone.connect.granted = setOf(read, "android.permission.health.READ_STEPS")
        phone.onAsk = { phone.connect.granted += it }

        assertEquals(listOf(HealthPermission.READ_SLEEP), health.grantedPermissions().granted)
        health.requestPermissions(listOf(HealthPermission.READ_SLEEP))
        assertEquals(emptyList(), phone.asked)
        assertEquals(
            HealthPermission.entries.toList(),
            health.requestPermissions(HealthPermission.entries).granted,
        )
        assertEquals(listOf(setOf(write)), phone.asked)
    }

    @Test
    fun `a refusal grants nothing`() = runBlocking {
        assertEquals(
            PermissionsMessage(emptyList(), problem = null),
            health.requestPermissions(HealthPermission.entries),
        )
        assertEquals(1, phone.asked.size)
    }

    @Test
    fun `writes a night under its id, with a newer version each time`() = runBlocking {
        assertEquals(null, health.writeSleep(session()))
        time = 2_000
        assertEquals(null, health.writeSleep(session()))

        val (first, second) = phone.connect.inserted
        assertEquals(Instant.ofEpochMilli(100 * HOUR), first.startTime)
        assertEquals(Instant.ofEpochMilli(108 * HOUR), first.endTime)
        assertEquals(ZoneOffset.ofHoursMinutes(5, 30), first.startZoneOffset)
        assertEquals(ZoneOffset.ofHours(-3), first.endZoneOffset)
        assertEquals(emptyList(), first.stages)
        assertEquals(null, first.title)
        assertEquals(null, first.notes)
        assertEquals("night-1", first.metadata.clientRecordId)
        assertEquals("night-1", second.metadata.clientRecordId)
        assertTrue(second.metadata.clientRecordVersion > first.metadata.clientRecordVersion)
    }

    @Test
    fun `writes breaks as time awake`() = runBlocking {
        val pauses = listOf(
            AwakeMessage(102 * HOUR, 103 * HOUR),
            // Ends the night, so no sleep may follow it.
            AwakeMessage(107 * HOUR, 108 * HOUR),
        )
        assertEquals(null, health.writeSleep(session(awake = pauses)))

        assertEquals(
            listOf(
                stage(100, 102, SleepSessionRecord.STAGE_TYPE_SLEEPING),
                stage(102, 103, SleepSessionRecord.STAGE_TYPE_AWAKE),
                stage(103, 107, SleepSessionRecord.STAGE_TYPE_SLEEPING),
                stage(107, 108, SleepSessionRecord.STAGE_TYPE_AWAKE),
            ),
            phone.connect.inserted.single().stages,
        )
    }

    @Test
    fun `reads every page, oldest first, and only what overlaps`() = runBlocking {
        phone.connect.pages = listOf(
            listOf(record("late", 120, 128), record("ended", 90, 100)),
            listOf(record("early", 95, 101), record("after", 130, 131)),
        )
        val result = health.readSleep(100 * HOUR, 130 * HOUR)

        assertEquals(null, result.problem)
        assertEquals(listOf("early", "late"), result.sessions.map { it.id })
        assertEquals(listOf(null, "1"), phone.connect.readTokens)
    }

    @Test
    fun `knows its own nights and adds up every kind of waking`() = runBlocking {
        val stages = listOf(
            stage(100, 101, SleepSessionRecord.STAGE_TYPE_AWAKE),
            stage(101, 102, SleepSessionRecord.STAGE_TYPE_DEEP),
            stage(102, 103, SleepSessionRecord.STAGE_TYPE_OUT_OF_BED),
            stage(103, 104, SleepSessionRecord.STAGE_TYPE_AWAKE_IN_BED),
        )
        phone.connect.pages = listOf(
            listOf(
                record("a", 100, 108, clientId = "night-1", origin = NIGHT_INN),
                record("b", 100, 108, clientId = "theirs", stages = stages),
            ),
        )
        val (own, other) = health.readSleep(100 * HOUR, 130 * HOUR).sessions

        assertTrue(own.fromNightInn)
        assertEquals("night-1", own.id)
        assertEquals(null, own.startOffsetMinutes)
        assertFalse(other.fromNightInn)
        assertEquals("b", other.id)
        assertEquals(
            listOf(100L to 101L, 102L to 103L, 103L to 104L),
            other.awake.map { it.startMs / HOUR to it.endMs / HOUR },
        )
    }

    @Test
    fun `deletes all of its own sleep`() = runBlocking {
        assertEquals(null, health.deleteAllSleep())
        assertEquals(listOf(TimeRangeFilter.after(Instant.EPOCH)), phone.connect.deleted)
    }

    @Test
    fun `turns errors into reasons`() = runBlocking {
        phone.connect.error = SecurityException()
        assertEquals(HealthProblem.PERMISSION_MISSING, health.writeSleep(session()))
        assertEquals(HealthProblem.PERMISSION_MISSING, health.readSleep(0, 1).problem)
        assertEquals(HealthProblem.PERMISSION_MISSING, health.grantedPermissions().problem)
        phone.connect.error = IOException()
        assertEquals(HealthProblem.FAILED, health.grantedPermissions().problem)
        // Nobody is asked for what may be granted already.
        assertEquals(
            HealthProblem.FAILED,
            health.requestPermissions(HealthPermission.entries).problem,
        )
        assertEquals(emptyList(), phone.asked)
        assertEquals(HealthProblem.FAILED, health.writeSleep(session()))
        assertEquals(HealthProblem.FAILED, health.deleteAllSleep())
        // Refused by the record itself.
        phone.connect.error = null
        assertEquals(HealthProblem.FAILED, health.writeSleep(session(endMs = 100 * HOUR)))
    }

    @Test
    fun `does not hide that it was cancelled`() {
        phone.connect.error = CancellationException()
        assertFailsWith<CancellationException> { runBlocking { health.deleteAllSleep() } }
    }
}

private fun stage(from: Long, to: Long, type: Int) =
    Stage(Instant.ofEpochMilli(from * HOUR), Instant.ofEpochMilli(to * HOUR), type)

private fun record(
    id: String,
    from: Long,
    to: Long,
    clientId: String? = null,
    origin: String = "com.example.watch",
    stages: List<Stage> = emptyList(),
) = SleepSessionRecord(
    startTime = Instant.ofEpochMilli(from * HOUR),
    startZoneOffset = null,
    endTime = Instant.ofEpochMilli(to * HOUR),
    endZoneOffset = null,
    metadata = savedMetadata(id, origin, clientId),
    stages = stages,
)

/** Only Health Connect itself can set these, so there is no public way to. */
private fun savedMetadata(id: String, origin: String, clientId: String?): Metadata =
    Metadata::class.java.constructors
        .single { it.parameterCount == 7 }
        .newInstance(
            Metadata.RECORDING_METHOD_AUTOMATICALLY_RECORDED,
            id,
            DataOrigin(origin),
            Instant.EPOCH,
            clientId,
            0L,
            Device(type = Device.TYPE_WATCH),
        ) as Metadata

private class FakePhone : HealthPhone {
    val connect = FakeConnect()
    var status = HealthConnectClient.SDK_AVAILABLE
    var clients = 0
    var onAsk: (Set<String>) -> Unit = {}
    val asked = mutableListOf<Set<String>>()

    override val packageName = NIGHT_INN

    override fun sdkStatus() = status

    override fun client(): HealthConnectClient {
        clients++
        return connect
    }

    override suspend fun ask(permissions: Set<String>) {
        asked += permissions
        onAsk(permissions)
    }

    override fun openInstallPage() = true

    override fun openSettings() = true
}

private class FakeConnect : HealthConnectClient, PermissionController {
    var error: Exception? = null
    var granted = emptySet<String>()
    var pages = listOf(emptyList<SleepSessionRecord>())
    val readTokens = mutableListOf<String?>()
    val inserted = mutableListOf<SleepSessionRecord>()
    val deleted = mutableListOf<TimeRangeFilter>()

    private fun failIfAsked() {
        error?.let { throw it }
    }

    override val permissionController get() = this

    override suspend fun getGrantedPermissions(): Set<String> {
        failIfAsked()
        return granted
    }

    override suspend fun insertRecords(records: List<Record>): InsertRecordsResponse {
        failIfAsked()
        records.mapTo(inserted) { it as SleepSessionRecord }
        return InsertRecordsResponse(records.map { "id" })
    }

    @Suppress("UNCHECKED_CAST")
    override suspend fun <T : Record> readRecords(
        request: ReadRecordsRequest<T>,
    ): ReadRecordsResponse<T> {
        failIfAsked()
        readTokens += request.pageToken
        val page = request.pageToken?.toInt() ?: 0
        return ReadRecordsResponse(
            pages[page] as List<T>,
            (page + 1).takeIf { it < pages.size }?.toString(),
        )
    }

    override suspend fun deleteRecords(
        recordType: KClass<out Record>,
        timeRangeFilter: TimeRangeFilter,
    ) {
        failIfAsked()
        assertEquals<KClass<out Record>>(SleepSessionRecord::class, recordType)
        deleted += timeRangeFilter
    }

    override suspend fun revokeAllPermissions() = unused()

    override suspend fun updateRecords(records: List<Record>) = unused()

    override suspend fun deleteRecords(
        recordType: KClass<out Record>,
        recordIdsList: List<String>,
        clientRecordIdsList: List<String>,
    ) = unused()

    override suspend fun <T : Record> readRecord(
        recordType: KClass<T>,
        recordId: String,
    ): ReadRecordResponse<T> = unused()

    override suspend fun aggregate(request: AggregateRequest): AggregationResult = unused()

    override suspend fun aggregateGroupByDuration(
        request: AggregateGroupByDurationRequest,
    ): List<AggregationResultGroupedByDuration> = unused()

    override suspend fun aggregateGroupByPeriod(
        request: AggregateGroupByPeriodRequest,
    ): List<AggregationResultGroupedByPeriod> = unused()

    override suspend fun getChangesToken(request: ChangesTokenRequest): String = unused()

    override suspend fun getChanges(changesToken: String): ChangesResponse = unused()

    private fun unused(): Nothing = error("Night Inn does not use this")
}
