package com.solodevabu.ni_night

import android.Manifest.permission.RECORD_AUDIO
import android.annotation.SuppressLint
import android.app.ActivityManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.SystemClock
import java.io.File
import java.io.IOException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/**
 * Records one night at a time. There is one engine for the whole process, because recording goes on
 * when the user closes the app's window. Call it on the main thread.
 */
internal class RecordingEngine private constructor(private val context: Context) {
    private class Running(val session: RecordingSession, val microphone: Microphone) {
        lateinit var job: Job

        /** The next night takes over the microphone and the notice. */
        var isReplaced = false
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val store = NightStore(
        folder = File(context.noBackupFilesDir, "ni_night"),
        // The app knows this folder by the same name and empties it to delete everything.
        clipFolder = File(context.filesDir, "recordings"),
        hasPermission = ::hasPermission,
    )

    /** The model file inside the APK. */
    var modelAsset = ""

    /** Keeps starting, stopping and deleting from getting in each other's way. */
    private val lock = Mutex()
    private var running: Running? = null
    private var hasClosedBroken = false
    private var classifier: YamnetClassifier? = null

    private val mutableStates = MutableStateFlow(RecorderState.IDLE)
    val states: StateFlow<RecorderState> = mutableStates.asStateFlow()

    val activeNight: String? get() = running?.session?.nightId

    suspend fun start(plan: PlanMessage): RecordingStart = lock.withLock {
        prepareStore()
        tryToStart(plan).also { if (running == null) unloadClassifier() }
    }

    private suspend fun tryToStart(plan: PlanMessage): RecordingStart {
        if (!context.packageManager.hasSystemFeature(PackageManager.FEATURE_MICROPHONE)) {
            return RecordingStart.UNSUPPORTED
        }
        // Before the permission, so that the user is not asked for one that is of no use.
        val classifier = loadClassifier() ?: return RecordingStart.UNSUPPORTED
        if (!hasPermission()) return RecordingStart.PERMISSION_MISSING
        if (!NightRecordingService.canShowNotice(context)) return RecordingStart.NOTICE_HIDDEN
        val forMs = plan.untilMs - System.currentTimeMillis()
        if (forMs <= 0) return RecordingStart.ALREADY_OVER
        if (context.filesDir.usableSpace < NEEDED_BYTES) return RecordingStart.STORAGE_FULL

        if (!isInFront() ||
            !NightRecordingService.start(context, plan.notice, forMs + SPARE_MS)
        ) {
            if (running == null) NightRecordingService.stop(context)
            return RecordingStart.NOT_IN_FRONT
        }
        // From here on the old night, if any, always gives way.
        val microphone = running?.let { old ->
            old.isReplaced = true
            old.session.stop()
            old.job.join()
            old.microphone
        } ?: AndroidMicrophone(context)
        val session = RecordingSession(
            plan = plan,
            store = store,
            microphone = microphone,
            classifier = classifier,
            clock = PhoneClock,
            freeBytes = { context.filesDir.usableSpace },
            onState = { mutableStates.value = it },
        )
        val problem = withContext(Dispatchers.IO) {
            if (!microphone.open()) return@withContext RecordingStart.MICROPHONE_BUSY
            try {
                session.begin()
                null
            } catch (_: IOException) {
                RecordingStart.STORAGE_FULL
            }
        }
        if (problem != null) {
            running = null
            release(microphone)
            return problem
        }
        val current = Running(session, microphone)
        running = current
        mutableStates.value = RecorderState.RECORDING
        current.job = scope.launch {
            try {
                withContext(Dispatchers.IO) { session.run() }
            } finally {
                if (!current.isReplaced) {
                    running = null
                    release(microphone)
                }
            }
        }
        return RecordingStart.STARTED
    }

    /** Stops without waiting, for the button on the notice. */
    fun requestStop() {
        running?.session?.stop()
    }

    suspend fun stop() = lock.withLock { stopNow() }

    suspend fun report(nightId: String): NightStore.Report? = read { store.report(nightId) }

    suspend fun sounds(nightId: String): List<SoundMessage> = read { store.sounds(nightId) }

    suspend fun clip(soundId: String): File? = read { store.clip(soundId) }

    suspend fun deleteClip(soundId: String) = read { store.deleteClip(soundId) }

    suspend fun deleteNight(nightId: String) = lock.withLock {
        prepareStore()
        if (activeNight == nightId) stopNow()
        withContext(Dispatchers.IO) { store.deleteNight(nightId) }
    }

    suspend fun deleteAll() = lock.withLock {
        stopNow()
        withContext(Dispatchers.IO) { store.deleteAll() }
    }

    fun hasPermission() =
        context.checkSelfPermission(RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    /**
     * Android does not always refuse a start from the background. It may also start a service that
     * then hears nothing.
     */
    private fun isInFront(): Boolean {
        val process = ActivityManager.RunningAppProcessInfo()
        ActivityManager.getMyMemoryState(process)
        // A process with only a foreground service has a lower importance.
        return process.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND
    }

    private suspend fun <T> read(action: () -> T): T {
        lock.withLock { prepareStore() }
        return withContext(Dispatchers.IO) { action() }
    }

    private suspend fun stopNow() {
        val current = running ?: return
        current.session.stop()
        current.job.join()
    }

    private fun release(microphone: Microphone) {
        microphone.close()
        unloadClassifier()
        NightRecordingService.stop(context)
        mutableStates.value = RecorderState.IDLE
    }

    /** It takes several megabytes, and mornings do not need it. */
    private fun unloadClassifier() {
        classifier?.close()
        classifier = null
    }

    /** Nothing records when the process starts, so a report that is open then broke off. */
    private suspend fun prepareStore() {
        if (hasClosedBroken) return
        withContext(Dispatchers.IO) { store.closeBroken() }
        hasClosedBroken = true
    }

    /** Returns null if this phone cannot run the detector. */
    private suspend fun loadClassifier(): YamnetClassifier? {
        classifier?.let { return it }
        return withContext(Dispatchers.IO) {
            try {
                YamnetClassifier.load(context.assets, modelAsset)
            } catch (_: IOException) {
                null
            } catch (_: IllegalArgumentException) {
                null
            } catch (_: UnsatisfiedLinkError) {
                null
            }
        }.also { classifier = it }
    }

    private object PhoneClock : Clock {
        override fun wallMs() = System.currentTimeMillis()

        override fun steadyMs() = SystemClock.elapsedRealtime()
    }

    companion object {
        /** More than a session needs to go on, so that it does not end right away. */
        private const val NEEDED_BYTES = 2 * RecordingSession.KEEP_FREE_BYTES
        private const val SPARE_MS = 60_000L

        // Holds only the application context, which lives as long as the process.
        @SuppressLint("StaticFieldLeak")
        private var instance: RecordingEngine? = null

        fun get(context: Context): RecordingEngine =
            instance ?: RecordingEngine(context.applicationContext).also { instance = it }
    }
}
