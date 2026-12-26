import Cocoa
import FlutterMacOS
import Carbon

public class SwitchKeyboardPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "switch_keyboard_plugin", binaryMessenger: registrar.messenger)
    let instance = SwitchKeyboardPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getPlatformVersion":
      result("macOS " + ProcessInfo.processInfo.operatingSystemVersionString)
    case "switchKeyboard":
        guard
            let args = call.arguments as? [String: Any],
            let language = args["language"] as? String
        else {
            result(FlutterError(code: "BAD_ARGS", message: "Missing language", details: nil))
            return
        }
        if language == "english" {
            let ok = selectAsciiCapableInputSource()
            result(ok)
        } else {
            result(FlutterError(code: "UNSUPPORTED", message: "Unsupported language", details: nil))
        }
    default:
        result(FlutterMethodNotImplemented)
    }
  }
}

private func selectAsciiCapableInputSource() -> Bool {
  // 使用 String 键，避免 CFString? 到 Any 的警告
  let props: [String: Any] = [
    kTISPropertyInputSourceType as String: kTISTypeKeyboardLayout as String,
    kTISPropertyInputSourceIsASCIICapable as String: true
  ]
  guard let listRef = TISCreateInputSourceList(props as CFDictionary, false) else {
    return false
  }
  let list = listRef.takeRetainedValue() as NSArray

  var target: TISInputSource?
  for item in list {
    // CoreFoundation 类型在 Swift 中桥接为对象，直接强转
    let src = item as! TISInputSource
    if let idPtr = TISGetInputSourceProperty(src, kTISPropertyInputSourceID) {
      let cfType = Unmanaged<CFTypeRef>.fromOpaque(idPtr).takeUnretainedValue()
      if let idStr = cfType as? String, idStr == "com.apple.keylayout.US" {
        target = src
        break
      }
    }
  }
  if target == nil && list.count > 0 {
    target = list.object(at: 0) as! TISInputSource
  }
  guard let selected = target else { return false }

  let status = TISSelectInputSource(selected)
  return status == noErr
}
