import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'permissions_macos_plugin_method_channel.dart';

abstract class PermissionsMacosPluginPlatform extends PlatformInterface {
  /// Constructs a PermissionsMacosPluginPlatform.
  PermissionsMacosPluginPlatform() : super(token: _token);

  static final Object _token = Object();

  static PermissionsMacosPluginPlatform _instance = MethodChannelPermissionsMacosPlugin();

  static PermissionsMacosPluginPlatform get instance => _instance;

  static set instance(PermissionsMacosPluginPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<void> openSettings() async{
    throw UnimplementedError('openSettings() has not been implemented.');
  }
  
  /// 打开特定权限的系统设置页面
  /// 
  /// [permission] - 权限类型 (camera, microphone, notification, photos等)
  Future<bool> openSpecificSettings(String permission) async {
    throw UnimplementedError('openSpecificSettings() has not been implemented.');
  }

  Future<String?> requestNotificationPermission() {
    throw UnimplementedError('requestNotificationPermission() has not been implemented.');
  }

  Future<String?> requestCameraPermission() {
    throw UnimplementedError('requestCameraPermission() has not been implemented.');
  }

  Future<String?> requestMicrophonePermission() {
    throw UnimplementedError('requestMicrophonePermission() has not been implemented.');
  }

  /// 请求文件访问权限（路径可选）
  Future<bool> requestFileAccess({
    String? path,
    bool write = false,
  }) {
    throw UnimplementedError('requestFileAccess() has not been implemented.');
  }

  /// 检查路径访问权限
  Future<bool> checkFileAccess(String path) {
    throw UnimplementedError('checkFileAccess() has not been implemented.');
  }

  /// 启动安全作用域（必须在文件操作前调用）
  Future<void> startAccessing(String path) async {
    throw UnimplementedError('startAccessing() has not been implemented.');
  }

  /// 释放安全作用域（操作完成后调用）
  Future<void> stopAccessing(String path) async {
    throw UnimplementedError('stopAccessing() has not been implemented.');
  }


  /// 请求目录访问权限
  Future<bool> requestDirectoryAccess(String path) {
    throw UnimplementedError('requestDirectoryAccess() has not been implemented.');
  }

  /// 检查目录访问权限
  Future<bool> checkDirectoryAccess(String path) {
    throw UnimplementedError('checkDirectoryAccess() has not been implemented.');
  }
}
