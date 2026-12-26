import 'package:switch_keyboard_plugin/keyboard_language.dart';
import 'package:switch_keyboard_plugin/switch_keyboard_plugin.dart';

class KeyboardUtils {
  /// 显示英文键盘
  static Future<bool> showKeyboard() async{
    try {
      return await SwitchKeyboardPlugin.switchKeyboard(KeyboardLanguage.english);
    } catch (e) {
      return false;
    }
  }

}
