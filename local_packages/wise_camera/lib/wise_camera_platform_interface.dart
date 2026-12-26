import 'package:flutter/material.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'photo_capture.dart';
import 'wise_camera_method_channel.dart';

abstract class WiseCameraPlatform extends PlatformInterface {
  WiseCameraPlatform() : super(token: _token);

  static final Object _token = Object();

  static WiseCameraPlatform _instance = MethodChannelWiseCamera();

  // 外接纹理
  int? textureId;

  /// The default instance of [WiseCameraPlatform] to use.
  ///
  /// Defaults to [MethodChannelWiseCamera].
  static WiseCameraPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [WiseCameraPlatform] when
  /// they register themselves.
  static set instance(WiseCameraPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }

  // 获取设备列表
  Future<List<CameraDevice>?> getCameras() {
    throw UnimplementedError('getCameras() has not been implemented.');
  }

  // 开始-启动相机
  Future<Map<Object, Object?>> start({String? deviceId}) {
    throw UnimplementedError('start() has not been implemented.');
  }

  Future<void> stop() {
    throw UnimplementedError('stop() has not been implemented.');
  }

  Future<void> pause() async {
    throw UnimplementedError('pause() has not been implemented.');
  }

  // 拍照
  Future<void> takePhoto() {
    throw UnimplementedError('takePhoto() has not been implemented.');
  }

  // 外界纹理加载相机页面
  Widget buildCameraView() {
    throw UnimplementedError('buildCameraView() has not been implemented.');
  }

  // 捕获的图片
  Stream<PhotoCapture?> get photosStream {
    throw UnimplementedError('barcodesStream has not been implemented.');
  }

  // 释放
  Future<void> dispose() {
    throw UnimplementedError('barcodesStream has not been implemented.');
  }
}
