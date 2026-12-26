import 'package:flutter/cupertino.dart';
import 'package:wise_camera/photo_capture.dart';

import 'wise_camera_platform_interface.dart';

class WiseCamera {
  Future<String?> getPlatformVersion() {
    return WiseCameraPlatform.instance.getPlatformVersion();
  }

  // 设备列表
  Future<List<CameraDevice>?> getCameras() {
    return WiseCameraPlatform.instance.getCameras();
  }

  // 开始-启动相机
  Future<Map<Object, Object?>> start({String? deviceId}) {
    return WiseCameraPlatform.instance.start(deviceId: deviceId);
  }

  // 拍照
  Future<void> takePhoto() {
    return WiseCameraPlatform.instance.takePhoto();
  }

  // 开始-预览视图
  Widget buildCameraView() {
    return WiseCameraPlatform.instance.buildCameraView();
  }

  // 释放相机
  void dispose() {
    WiseCameraPlatform.instance.dispose();
  }
}
