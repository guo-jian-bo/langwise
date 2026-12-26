#ifndef FLUTTER_PLUGIN_SWITCH_KEYBOARD_PLUGIN_H_
#define FLUTTER_PLUGIN_SWITCH_KEYBOARD_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

namespace switch_keyboard_plugin {

class SwitchKeyboardPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  SwitchKeyboardPlugin();

  virtual ~SwitchKeyboardPlugin();

  // Disallow copy and assign.
  SwitchKeyboardPlugin(const SwitchKeyboardPlugin&) = delete;
  SwitchKeyboardPlugin& operator=(const SwitchKeyboardPlugin&) = delete;

  // Called when a method is called on this plugin's channel from Dart.
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue> &method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
};

}  // namespace switch_keyboard_plugin

#endif  // FLUTTER_PLUGIN_SWITCH_KEYBOARD_PLUGIN_H_
