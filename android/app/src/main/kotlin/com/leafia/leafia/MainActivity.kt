package com.leafia.leafia

import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val LIGHT_EVENT_CHANNEL = "com.leafia.leafia/ambient_light"
        private const val LIGHT_METHOD_CHANNEL = "com.leafia.leafia/ambient_light_control"
        private const val HOME_WIDGET_CHANNEL = "com.leafia.leafia/home_widget"
    }

    private var pendingWidgetRoute: String? = null
    private var homeWidgetChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureWidgetRoute(intent, notifyIfAttached = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureWidgetRoute(intent, notifyIfAttached = true)
    }

    private fun captureWidgetRoute(intent: Intent?, notifyIfAttached: Boolean) {
        val route = intent?.getStringExtra(LeafiaDueTodayWidgetProvider.EXTRA_WIDGET_ROUTE)
        if (!route.isNullOrBlank()) {
            val channel = homeWidgetChannel
            if (notifyIfAttached && channel != null) {
                channel.invokeMethod("onWidgetRoute", route)
            } else {
                pendingWidgetRoute = route
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HOME_WIDGET_CHANNEL
        )
        homeWidgetChannel = widgetChannel
        widgetChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateDueTodayWidget" -> {
                    val payload = call.arguments as? Map<*, *>
                    if (payload != null) {
                        LeafiaDueTodayWidgetProvider.saveAndRefresh(applicationContext, payload)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "updateAllHomeWidgets" -> {
                    val bundle = call.arguments as? Map<*, *>
                    if (bundle != null) {
                        LeafiaWidgetCoordinator.saveBundleAndRefreshAll(applicationContext, bundle)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "consumePendingWidgetRoute" -> {
                    val route = pendingWidgetRoute
                    pendingWidgetRoute = null
                    result.success(route)
                }
                else -> result.notImplemented()
            }
        }

        val sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val lightSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_LIGHT)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            LIGHT_METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasAmbientLightSensor" -> result.success(lightSensor != null)
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            LIGHT_EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            private var listener: SensorEventListener? = null

            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                if (sensorManager == null || lightSensor == null || events == null) {
                    events?.endOfStream()
                    return
                }
                val sensorListener = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent?) {
                        val lux = event?.values?.firstOrNull()?.toDouble() ?: return
                        if (!lux.isNaN() && !lux.isInfinite() && lux >= 0.0) {
                            events.success(lux)
                        }
                    }

                    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
                        // No-op: accuracy shifts do not require interrupting the stream.
                    }
                }
                listener = sensorListener
                sensorManager.registerListener(
                    sensorListener,
                    lightSensor,
                    SensorManager.SENSOR_DELAY_UI
                )
            }

            override fun onCancel(arguments: Any?) {
                val active = listener
                if (active != null && sensorManager != null) {
                    sensorManager.unregisterListener(active)
                }
                listener = null
            }
        })
    }
}
