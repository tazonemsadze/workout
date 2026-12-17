import Flutter
import UIKit
import WidgetKit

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
    WidgetBridge.register(messenger: engineBridge.applicationRegistrar.messenger())
  }
}

/// Gives the Flutter app the shared App Group folder and lets it refresh the widget.
enum WidgetBridge {
  static let baseAppGroup = "group.io.workoutwidget.shared"
  static var channel: FlutterMethodChannel?

  /// AltStore renames App Groups when it re-signs with a free Apple ID and
  /// writes the new names into the ALTAppGroups Info.plist key.
  static var appGroup: String {
    if let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String], !groups.isEmpty {
      return groups.filter { $0.contains(baseAppGroup) }.min { $0.count < $1.count } ?? groups[0]
    }
    return baseAppGroup
  }

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "workout/widget", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "containerPath":
        result(FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?.path)
      case "reloadWidgets":
        WidgetCenter.shared.reloadAllTimelines()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }
}
