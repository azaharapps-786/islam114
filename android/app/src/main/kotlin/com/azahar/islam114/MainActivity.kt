package com.azahar.islam114

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.Surface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var heading: TrueHeadingStream? = null
    private var alarmsChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AzanAlarms.restore(this)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        heading = TrueHeadingStream()
        EventChannel(messenger, "islam114/true_heading").setStreamHandler(heading)
        alarmsChannel = MethodChannel(messenger, "islam114/azan_alarms").also { channel ->
            channel.setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "status" -> result.success(AzanAlarms.status(this))
                        "save" -> {
                            AzanAlarms.save(this, call.arguments as String)
                            result.success(null)
                        }
                        "stop" -> {
                            stopService(Intent(this, AzanPlaybackService::class.java))
                            result.success(null)
                        }
                        "exactPermission" -> {
                            if (Build.VERSION.SDK_INT >= 31 && !AzanAlarms.canSchedule(this)) {
                                startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName")))
                            }
                            result.success(null)
                        }
                        "notificationPermission" -> {
                            if (Build.VERSION.SDK_INT >= 33 &&
                                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                                if (getPreferences(MODE_PRIVATE).getBoolean("asked_azan_notifications", false) &&
                                    !shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)) {
                                    startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
                                } else {
                                    getPreferences(MODE_PRIVATE).edit().putBoolean("asked_azan_notifications", true).apply()
                                    requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 114)
                                }
                            } else if (!getSystemService(android.app.NotificationManager::class.java).areNotificationsEnabled()) {
                                if (Build.VERSION.SDK_INT >= 26) {
                                    startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
                                } else {
                                    startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                                }
                            }
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (failure: Exception) {
                    result.error("alarm_update_failed", failure.javaClass.simpleName, null)
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        heading?.start()
        alarmsChannel?.invokeMethod("permissionsChanged", null)
    }

    override fun onPause() {
        heading?.stop()
        super.onPause()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        heading?.onCancel(null)
        heading = null
        alarmsChannel?.setMethodCallHandler(null)
        alarmsChannel = null
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "islam114/true_heading").setStreamHandler(null)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 114) alarmsChannel?.invokeMethod("permissionsChanged", null)
    }

    private inner class TrueHeadingStream : EventChannel.StreamHandler, SensorEventListener {
        private val sensors = getSystemService(SENSOR_SERVICE) as SensorManager
        private val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        private val matrix = FloatArray(9)
        private val adjusted = FloatArray(9)
        private val orientation = FloatArray(3)
        private var sink: EventChannel.EventSink? = null
        private var declination = 0f

        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            val coordinates = arguments as? Map<*, *>
            val latitude = (coordinates?.get("latitude") as? Number)?.toFloat()
            val longitude = (coordinates?.get("longitude") as? Number)?.toFloat()
            if (sensor == null || latitude == null || longitude == null) {
                events.success(null)
                events.endOfStream()
                return
            }
            val altitude = (coordinates?.get("altitude") as? Number)?.toFloat() ?: 0f
            declination = GeomagneticField(latitude, longitude, altitude, System.currentTimeMillis()).declination
            sink = events
            start()
        }

        override fun onCancel(arguments: Any?) {
            stop()
            sink = null
        }

        fun start() {
            if (sink != null && sensor != null) sensors.registerListener(this, sensor, 100_000)
        }

        fun stop() {
            sensors.unregisterListener(this)
        }

        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
            if (accuracy < SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM) sink?.success(null)
        }

        @Suppress("DEPRECATION")
        override fun onSensorChanged(event: SensorEvent) {
            if (event.accuracy < SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM) {
                sink?.success(null)
                return
            }
            SensorManager.getRotationMatrixFromVector(matrix, event.values)
            val (x, y) = when (windowManager.defaultDisplay.rotation) {
                Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
                Surface.ROTATION_180 -> SensorManager.AXIS_MINUS_X to SensorManager.AXIS_MINUS_Y
                Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
                else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
            }
            if (!SensorManager.remapCoordinateSystem(matrix, x, y, adjusted)) return
            SensorManager.getOrientation(adjusted, orientation)
            val magnetic = Math.toDegrees(orientation[0].toDouble())
            sink?.success((magnetic + declination + 360) % 360)
        }
    }
}
