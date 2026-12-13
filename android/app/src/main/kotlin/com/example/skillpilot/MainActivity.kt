package com.example.skillpilot

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.skillpilot/app_icon"

    private val aliases = mapOf(
        "blue" to "com.example.skillpilot.LauncherBlue",
        "light" to "com.example.skillpilot.LauncherLight",
        "dark" to "com.example.skillpilot.LauncherDark",
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppIcon" -> {
                        result.success(getCurrentIconKey())
                    }
                    "setAppIcon" -> {
                        val iconKey = call.argument<String>("icon")
                        if (iconKey == null || !aliases.containsKey(iconKey)) {
                            result.error("INVALID_ICON", "Unknown icon key: $iconKey", null)
                            return@setMethodCallHandler
                        }
                        switchLauncherIcon(iconKey)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getCurrentIconKey(): String {
        val pm = packageManager
        for ((key, className) in aliases) {
            val state = pm.getComponentEnabledSetting(ComponentName(packageName, className))
            if (state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED) {
                return key
            }
        }
        return "blue"
    }

    private fun switchLauncherIcon(targetKey: String) {
        val pm = packageManager
        for ((key, className) in aliases) {
            val newState = if (key == targetKey) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            pm.setComponentEnabledSetting(
                ComponentName(packageName, className),
                newState,
                PackageManager.DONT_KILL_APP,
            )
        }
    }
}
