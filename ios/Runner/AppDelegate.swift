import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  // PhonePe returns through a custom URL scheme. Keep the AppDelegate path
  // for plugins that still listen to application open-URL callbacks.
  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    notifyPhonePeOpenURL(url, options: options)
    return super.application(app, open: url, options: options)
  }
}

func notifyPhonePeOpenURL(
  _ url: URL,
  options: [UIApplication.OpenURLOptionsKey: Any] = [:]
) {
  var userInfo: [String: Any] = [:]
  userInfo["options"] = options
  userInfo["openUrl"] = url
  NotificationCenter.default.post(
    name: NSNotification.Name("ApplicationOpenURLNotification"),
    object: nil,
    userInfo: userInfo
  )
}
