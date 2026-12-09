package com.akarcode.akarsaku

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
    }
}
