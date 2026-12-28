package com.solodevabu.ni_night

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.PowerManager
import kotlinx.coroutines.CompletableDeferred

/** Keeps the app alive and the microphone allowed while [RecordingEngine] records. */
class NightRecordingService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            RecordingEngine.get(this).requestStop()
            return START_NOT_STICKY
        }
        val request = waiting
        waiting = null
        if (request == null) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        try {
            showNotice(request.notice)
        } catch (_: SecurityException) {
            // The app is not on the screen.
            request.isReady.complete(false)
            return START_NOT_STICKY
        } catch (_: IllegalStateException) {
            request.isReady.complete(false)
            return START_NOT_STICKY
        }
        stayAwake(request.forMs)
        request.isReady.complete(true)
        // Android would refuse the microphone to a service that it restarts by itself.
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        wakeLock?.release()
        wakeLock = null
        super.onDestroy()
    }

    private fun showNotice(notice: RecordingNotice) {
        val notification = noticeOf(notice)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            startForeground(NOTICE_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        } else {
            startForeground(NOTICE_ID, notification)
        }
    }

    private fun noticeOf(notice: RecordingNotice): Notification {
        // Does nothing to a channel that exists, so what the user chose stays.
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(
                CHANNEL_ID,
                getString(R.string.ni_night_channel),
                // Silent, because it stays there all night.
                NotificationManager.IMPORTANCE_LOW,
            ),
        )
        val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(this, 0, it, flags)
        }
        val stop = PendingIntent.getService(this, 0, intent(this).setAction(ACTION_STOP), flags)
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ni_night_recording)
            .setContentTitle(notice.title)
            .setContentText(notice.message)
            .setContentIntent(open)
            .setOngoing(true)
            .setCategory(Notification.CATEGORY_SERVICE)
            .addAction(Notification.Action.Builder(null, notice.actionLabel, stop).build())
            .apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
                }
            }
            .build()
    }

    /** Otherwise the processor sleeps when the screen turns off, and nothing is heard. */
    private fun stayAwake(forMs: Long) {
        wakeLock?.release()
        wakeLock = getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "NightInn:recording")
            .apply {
                setReferenceCounted(false)
                acquire(forMs)
            }
    }

    private class Request(val notice: RecordingNotice, val forMs: Long) {
        val isReady = CompletableDeferred<Boolean>()
    }

    companion object {
        private const val ACTION_STOP = "com.solodevabu.ni_night.STOP"
        private const val CHANNEL_ID = "night_recording"
        private const val NOTICE_ID = 0x4E49

        /** Only touched on the main thread. */
        private var waiting: Request? = null

        private fun intent(context: Context) = Intent(context, NightRecordingService::class.java)

        /**
         * Shows the notice for at most [forMs]. Returns false if Android does not allow it, because
         * the app is not on the screen.
         */
        internal suspend fun start(
            context: Context,
            notice: RecordingNotice,
            forMs: Long,
        ): Boolean {
            val request = Request(notice, forMs)
            waiting = request
            try {
                // Not startForegroundService, which crashes the app if Android then refuses the
                // microphone. An app on the screen may start any service.
                context.startService(intent(context))
            } catch (_: IllegalStateException) {
                waiting = null
                return false
            }
            return request.isReady.await()
        }

        /** Whether the user would see the notice. It shows that the microphone is on. */
        internal fun canShowNotice(context: Context): Boolean {
            val manager = context.getSystemService(NotificationManager::class.java)
            val channel = manager.getNotificationChannel(CHANNEL_ID)
            return manager.areNotificationsEnabled() &&
                channel?.importance != NotificationManager.IMPORTANCE_NONE
        }

        internal fun stop(context: Context) {
            context.stopService(intent(context))
        }
    }
}
