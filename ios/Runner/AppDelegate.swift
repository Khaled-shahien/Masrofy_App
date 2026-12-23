import AudioToolbox
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var uiSoundIds: [String: SystemSoundID] = [:]

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Lets flutter_local_notifications present and route bill reminders.
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerUiSounds(with: engineBridge.applicationRegistrar.messenger())
  }

  // Keep the channel name in sync with MethodChannelSoundPlayer.channelName.
  // System sounds follow the ring/silent switch and never interrupt other
  // audio.
  private func registerUiSounds(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "masrofy/ui_sounds", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "play",
        let arguments = call.arguments as? [String: Any],
        let name = arguments["name"] as? String,
        let asset = arguments["asset"] as? String
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let soundId = self?.uiSoundId(name: name, asset: asset) else {
        result(FlutterError(code: "ui_sound_failed", message: name, details: nil))
        return
      }
      AudioServicesPlaySystemSound(soundId)
      result(nil)
    }
  }

  private func uiSoundId(name: String, asset: String) -> SystemSoundID? {
    if let loaded = uiSoundIds[name] {
      return loaded
    }
    let key = FlutterDartProject.lookupKey(forAsset: asset)
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else {
      return nil
    }
    var soundId: SystemSoundID = 0
    let status = AudioServicesCreateSystemSoundID(
      URL(fileURLWithPath: path) as CFURL, &soundId)
    guard status == kAudioServicesNoError else {
      return nil
    }
    uiSoundIds[name] = soundId
    return soundId
  }
}
