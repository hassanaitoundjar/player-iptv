import Flutter
import UIKit
import AVKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    let pipChannel = FlutterMethodChannel(name: "com.evoflix.pip",
                                          binaryMessenger: controller.binaryMessenger)
    
    pipChannel.setMethodCallHandler({
      (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
      switch call.method {
      case "isSupported":
        if #available(iOS 15.0, *) {
          result(true)
        } else {
          result(false)
        }
      case "enable":
        // PiP is typically handled automatically by AVPlayerViewController on iOS
        // For manual control, we would need to access the video player
        result(true)
      case "disable":
        // PiP is typically exited by user action on iOS
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    })
    
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
