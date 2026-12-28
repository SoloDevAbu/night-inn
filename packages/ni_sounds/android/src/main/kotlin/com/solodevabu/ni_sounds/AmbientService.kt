package com.solodevabu.ni_sounds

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
import android.graphics.drawable.Icon
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.KeyEvent
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.launch

/**
 * Keeps the process alive while sounds play, and shows a notice with a stop
 * button. Playing itself is up to [AmbientController].
 */
internal class AmbientService : Service() {
    private val scope = MainScope()
    private lateinit var controller: AmbientController
    private lateinit var mediaSession: MediaSession

    /** What this service was started for. By the time it ends, something new may play. */
    private var playing: AmbientController.Session? = null

    /** Without headphones the sounds would suddenly fill the room. */
    private val headphonesGone =
        object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) = controller.end(playing)
        }

    override fun onBind(intent: Intent?) = null

    override fun onCreate() {
        super.onCreate()
        controller = Ambient.controller(this)
        // With a media session, Android shows the notice even if the user turned
        // down notifications.
        mediaSession = MediaSession(this, "ambient")
        mediaSession.setCallback(Buttons())
        registerReceiver(headphonesGone, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY))
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            controller.end(playing)
            // For a press that arrives after the sounds have ended.
            stopSelf(startId)
            return START_NOT_STICKY
        }
        val session = controller.session
        if (session == null) {
            // Stopped before Android got around to starting this.
            stopSelf(startId)
            return START_NOT_STICKY
        }
        val isNew = playing == null
        playing = session
        if (moveToForeground() && isNew) {
            scope.launch {
                combine(controller.statuses(), controller.notice, ::Pair).collect { (status, notice) ->
                    show(status, notice)
                }
            }
        }
        // After a crash there is nothing to go on with, so silence is right.
        return START_NOT_STICKY
    }

    private fun moveToForeground(): Boolean =
        try {
            val notification = notification(controller.notice.value)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTICE_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
            } else {
                startForeground(NOTICE_ID, notification)
            }
            true
        } catch (e: IllegalStateException) {
            // The user left the app in the moment before this ran.
            Log.w("ni_sounds", "Android refused the foreground", e)
            controller.end(playing)
            false
        }

    private fun show(status: StatusMessage, notice: AmbientNotice) {
        if (status.state == AmbientState.STOPPED || controller.session !== playing) return
        val isPlaying = status.state == AmbientState.PLAYING
        mediaSession.setMetadata(
            MediaMetadata
                .Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, notice.message)
                .putString(MediaMetadata.METADATA_KEY_ARTIST, notice.title)
                .build(),
        )
        mediaSession.setPlaybackState(
            PlaybackState
                .Builder()
                .setState(
                    if (isPlaying) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                    PlaybackState.PLAYBACK_POSITION_UNKNOWN,
                    if (isPlaying) 1f else 0f,
                ).setActions(PlaybackState.ACTION_STOP)
                // The button that Android 13 and later show.
                .addCustomAction(ACTION_STOP, notice.actionLabel, R.drawable.ni_sounds_stop)
                .build(),
        )
        mediaSession.isActive = true
        getSystemService(NotificationManager::class.java).notify(NOTICE_ID, notification(notice))
    }

    private fun notification(notice: AmbientNotice): Notification {
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(CHANNEL, notice.title, NotificationManager.IMPORTANCE_LOW).apply {
                setShowBadge(false)
            },
        )
        val stop = Intent(this, AmbientService::class.java).setAction(ACTION_STOP)
        val stopAction =
            Notification.Action
                .Builder(
                    Icon.createWithResource(this, R.drawable.ni_sounds_stop),
                    notice.actionLabel,
                    PendingIntent.getService(this, 0, stop, PendingIntent.FLAG_IMMUTABLE),
                ).build()
        val open =
            packageManager.getLaunchIntentForPackage(packageName)?.let {
                PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
            }
        return Notification
            .Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ni_sounds_playing)
            .setContentTitle(notice.message)
            .setContentText(notice.title)
            .setContentIntent(open)
            .setCategory(Notification.CATEGORY_TRANSPORT)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setShowWhen(false)
            .addAction(stopAction)
            .setStyle(
                Notification.MediaStyle().setMediaSession(mediaSession.sessionToken).setShowActionsInCompactView(0),
            ).build()
    }

    override fun onDestroy() {
        scope.cancel()
        unregisterReceiver(headphonesGone)
        mediaSession.release()
        controller.end(playing)
        super.onDestroy()
    }

    private inner class Buttons : MediaSession.Callback() {
        override fun onStop() = controller.end(playing)

        override fun onCustomAction(action: String, extras: Bundle?) {
            if (action == ACTION_STOP) controller.end(playing)
        }

        /** Headphones have no stop button, so their pause button does it. */
        override fun onMediaButtonEvent(intent: Intent): Boolean {
            @Suppress("DEPRECATION") // The new one needs Android 13.
            val event = intent.getParcelableExtra<KeyEvent>(Intent.EXTRA_KEY_EVENT)
            if (event?.keyCode !in STOP_KEYS) return super.onMediaButtonEvent(intent)
            if (event?.action == KeyEvent.ACTION_DOWN) controller.end(playing)
            return true
        }
    }

    private companion object {
        const val ACTION_STOP = "com.solodevabu.ni_sounds.STOP"
        const val CHANNEL = "ambient"
        const val NOTICE_ID = 2401

        val STOP_KEYS =
            setOf(
                KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
                KeyEvent.KEYCODE_MEDIA_PAUSE,
                KeyEvent.KEYCODE_MEDIA_STOP,
                KeyEvent.KEYCODE_HEADSETHOOK,
            )
    }
}
