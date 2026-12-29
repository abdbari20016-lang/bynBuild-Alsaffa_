package com.alsafa.app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/** Exact alarms; persisted so they survive reboot. No polling, no background service. */
object Alarms {
    const val CHANNEL_PRAYER = "prayer_times"
    const val CHANNEL_PLAYER = "adhan_player"
    const val CHANNEL_PERSISTENT = "persistent_prayer"
    const val TEST_ID = 999
    private const val PREFS = "alsafa_alarms"

    fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun createChannels(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = c.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_PRAYER, "مواقيت الصلاة", NotificationManager.IMPORTANCE_HIGH)
        )
        // Silent channel: the service plays the audio itself.
        val player = NotificationChannel(CHANNEL_PLAYER, "الأذان", NotificationManager.IMPORTANCE_HIGH)
        player.setSound(null, null)
        nm.createNotificationChannel(player)
        val persistent = NotificationChannel(CHANNEL_PERSISTENT, "الإشعار الدائم لمواقيت الصلاة", NotificationManager.IMPORTANCE_LOW)
        persistent.setSound(null, null)
        persistent.enableVibration(false)
        nm.createNotificationChannel(persistent)
    }

    private fun pending(c: Context, id: Int, json: String?): PendingIntent {
        val i = Intent(c, AlarmReceiver::class.java)
        if (json != null) i.putExtra("alarm", json)
        return PendingIntent.getBroadcast(c, id, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    fun canExact(c: Context): Boolean =
        Build.VERSION.SDK_INT < 31 || c.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

    fun set(c: Context, a: JSONObject) {
        val am = c.getSystemService(AlarmManager::class.java)
        val time = a.getLong("time")
        val op = pending(c, a.getInt("id"), a.toString())
        if (canExact(c)) {
            val open = PendingIntent.getActivity(
                c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE
            )
            am.setAlarmClock(AlarmManager.AlarmClockInfo(time, open), op)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, op)
        }
    }

    fun replaceAll(c: Context, alarms: JSONArray) {
        val am = c.getSystemService(AlarmManager::class.java)
        val old = JSONArray(prefs(c).getString("list", "[]"))
        for (i in 0 until old.length()) am.cancel(pending(c, old.getJSONObject(i).getInt("id"), null))
        prefs(c).edit().putString("list", alarms.toString()).apply()
        restore(c)
    }

    fun restore(c: Context) {
        val list = JSONArray(prefs(c).getString("list", "[]"))
        val now = System.currentTimeMillis()
        for (i in 0 until list.length()) {
            val a = list.getJSONObject(i)
            if (a.getLong("time") > now) set(c, a)
        }
    }

    fun builder(c: Context, channel: String, title: String, body: String): Notification.Builder {
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, channel) else Notification.Builder(c)
        val open = PendingIntent.getActivity(c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        return b.setSmallIcon(R.drawable.ic_stat)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(open)
            .setAutoCancel(true)
    }

    @Suppress("DEPRECATION")
    fun notify(c: Context, id: Int, title: String, body: String) {
        createChannels(c)
        val b = builder(c, CHANNEL_PRAYER, title, body)
        if (Build.VERSION.SDK_INT < 26) {
            b.setDefaults(Notification.DEFAULT_ALL).setPriority(Notification.PRIORITY_HIGH)
        }
        c.getSystemService(NotificationManager::class.java).notify(id, b.build())
    }
}
