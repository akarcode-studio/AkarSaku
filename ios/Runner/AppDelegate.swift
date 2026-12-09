import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // flutter_local_notifications: tampilkan notifikasi saat app di foreground.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.akarcode.akarsaku/widget",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "updateAllowance", let args = call.arguments as? [String: Any] {
        let defaults = UserDefaults.standard
        defaults.set(args["amountText"] as? String ?? "Rp ••••••", forKey: "akarsaku_widget_amount")
        defaults.set(args["subtitleText"] as? String ?? "Tahu. Atur. Tabung.", forKey: "akarsaku_widget_subtitle")
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
