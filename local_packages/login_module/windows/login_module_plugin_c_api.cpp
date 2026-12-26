#include "include/login_module/login_module_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "login_module_plugin.h"

void LoginModulePluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  login_module::LoginModulePlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
