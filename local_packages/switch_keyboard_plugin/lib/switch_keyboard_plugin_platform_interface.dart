import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'switch_keyboard_plugin_method_channel.dart';
import 'keyboard_language.dart';

abstract class SwitchKeyboardPluginPlatform extends PlatformInterface {
  /// Constructs a SwitchKeyboardPluginPlatform.
  SwitchKeyboardPluginPlatform() : super(token: _token);

  static final Object _token = Object();

  static SwitchKeyboardPluginPlatform _instance = MethodChannelSwitchKeyboardPlugin();

  /// The default instance of [SwitchKeyboardPluginPlatform] to use.
  ///
  /// Defaults to [MethodChannelSwitchKeyboardPlugin].
  static SwitchKeyboardPluginPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [SwitchKeyboardPluginPlatform] when
  /// they register themselves.
  static set instance(SwitchKeyboardPluginPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<bool> switchKeyboard(KeyboardLanguage language) {
    throw UnimplementedError('switchKeyboard() has not been implemented.');
  }
}
