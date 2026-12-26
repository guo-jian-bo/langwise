#include "include/switch_keyboard_plugin/switch_keyboard_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "switch_keyboard_plugin.h"

void SwitchKeyboardPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  switch_keyboard_plugin::SwitchKeyboardPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
