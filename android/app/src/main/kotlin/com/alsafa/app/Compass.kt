package com.alsafa.app

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel

/** Heading from true north. Sensors are registered only while Dart is listening. */
class Compass(context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private val manager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null
    private var declination = 0f
    private var gravity: FloatArray? = null
    private var magnetic: FloatArray? = null
    private var accurate = true
    private var last = 0L

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        val args = arguments as? Map<*, *>
        val lat = (args?.get("lat") as? Number)?.toFloat() ?: 0f
        val lng = (args?.get("lng") as? Number)?.toFloat() ?: 0f
        declination = GeomagneticField(lat, lng, 0f, System.currentTimeMillis()).declination

        val rotation = manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val mag = manager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        val acc = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        when {
            mag == null -> events.error("no_sensor", "No magnetometer", null)
            rotation != null -> {
                manager.registerListener(this, rotation, SensorManager.SENSOR_DELAY_UI)
                manager.registerListener(this, mag, SensorManager.SENSOR_DELAY_NORMAL)
            }
            acc != null -> {
                manager.registerListener(this, mag, SensorManager.SENSOR_DELAY_UI)
                manager.registerListener(this, acc, SensorManager.SENSOR_DELAY_UI)
            }
            else -> events.error("no_sensor", "No compass", null)
        }
    }

    override fun onCancel(arguments: Any?) {
        manager.unregisterListener(this)
        sink = null
        gravity = null
        magnetic = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        val r = FloatArray(9)
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR -> SensorManager.getRotationMatrixFromVector(r, event.values)
            else -> {
                if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) gravity = smooth(gravity, event.values)
                else magnetic = smooth(magnetic, event.values)
                // With a rotation vector the magnetometer is only used for accuracy.
                if (manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) != null) return
                val g = gravity ?: return
                val m = magnetic ?: return
                if (!SensorManager.getRotationMatrix(r, null, g, m)) return
            }
        }
        val now = System.currentTimeMillis()
        if (now - last < 60) return
        last = now
        val o = SensorManager.getOrientation(r, FloatArray(3))
        val heading = (Math.toDegrees(o[0].toDouble()) + declination + 360) % 360
        sink?.success(mapOf("heading" to heading, "accurate" to accurate))
    }

    private fun smooth(old: FloatArray?, new: FloatArray): FloatArray =
        if (old == null) new.clone() else FloatArray(3) { old[it] + 0.15f * (new[it] - old[it]) }

    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {
        if (sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            accurate = accuracy >= SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM
        }
    }
}
