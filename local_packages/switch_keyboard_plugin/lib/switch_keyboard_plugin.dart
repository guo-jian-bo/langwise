
import 'switch_keyboard_plugin_platform_interface.dart';
import 'keyboard_language.dart';

class SwitchKeyboardPlugin {

  /// * 请求切换键盘语言（尽力而为）
  /// * 在ios和android上返回false，不支持强制切换键盘语言
  /// * 在macos和windows上建议在键盘弹出之前调用，但是不能阻止用户切换输入法
  static Future<bool> switchKeyboard(KeyboardLanguage language) {
    return SwitchKeyboardPluginPlatform.instance.switchKeyboard(language);
  }
}

