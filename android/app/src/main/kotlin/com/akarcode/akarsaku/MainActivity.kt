package com.akarcode.akarsaku

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity wajib untuk local_auth (kunci biometrik).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.akarcode.akarsaku/widget"
        ).setMethodCallHandler { call, result ->
            if (call.method == "updateAllowance") {
                val amount = call.argument<String>("amountText") ?: "Rp ••••••"
                val subtitle = call.argument<String>("subtitleText") ?: "Tahu. Atur. Tabung."
                AkarSakuWidgetProvider.saveAndRefresh(applicationContext, amount, subtitle)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.akarcode.akarsaku/bank_notif"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "drain" -> result.success(BankNotificationListener.drain(applicationContext))
                "isEnabled" -> result.success(
                    Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
                        ?.contains(packageName) == true
                )
                "openSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
