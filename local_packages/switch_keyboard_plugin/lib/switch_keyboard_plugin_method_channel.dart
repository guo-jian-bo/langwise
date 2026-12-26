import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'keyboard_language.dart';
import 'switch_keyboard_plugin_platform_interface.dart';

/// An implementation of [SwitchKeyboardPluginPlatform] that uses method channels.
class MethodChannelSwitchKeyboardPlugin extends SwitchKeyboardPluginPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('switch_keyboard_plugin');

  @override
  Future<bool> switchKeyboard(KeyboardLanguage language) async {
    final ok = await methodChannel.invokeMethod<bool>(
      'switchKeyboard',
      {'language': language.name},
    );
    return ok ?? false;
  }
}
