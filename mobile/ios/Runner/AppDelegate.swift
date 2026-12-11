import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var players: [String: AVAudioPlayer] = [:]
  private var current: AVAudioPlayer?
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let session = AVAudioSession.sharedInstance()
    guard (try? session.setCategory(.ambient, mode: .default)) != nil else { return }
    for id in ["tap","feature","open","close","scan","login","success","sent","receive","error"] {
      let key = FlutterDartProject.lookupKey(forAsset: "assets/\(id).wav")
      if let path = Bundle.main.path(forResource: key, ofType: nil),
         let audio = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path)) {
        audio.prepareToPlay()
        players[id] = audio
      }
    }
    let channel = FlutterMethodChannel(name: "school/sound", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      defer { result(nil) }
      guard let self, UIApplication.shared.applicationState == .active,
            !session.isOtherAudioPlaying, !session.secondaryAudioShouldBeSilencedHint,
            let args = call.arguments as? [String: Any], let id = args["id"] as? String,
            let audio = self.players[id], (try? session.setCategory(.ambient)) != nil else { return }
      self.current?.stop()
      audio.currentTime = 0
      audio.volume = (args["volume"] as? NSNumber)?.floatValue ?? 0.35
      self.current = audio
      audio.play()
    }
  }
}
