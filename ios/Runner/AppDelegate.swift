import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let mapsKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
       !mapsKey.isEmpty,
       !mapsKey.hasPrefix("$(") {
      GMSServices.provideAPIKey(mapsKey)
    }
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      UIDevice.current.isBatteryMonitoringEnabled = true
      let deviceChannel = FlutterMethodChannel(
        name: "app.musico/device",
        binaryMessenger: controller.binaryMessenger
      )
      deviceChannel.setMethodCallHandler { call, result in
        guard call.method == "getBatteryLevel" else {
          result(FlutterMethodNotImplemented)
          return
        }
        let level = UIDevice.current.batteryLevel
        result(level < 0 ? nil : Int((level * 100).rounded()))
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
