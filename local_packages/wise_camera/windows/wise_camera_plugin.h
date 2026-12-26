#ifndef FLUTTER_PLUGIN_WISE_CAMERA_PLUGIN_H_
#define FLUTTER_PLUGIN_WISE_CAMERA_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

namespace wise_camera {

class WiseCameraPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  WiseCameraPlugin();

  virtual ~WiseCameraPlugin();

  // Disallow copy and assign.
  WiseCameraPlugin(const WiseCameraPlugin&) = delete;
  WiseCameraPlugin& operator=(const WiseCameraPlugin&) = delete;

  // Called when a method is called on this plugin's channel from Dart.
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue> &method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
};

}  // namespace wise_camera

#endif  // FLUTTER_PLUGIN_WISE_CAMERA_PLUGIN_H_
