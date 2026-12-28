package com.solodevabu.ni_blocking

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import android.util.Log
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** Watches which app is open while a plan is running, and puts the block screen over blocked ones. */
class BlockingService : Service() {
    private val scope: CoroutineScope = MainScope()
    private val watcher = ForegroundWatcher()
    private val screenOn = MutableStateFlow(true)
    private var lastStartId = 0
    private var couldWatch = true

    /** Until when the usage log has been read, on the wall clock. Null to look far back. */
    private var readUntilMs: Long? = null
    private var beatAtMs = 0L

    private lateinit var engine: BlockingEngine
    private lateinit var apps: PhoneApps
    private lateinit var permissions: Permissions
    private lateinit var usage: UsageLog
    private lateinit var window: BlockScreenWindow

    private val screenReceiver =
        object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                screenOn.value = intent.action == Intent.ACTION_SCREEN_ON
                if (screenOn.value) return
                // The user puts the phone away. If the app is still open later, it is covered again.
                hideWindow()
                engine.heartbeat()
            }
        }

    override fun onCreate() {
        super.onCreate()
        engine = BlockingEngine.of(this)
        apps = PhoneApps(this)
        permissions = Permissions(this)
        usage = UsageLog(this)
        window = BlockScreenWindow(this, onClose = ::close, onUnlock = ::unlock)
        screenOn.value = getSystemService(PowerManager::class.java).isInteractive
        registerReceiver(
            screenReceiver,
            IntentFilter(Intent.ACTION_SCREEN_ON).apply { addAction(Intent.ACTION_SCREEN_OFF) },
        )
        running = true
        scope.launch { engine.plan.collectLatest { if (it == null) finish() else watch(it) } }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        lastStartId = startId
        // Android ends the app if this is not called, even when there is nothing left to do.
        showNotice(engine.plan.value)
        if (engine.current() == null) finish()
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        running = false
        scope.cancel()
        unregisterReceiver(screenReceiver)
        window.hide()
        super.onDestroy()
    }

    private fun finish() {
        hideWindow()
        BlockingReceiver.disarm(this)
        stopForeground(STOP_FOREGROUND_REMOVE)
        // Keeps running if a new plan has just started it again.
        if (lastStartId != 0) stopSelf(lastStartId)
    }

    private suspend fun watch(plan: PlanMessage) {
        hideWindow()
        readUntilMs = null
        showNotice(plan)
        BlockingReceiver.arm(this, plan)
        withContext(Dispatchers.IO) {
            engine.recover { running, sinceMs ->
                usage.anyOpened(running.appIds.toSet(), sinceMs, System.currentTimeMillis())
            }
        }
        screenOn.collectLatest { on ->
            while (on) {
                look(plan)
                delay(LOOK_EVERY_MS)
            }
        }
    }

    private suspend fun look(plan: PlanMessage) {
        if (engine.current() == null) return
        if (!permissions.canBlock()) {
            hideWindow()
            if (couldWatch) engine.interrupted()
            couldWatch = false
            readUntilMs = null
            return
        }
        couldWatch = true
        // Only calls, alarms and the like can be open over the lock screen.
        if (getSystemService(KeyguardManager::class.java).isKeyguardLocked) return

        val now = System.currentTimeMillis()
        // Entries reach the log a little late, so each look overlaps the one before.
        val from = readUntilMs?.let { minOf(it, now) - OVERLAP_MS } ?: (now - LOOK_BACK_MS)
        val top = withContext(Dispatchers.IO) { usage.latest(from, now + OVERLAP_MS) }
        readUntilMs = now
        // The user may have unlocked meanwhile, and must not see the block screen after that.
        if (engine.plan.value !== plan) return

        val chosen = plan.appIds.toSet()
        val protected by lazy { apps.protectedApps() }
        val elapsed = SystemClock.elapsedRealtime()
        val action =
            watcher.watch(
                top,
                elapsed,
                inCall(),
                // Checked each time, because the user may have changed the phone or home app.
                isBlocked = { it in chosen && it !in protected },
                isHome = apps::isHome,
            )
        when (action) {
            WatchAction.NOTHING -> Unit
            WatchAction.BLOCK -> {
                val opened = watcher.blockedApp
                if (showWindow(plan) && opened != null) engine.attempt(opened)
            }
            WatchAction.BLOCK_AGAIN -> showWindow(plan)
            WatchAction.LEAVE_APP -> apps.goHome()
            WatchAction.HIDE -> window.hide()
        }
        if (elapsed - beatAtMs >= BEAT_EVERY_MS) {
            beatAtMs = elapsed
            withContext(Dispatchers.IO) { engine.heartbeat() }
        }
    }

    /** Covers the app first and leaves it then, which also stops its sound. */
    private fun showWindow(plan: PlanMessage): Boolean {
        val shown = window.show(plan.screen)
        if (!shown) watcher.hidden(SystemClock.elapsedRealtime())
        apps.goHome()
        return shown
    }

    private fun hideWindow() {
        window.hide()
        watcher.hidden(SystemClock.elapsedRealtime())
    }

    private fun close() {
        apps.goHome()
        hideWindow()
    }

    private fun unlock() {
        val wanted = watcher.blockedApp
        engine.unlock()
        hideWindow()
        if (wanted != null) apps.open(wanted)
    }

    private fun inCall() =
        when (getSystemService(AudioManager::class.java).mode) {
            AudioManager.MODE_RINGTONE,
            AudioManager.MODE_IN_CALL,
            AudioManager.MODE_IN_COMMUNICATION,
            AudioManager.MODE_CALL_SCREENING -> true
            else -> false
        }

    private fun showNotice(plan: PlanMessage?) {
        val notices = getSystemService(NotificationManager::class.java)
        val name = plan?.notice?.title ?: applicationInfo.loadLabel(packageManager)
        // Quiet: it must not wake anyone.
        notices.createNotificationChannel(
            NotificationChannel(CHANNEL, name, NotificationManager.IMPORTANCE_LOW).apply {
                setShowBadge(false)
            }
        )
        val notice =
            Notification.Builder(this, CHANNEL)
                .setSmallIcon(R.drawable.ni_blocking_notice)
                .setContentTitle(name)
                .setOngoing(true)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setCategory(Notification.CATEGORY_SERVICE)
        packageManager.getLaunchIntentForPackage(packageName)?.let {
            notice.setContentIntent(
                PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
            )
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            notice.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        if (plan != null) {
            notice
                .setContentText(plan.notice.message)
                .addAction(
                    Notification.Action.Builder(
                            null,
                            plan.notice.actionLabel,
                            BlockingReceiver.unlockIntent(this),
                        )
                        .build()
                )
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTICE_ID,
                    notice.build(),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
                )
            } else {
                startForeground(NOTICE_ID, notice.build())
            }
        } catch (error: IllegalStateException) {
            // Android refused, because it restarted the service at a bad moment. Go on without the
            // notice for as long as it lets us. The next check starts the service properly.
            Log.w("NiBlocking", "Not in the foreground: ${error.javaClass.simpleName}")
        }
    }

    internal companion object {
        private const val CHANNEL = "ni_blocking"
        private const val NOTICE_ID = 0x4E42
        private const val LOOK_EVERY_MS = 500L
        private const val OVERLAP_MS = 10_000L
        private const val LOOK_BACK_MS = 12 * 60 * 60 * 1000L
        private const val BEAT_EVERY_MS = 30_000L

        @Volatile
        var running = false
            private set

        /** Returns false if Android does not allow it now. */
        fun start(context: Context): Boolean =
            try {
                context.startForegroundService(Intent(context, BlockingService::class.java))
                true
            } catch (error: IllegalStateException) {
                Log.w("NiBlocking", "Could not start: ${error.javaClass.simpleName}")
                running
            }
    }
}
