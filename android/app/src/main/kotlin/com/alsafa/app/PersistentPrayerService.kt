package com.alsafa.app

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock

/** User-enabled foreground notification. It runs only while the user enables this feature. */
class PersistentPrayerService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var title = "الصفى"
    private var city = ""
    private var hijri = ""
    private var nextAt = 0L
    private var lang = "ar"

    private val ticker = object : Runnable {
        override fun run() {
            updateNotification()
            handler.postDelayed(this, 30_000L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        Alarms.createChannels(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.getBooleanExtra("disable", false) == true) {
            Alarms.prefs(this).edit().putBoolean("persistent_enabled", false).apply()
            stopSelf()
            return START_NOT_STICKY
        }
        title = intent?.getStringExtra("title") ?: title
        city = intent?.getStringExtra("city") ?: city
        hijri = intent?.getStringExtra("hijri") ?: hijri
        nextAt = intent?.getLongExtra("nextAt", nextAt) ?: nextAt
        lang = intent?.getStringExtra("lang") ?: lang
        Alarms.prefs(this).edit().putBoolean("persistent_enabled", true)
            .putString("persistent_title", title).putString("persistent_city", city)
            .putString("persistent_hijri", hijri).putLong("persistent_nextAt", nextAt)
            .putString("persistent_lang", lang).apply()
        updateNotification()
        handler.removeCallbacks(ticker)
        handler.post(ticker)
        return START_STICKY
    }

    private fun updateNotification() {
        val now = System.currentTimeMillis()
        val remaining = (nextAt - now).coerceAtLeast(0L)
        val body = listOf(city, hijri).filter { it.isNotBlank() }.joinToString(" • ")
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val builder = Alarms.builder(this, Alarms.CHANNEL_PERSISTENT, title, body)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_STATUS)
            .setContentIntent(open)
            .setWhen(SystemClock.elapsedRealtime() + remaining)
            .setUsesChronometer(true)
            .setColor(if (remaining <= 30 * 60 * 1000L) 0xFFB3261E.toInt() else 0xFF9A6B43.toInt())
        if (android.os.Build.VERSION.SDK_INT >= 24) builder.setChronometerCountDown(true)
        val n = builder.build()
        if (android.os.Build.VERSION.SDK_INT >= 34) {
            startForeground(NOTIFICATION_ID, n, android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else startForeground(NOTIFICATION_ID, n)
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, n)
    }

    override fun onDestroy() {
        handler.removeCallbacks(ticker)
        super.onDestroy()
    }

    companion object { private const val NOTIFICATION_ID = 41 }
}
