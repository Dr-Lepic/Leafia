package com.leafia.leafia

import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val LIGHT_EVENT_CHANNEL = "com.leafia.leafia/ambient_light"
        private const val LIGHT_METHOD_CHANNEL = "com.leafia.leafia/ambient_light_control"
        private const val HOME_WIDGET_CHANNEL = "com.leafia.leafia/home_widget"
        private const val APP_UPDATER_CHANNEL = "com.leafia.leafia/app_updater"
        private const val UPDATE_FILE_PROVIDER_SUFFIX = ".leafia_update_provider"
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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            APP_UPDATER_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canRequestPackageInstalls" -> {
                    val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        packageManager.canRequestPackageInstalls()
                    } else {
                        true
                    }
                    result.success(allowed)
                }
                "openUnknownSourcesSettings" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "installApk" -> {
                    val filePath = call.argument<String>("filePath")
                    result.success(launchApkInstaller(filePath))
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

    private fun launchApkInstaller(filePath: String?): Boolean {
        if (filePath.isNullOrBlank()) return false
        return try {
            val updatesRoot = File(cacheDir, "updates").canonicalFile
            val apkFile = File(filePath).canonicalFile
            if (!apkFile.exists() || !apkFile.isFile) return false
            if (!apkFile.path.startsWith(updatesRoot.path + File.separator)) return false

            val contentUri = FileProvider.getUriForFile(
                this,
                "$packageName$UPDATE_FILE_PROVIDER_SUFFIX",
                apkFile
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
