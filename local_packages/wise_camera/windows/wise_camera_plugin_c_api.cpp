#include "include/wise_camera/wise_camera_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "wise_camera_plugin.h"

void WiseCameraPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  wise_camera::WiseCameraPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
