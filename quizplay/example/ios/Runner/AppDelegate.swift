import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    // 配置音频会话支持多播放器
    configureAudioSession()


    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func configureAudioSession() {
    do {
      let audioSession = AVAudioSession.sharedInstance()
      
      // 设置音频类别为播放和录制，允许与其他音频混合
      try audioSession.setCategory(
        .playAndRecord,
        mode: .default,
        options: [.mixWithOthers, .allowBluetooth, .defaultToSpeaker]
      )
      
      // 激活音频会话
      try audioSession.setActive(true)
      
      print("Audio session configured for multiple players")
    } catch {
      print("Failed to configure audio session: \(error)")
    }
  }

}
