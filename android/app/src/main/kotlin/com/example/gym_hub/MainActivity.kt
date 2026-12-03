package com.example.gym_hub

import android.content.ComponentName
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val mediaPermissionChannel = "gym_hub/media_permission"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            mediaPermissionChannel,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasNotificationAccess" -> result.success(hasNotificationAccess())
                else -> result.notImplemented()
            }
        }
    }

    /// Comprueba si Gym Hub aparece entre los servicios con acceso a
    /// notificaciones. Es el permiso que Android exige para leer y controlar
    /// las sesiones multimedia de otras apps.
    private fun hasNotificationAccess(): Boolean {
        val enabled = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ) ?: return false

        return enabled
            .split(":")
            .mapNotNull { ComponentName.unflattenFromString(it) }
            .any { it.packageName == packageName }
    }
}
