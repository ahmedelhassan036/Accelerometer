package com.example.accelerometer

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "sensor_info_channel"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getAccelerometerInfo") {
                val sensorInfo = getSensorInfo()
                if (sensorInfo != null) {
                    result.success(sensorInfo)
                } else {
                    result.error("UNAVAILABLE", "مستشعر التسارع غير متاح", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getSensorInfo(): String? {
        val sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)

        return if (sensor != null) {
            "الشركة المصنعة: ${sensor.vendor}\n" +
                    "اسم الموديل: ${sensor.name}\n" +
                    "الطاقة: ${sensor.power} mA"
        } else {
            null
        }
    }
}