package com.example.card_benefits

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Each icon is an activity-alias in AndroidManifest.xml.
    private val icons = listOf("classic", "gold", "emerald", "midnight", "ivory")

    private fun alias(name: String) = ComponentName(
        this, "${MainActivity::class.java.`package`!!.name}.Icon_$name")

    private fun enabled(name: String): Boolean =
        when (packageManager.getComponentEnabledSetting(alias(name))) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> name == "classic"
            else -> false
        }

    private fun setEnabled(name: String, on: Boolean) {
        packageManager.setComponentEnabledSetting(
            alias(name),
            if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "credvo/app_icon")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "current" -> result.success(icons.firstOrNull { enabled(it) } ?: "classic")
                    "set" -> {
                        val name = call.arguments as? String
                        if (name == null || name !in icons) {
                            result.error("unknown", "No such icon", null)
                        } else {
                            // Enable the new one first, so there is always a launcher entry.
                            setEnabled(name, true)
                            icons.filter { it != name }.forEach { setEnabled(it, false) }
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
