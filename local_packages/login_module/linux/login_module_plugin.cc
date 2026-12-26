#include "include/login_module/login_module_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>
#include <sys/utsname.h>

#include <cstring>

#include "login_module_plugin_private.h"

#define LOGIN_MODULE_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), login_module_plugin_get_type(), \
                              LoginModulePlugin))

struct _LoginModulePlugin {
  GObject parent_instance;
};

G_DEFINE_TYPE(LoginModulePlugin, login_module_plugin, g_object_get_type())

// Called when a method call is received from Flutter.
static void login_module_plugin_handle_method_call(
    LoginModulePlugin* self,
    FlMethodCall* method_call) {
  g_autoptr(FlMethodResponse) response = nullptr;

  const gchar* method = fl_method_call_get_name(method_call);

  if (strcmp(method, "getPlatformVersion") == 0) {
    response = get_platform_version();
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  fl_method_call_respond(method_call, response, nullptr);
}

FlMethodResponse* get_platform_version() {
  struct utsname uname_data = {};
  uname(&uname_data);
  g_autofree gchar *version = g_strdup_printf("Linux %s", uname_data.version);
  g_autoptr(FlValue) result = fl_value_new_string(version);
  return FL_METHOD_RESPONSE(fl_method_success_response_new(result));
}

static void login_module_plugin_dispose(GObject* object) {
  G_OBJECT_CLASS(login_module_plugin_parent_class)->dispose(object);
}

static void login_module_plugin_class_init(LoginModulePluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = login_module_plugin_dispose;
}

static void login_module_plugin_init(LoginModulePlugin* self) {}

static void method_call_cb(FlMethodChannel* channel, FlMethodCall* method_call,
                           gpointer user_data) {
  LoginModulePlugin* plugin = LOGIN_MODULE_PLUGIN(user_data);
  login_module_plugin_handle_method_call(plugin, method_call);
}

void login_module_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  LoginModulePlugin* plugin = LOGIN_MODULE_PLUGIN(
      g_object_new(login_module_plugin_get_type(), nullptr));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel =
      fl_method_channel_new(fl_plugin_registrar_get_messenger(registrar),
                            "login_module",
                            FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, method_call_cb,
                                            g_object_ref(plugin),
                                            g_object_unref);

  g_object_unref(plugin);
}
