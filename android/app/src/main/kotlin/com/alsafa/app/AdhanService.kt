package com.alsafa.app

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log

/** Runs only while the adhan is playing. */
class AdhanService : Service() {
    private var player: MediaPlayer? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        Alarms.createChannels(this)
        val stop = PendingIntent.getService(
            this, 1, Intent(this, AdhanService::class.java).setAction(ACTION_STOP), PendingIntent.FLAG_IMMUTABLE
        )
        val label = Alarms.prefs(this).getString("stopLabel", "إيقاف") ?: "إيقاف"
        val n = Alarms.builder(
            this, Alarms.CHANNEL_PLAYER,
            intent.getStringExtra("title") ?: "", intent.getStringExtra("body") ?: ""
        )
            .setOngoing(true)
            .setCategory(Notification.CATEGORY_ALARM)
            .setDeleteIntent(stop)
            .addAction(Notification.Action.Builder(null, label, stop).build())
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(NOTIFICATION_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIFICATION_ID, n)
        }
        play(intent.getStringExtra("path"))
        return START_NOT_STICKY
    }

    private fun play(path: String?) {
        player?.release()
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(path!!)
                setOnCompletionListener { stopSelf() }
                setOnErrorListener { _, _, _ -> stopSelf(); true }
                prepare()
                start()
            }
        } catch (e: Exception) {
            Log.w("AlSafa", "cannot play adhan", e)
            stopSelf()
        }
    }

    override fun onDestroy() {
        player?.release()
        player = null
        super.onDestroy()
    }

    companion object {
        const val ACTION_STOP = "com.alsafa.app.STOP_ADHAN"
        private const val NOTIFICATION_ID = 7
    }
}
