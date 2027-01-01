import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var channels: [AnyObject] = []

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TavernChannels") {
      let messenger = registrar.messenger()
      channels = [
        IslandsChannel(registrar: registrar), FeelChannel(messenger: messenger),
        VoiceChannel(messenger: messenger), IOSSpeechChannel(messenger: messenger),
      ]
    }
  }
}

// Native services used by the voice and WebView channels. No host plugin,
// engine, or overlay is registered in this target.
func arguments(_ call: FlutterMethodCall) -> [String: Any] {
  call.arguments as? [String: Any] ?? [:]
}

func onMain(_ work: @escaping () -> Void) {
  DispatchQueue.main.async(execute: work)
}

func openAppSettings(_ address: String, result: @escaping FlutterResult) {
  guard address == UIApplication.openSettingsURLString, let url = URL(string: address) else {
    return result(false)
  }
  UIApplication.shared.open(url) { result($0) }
}

// The shared audio coordinator checks for both interruptions and a reset
// requiring the user to restart audio explicitly.
struct PetOverlayAudioRecoveryState {
  var interrupted = false
  private(set) var requiresUserAction = false

  var blocker: String? {
    if requiresUserAction { return "overlay_media_reset" }
    return interrupted ? "overlay_audio_interrupted" : nil
  }

  mutating func mediaServicesReset() {
    interrupted = false
    requiresUserAction = true
  }

  mutating func retry(userInitiated: Bool) {
    interrupted = false
    if userInitiated { requiresUserAction = false }
  }
}
