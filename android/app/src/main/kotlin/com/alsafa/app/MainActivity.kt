package com.alsafa.app

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

class MainActivity : FlutterActivity() {
    private var permissionResult: MethodChannel.Result? = null
    private var pickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Alarms.createChannels(this)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        EventChannel(messenger, "alsafa/compass").setStreamHandler(Compass(this))
        MethodChannel(messenger, "alsafa/native").setMethodCallHandler { call, result ->
            try {
                handle(call, result)
            } catch (e: Exception) {
                result.error("native", e.message, null)
            }
        }
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "schedule" -> {
                Alarms.prefs(this).edit()
                    .putBoolean("respectSilent", call.argument<Boolean>("respectSilent") ?: true)
                    .putString("stopLabel", call.argument<String>("stopLabel"))
                    .apply()
                Alarms.replaceAll(this, JSONArray(call.argument<List<Map<String, Any?>>>("alarms")!!.map { JSONObject(it) }))
                result.success(null)
            }
            "test" -> {
                Alarms.prefs(this).edit().putString("stopLabel", call.argument<String>("stopLabel")).apply()
                Alarms.set(this, JSONObject(call.argument<Map<String, Any?>>("alarm")!!))
                result.success(null)
            }
            "requestNotifications" -> requestNotifications(result)
            "status" -> result.success(
                mapOf(
                    "notifications" to getSystemService(NotificationManager::class.java).areNotificationsEnabled(),
                    "exact" to Alarms.canExact(this),
                    "battery" to getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName),
                )
            )
            "openSettings" -> {
                openSettings(call.arguments as String)
                result.success(null)
            }
            "filesDir" -> result.success(filesDir.absolutePath)
            "pickAudio" -> {
                pickResult?.success(null)
                pickResult = result
                val i = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("audio/*")
                startActivityForResult(i, PICK)
            }
            "stopAdhan" -> {
                stopService(Intent(this, AdhanService::class.java))
                result.success(null)
            }
            "persistentNotification" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (!enabled) {
                    stopService(Intent(this, PersistentPrayerService::class.java))
                    Alarms.prefs(this).edit().putBoolean("persistent_enabled", false).apply()
                } else {
                    val service = Intent(this, PersistentPrayerService::class.java)
                        .putExtra("title", call.argument<String>("title") ?: "الصفى")
                        .putExtra("city", call.argument<String>("city") ?: "")
                        .putExtra("hijri", call.argument<String>("hijri") ?: "")
                        .putExtra("nextAt", call.argument<Number>("nextAt")?.toLong() ?: System.currentTimeMillis())
                        .putExtra("lang", call.argument<String>("lang") ?: "ar")
                    if (Build.VERSION.SDK_INT >= 26) startForegroundService(service) else startService(service)
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun requestNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(getSystemService(NotificationManager::class.java).areNotificationsEnabled())
            return
        }
        permissionResult?.success(false)
        permissionResult = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFY)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NOTIFY) {
            permissionResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            permissionResult = null
        }
    }

    private fun openSettings(which: String) {
        val app = Uri.parse("package:$packageName")
        val intent = when {
            which == "exact" && Build.VERSION.SDK_INT >= 31 ->
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, app)
            which == "battery" -> Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            which == "notifications" && Build.VERSION.SDK_INT >= 26 ->
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app)
        }
        try {
            startActivity(intent)
        } catch (e: Exception) {
            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app))
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK) return
        val result = pickResult ?: return
        pickResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            var name = "adhan.mp3"
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) name = it.getString(0) ?: name
            }
            val dir = File(filesDir, "custom").apply { mkdirs() }
            val target = File(dir, name.replace('/', '_'))
            contentResolver.openInputStream(uri)!!.use { input -> target.outputStream().use { input.copyTo(it) } }
            result.success(target.absolutePath)
        } catch (e: Exception) {
            result.error("pick", e.message, null)
        }
    }

    private companion object {
        const val NOTIFY = 11
        const val PICK = 12
    }
}
