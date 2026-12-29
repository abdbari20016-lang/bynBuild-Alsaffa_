package com.alsafa.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.util.Log
import org.json.JSONObject
import java.io.File

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val a = JSONObject(intent.getStringExtra("alarm") ?: return)
        val id = a.getInt("id")
        val title = a.getString("title")
        val body = a.getString("body")
        // Ignore stale alarms (e.g. delivered long after the phone was off).
        if (System.currentTimeMillis() - a.getLong("time") > 10 * 60 * 1000) return

        val path = if (a.isNull("path")) null else a.getString("path")
        val silent = Alarms.prefs(context).getBoolean("respectSilent", true) &&
            context.getSystemService(AudioManager::class.java).ringerMode != AudioManager.RINGER_MODE_NORMAL
        val play = a.getBoolean("sound") && path != null && File(path).exists() && !silent

        if (play) {
            val service = Intent(context, AdhanService::class.java)
                .putExtra("title", title).putExtra("body", body).putExtra("path", path)
            try {
                if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(service)
                else context.startService(service)
                return
            } catch (e: Exception) {
                Log.w("AlSafa", "cannot start adhan service", e)
            }
        }
        // Only post a fallback notification when the user explicitly enabled it.
        if (a.optBoolean("notify", true)) Alarms.notify(context, 1000 + id, title, body)
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Alarms.restore(context)
        val prefs = Alarms.prefs(context)
        if (prefs.getBoolean("persistent_enabled", false)) {
            val service = Intent(context, PersistentPrayerService::class.java)
                .putExtra("title", prefs.getString("persistent_title", "الصفى"))
                .putExtra("city", prefs.getString("persistent_city", ""))
                .putExtra("hijri", prefs.getString("persistent_hijri", ""))
                .putExtra("nextAt", prefs.getLong("persistent_nextAt", 0L))
                .putExtra("lang", prefs.getString("persistent_lang", "ar"))
            try {
                if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(service) else context.startService(service)
            } catch (e: Exception) { Log.w("AlSafa", "persistent service restart blocked", e) }
        }
    }
}
