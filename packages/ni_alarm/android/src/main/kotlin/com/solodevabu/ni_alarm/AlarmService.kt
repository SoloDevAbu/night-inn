package com.solodevabu.ni_alarm

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/** Makes the sound and shows the notification for as long as the alarm rings. */
internal class AlarmService : Service() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val handler = Handler(Looper.getMainLooper())
    private val giveUp = Runnable { AlarmCenter.of(this).giveUp() }
    private var wakeLock: PowerManager.WakeLock? = null
    private var ringer: Ringer? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val center = AlarmCenter.of(this)
        // Android demands this after every start, even if the alarm was stopped in between.
        val state = center.state.value
        val notification = AlarmNotification.of(this, state)
        if (!moveToFront(notification)) {
            // Music that already plays goes on. Otherwise the alarm that backs this one up tries
            // again, and until then the user can at least see it.
            if (ringer == null) {
                if (state.phase == AlarmPhase.RINGING) {
                    getSystemService(NotificationManager::class.java)
                        .notify(AlarmNotification.ID, notification)
                }
                stopSelf()
            }
        } else if (state.phase != AlarmPhase.RINGING) {
            stopSelf()
        } else if (ringer == null) {
            start(state)
            scope.launch {
                center.state.collect { if (it.phase != AlarmPhase.RINGING) stopSelf() }
            }
        }
        // If the phone ends the app while it rings, it starts again.
        return START_STICKY
    }

    /** Returns false if Android refuses, which it does at some moments in the background. */
    private fun moveToFront(notification: Notification): Boolean =
        try {
            startInFront(notification)
            true
        } catch (_: RuntimeException) {
            false
        }

    private fun startInFront(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                AlarmNotification.ID,
                notification,
                // Only apps that may set exact alarms can use the first type. The second one works
                // without, but not right after a restart.
                if (AlarmCenter.of(this).canSchedule) {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED
                } else {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                },
            )
        } else {
            startForeground(AlarmNotification.ID, notification)
        }
    }

    private fun start(state: AlarmState) {
        val plan = state.plan!!
        // Not longer than ringForMs, even if the clock was turned back.
        val left =
            (state.dueMs!! + plan.ringForMs - AlarmCenter.nowMs())
                .coerceIn(0, plan.ringForMs)
        wakeLock =
            getSystemService(PowerManager::class.java)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "night_inn:alarm")
                .apply { acquire(left + LOCK_MARGIN_MS) }
        handler.postDelayed(giveUp, left)
        ringer = Ringer(this, plan.rampMs, plan.vibrate).also { it.start() }
    }

    override fun onDestroy() {
        scope.cancel()
        handler.removeCallbacks(giveUp)
        ringer?.stop()
        wakeLock?.let { if (it.isHeld) it.release() }
        super.onDestroy()
    }

    private companion object {
        const val LOCK_MARGIN_MS = 10_000L
    }
}

internal object AlarmNotification {
    const val ID = 0x4E49 // Unlikely to be used by another plugin of the app.
    const val CHANNEL = "ni_alarm.ringing"

    fun createChannel(context: Context) {
        val channel =
            NotificationChannel(
                CHANNEL,
                context.getString(R.string.ni_alarm_channel),
                NotificationManager.IMPORTANCE_HIGH,
            )
        // The service makes the sound, so that it can start softly.
        channel.setSound(null, null)
        channel.enableVibration(false)
        channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        context.getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }

    fun of(context: Context, state: AlarmState): Notification {
        createChannel(context)
        val text = state.plan?.text
        val screen = ringScreen(context, null)
        val icon = Icon.createWithResource(context, R.drawable.ni_alarm_bell)
        val builder =
            Notification.Builder(context, CHANNEL)
                .setSmallIcon(icon)
                .setColor(context.getColor(R.color.ni_alarm_sky))
                .setContentTitle(text?.title)
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setShowWhen(false)
                .setContentIntent(screen)
                .setFullScreenIntent(screen, true)
                // Android 14 lets people swipe it away. It has the stop button, so it comes back.
                .setDeleteIntent(broadcast(context, null))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        if (state.phase == AlarmPhase.RINGING && text != null) {
            if (state.snoozesLeft > 0) {
                val snooze = broadcast(context, AlarmReceiver.ACTION_SNOOZE)
                builder.addAction(
                    Notification.Action.Builder(icon, text.snoozeLabel, snooze).build()
                )
            }
            // An activity, because a receiver may not open the app.
            val stop = ringScreen(context, RingActivity.ACTION_STOP)
            builder.addAction(Notification.Action.Builder(icon, text.stopLabel, stop).build())
        }
        return builder.build()
    }

    private fun ringScreen(context: Context, action: String?): PendingIntent =
        PendingIntent.getActivity(
            context,
            0,
            Intent(context, RingActivity::class.java)
                .setAction(action)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun broadcast(context: Context, action: String?): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, AlarmReceiver::class.java).setAction(action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
}
