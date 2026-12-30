package com.example.gym_hub

import android.content.ComponentName
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val mediaPermissionChannel = "gym_hub/media_permission"
    private var permissionResult: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == 802) {
            permissionResult?.success(ReminderReceiver.allowed(this))
            permissionResult = null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pulse/reminders")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "plan" -> {
                        ReminderReceiver.refresh(this, call.arguments as String)
                        result.success(null)
                    }
                    "allowed" -> result.success(ReminderReceiver.allowed(this))
                    "request" -> {
                        if (android.os.Build.VERSION.SDK_INT >= 33 && !ReminderReceiver.allowed(this)) {
                            permissionResult = result
                            requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 802)
                        } else result.success(ReminderReceiver.allowed(this))
                    }
                    else -> result.notImplemented()
                }
            }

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

    /// Comprueba si Pulse aparece entre los servicios con acceso a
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
