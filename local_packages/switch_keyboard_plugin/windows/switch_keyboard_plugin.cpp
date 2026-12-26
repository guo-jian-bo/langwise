#include "switch_keyboard_plugin.h"

// This must be included before many other Windows headers.
#include <windows.h>

// For getPlatformVersion; remove unless needed for your plugin implementation.
#include <VersionHelpers.h>

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <sstream>

namespace switch_keyboard_plugin {

// static
void SwitchKeyboardPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows *registrar) {
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), "switch_keyboard_plugin",
          &flutter::StandardMethodCodec::GetInstance());

  auto plugin = std::make_unique<SwitchKeyboardPlugin>();

  channel->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto &call, auto result) {
        plugin_pointer->HandleMethodCall(call, std::move(result));
      });

  registrar->AddPlugin(std::move(plugin));
}

SwitchKeyboardPlugin::SwitchKeyboardPlugin() {}

SwitchKeyboardPlugin::~SwitchKeyboardPlugin() {}

static bool ActivateEnglishUSLayout() {
  // 00000409 = English (United States)
  HKL hkl = LoadKeyboardLayout(L"00000409", KLF_ACTIVATE);
  return hkl != nullptr;
}

void SwitchKeyboardPlugin::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue> &method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (method_call.method_name().compare("switchKeyboard") == 0) {
    const auto* args = std::get_if<flutter::EncodableMap>(method_call.arguments());
    if (!args) {
      result->Error("BAD_ARGS", "Missing arguments");
      return;
    }
    auto it = args->find(flutter::EncodableValue("language"));
    if (it == args->end()) {
      result->Error("BAD_ARGS", "Missing language");
      return;
    }
    const std::string* lang = std::get_if<std::string>(&it->second);
    if (!lang) {
      result->Error("BAD_ARGS", "language must be a string");
      return;
    }
    if (*lang == "english") {
      bool ok = ActivateEnglishUSLayout();
      result->Success(flutter::EncodableValue(ok));
    } else {
      result->Error("UNSUPPORTED", "Unsupported language");
    }
  } else {
    result->NotImplemented();
  }
}

}  // namespace switch_keyboard_plugin
