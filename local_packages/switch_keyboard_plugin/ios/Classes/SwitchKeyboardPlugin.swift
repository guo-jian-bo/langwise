import Flutter
import UIKit

public class SwitchKeyboardPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "switch_keyboard_plugin", binaryMessenger: registrar.messenger())
    let instance = SwitchKeyboardPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "switchKeyboard":
        guard
            let args = call.arguments as? [String: Any],
            let language = args["language"] as? String
        else {
            result(FlutterError(code: "BAD_ARGS", message: "Missing language", details: nil))
            return
        }
        if language == "english" {
            let success = setAsciiKeyboardForFirstResponder()
            result(success)
        } else {
            result(FlutterError(code: "UNSUPPORTED", message: "Unsupported language", details: nil))
        }
    default:
        result(FlutterMethodNotImplemented)
    }
  }
}

private extension SwitchKeyboardPlugin {
  func setAsciiKeyboardForFirstResponder() -> Bool {
    guard let window = UIApplication.shared.windows.first(where: { $0.isKeyWindow }) else {
      return false
    }
    guard let first = findFirstResponder(in: window) else {
      return false
    }
    if let tf = first as? UITextField {
      tf.keyboardType = .asciiCapable
      tf.reloadInputViews()
      return true
    } else if let tv = first as? UITextView {
      tv.keyboardType = .asciiCapable
      tv.reloadInputViews()
      return true
    }
    return false
  }

  func findFirstResponder(in view: UIView) -> UIView? {
    if view.isFirstResponder { return view }
    for sub in view.subviews {
      if let r = findFirstResponder(in: sub) { return r }
    }
    return nil
  }
}
