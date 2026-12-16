package com.classflow.classflow

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.pm.PackageManager
import android.os.Build
import com.classflow.classflow.widget.Widget2x2
import com.classflow.classflow.widget.Widget4x2
import com.classflow.classflow.widget.Widget4x4
import com.classflow.classflow.widget.WidgetEngine
import com.classflow.classflow.widget.WidgetLock
import com.classflow.classflow.widget.WidgetUpdater
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.classflow.app/widgets"

    private val iconAliases = mapOf(
        "classic" to "com.classflow.classflow.IconClassic",
        "neon" to "com.classflow.classflow.IconNeon",
        "cyber" to "com.classflow.classflow.IconCyber",
        "gold" to "com.classflow.classflow.IconGold",
        "newyear" to "com.classflow.classflow.IconNewYear"
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "syncData" -> {
                        val scheduleJson = call.argument<String>("scheduleJson") ?: "{}"
                        val bellsJson = call.argument<String>("bellsJson") ?: "[]"
                        val themeJson = call.argument<String>("themeJson") ?: "{}"
                        WidgetEngine.saveData(this, scheduleJson, bellsJson, themeJson)
                        WidgetUpdater.updateAll(this)
                        result.success(true)
                    }
                    "pinWidget" -> {
                        val size = call.argument<String>("size") ?: "4x2"
                        val cls = when (size) {
                            "2x2" -> Widget2x2::class.java
                            "4x4" -> Widget4x4::class.java
                            "lock" -> WidgetLock::class.java
                            else -> Widget4x2::class.java
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val mgr = AppWidgetManager.getInstance(this)
                            if (mgr.isRequestPinAppWidgetSupported) {
                                mgr.requestPinAppWidget(ComponentName(this, cls), null, null)
                                result.success(true)
                                return@setMethodCallHandler
                            }
                        }
                        result.success(false)
                    }
                    "setAppIcon" -> {
                        val iconId = call.argument<String>("iconId") ?: "classic"
                        val targetAlias = iconAliases[iconId] ?: iconAliases["classic"]!!
                        val pm = packageManager
                        for ((_, clsName) in iconAliases) {
                            val state = if (clsName == targetAlias) {
                                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                            } else {
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                            }
                            pm.setComponentEnabledSetting(
                                ComponentName(this, clsName),
                                state,
                                PackageManager.DONT_KILL_APP
                            )
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
