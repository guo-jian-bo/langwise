import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'photo_capture.dart';
import 'wise_camera_platform_interface.dart';

/// An implementation of [WiseCameraPlatform] that uses method channels.
class MethodChannelWiseCamera extends WiseCameraPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('wise_camera');

  @visibleForTesting
  static const String kPhotoEventName = 'photo';

  // 接收照片流事件
  @visibleForTesting
  final eventChannel = const EventChannel(
    'dev.timelywise/wise_camera/event',
  );

  // 标识暂停
  bool _pausing = false;

  Stream<Map<Object?, Object?>>? _eventsStream;

  Stream<Map<Object?, Object?>> get eventsStream {
    _eventsStream ??= eventChannel.receiveBroadcastStream().cast<Map<Object?, Object?>>();
    return _eventsStream!;
  }

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }

  // 获取设备列表
  @override
  Future<List<CameraDevice>?> getCameras() async {
    if (!_pausing && textureId != null) {
      throw Exception("相机已经开始.");
    }

    // 请求权限
    await _requestCameraPermission();

    List<CameraDevice> cameras = [];
    try {
      final List<Object?>? success = await methodChannel.invokeMethod('getCameras');
      if (success != null) {
        for (final Object? m in success) {
          final t = Map<String, dynamic>.from(m as Map);
          final String? id = t['id'] as String?;
          final String? name = t['name'] as String?;
          final String? position = t['position'] as String?;
          cameras.add(CameraDevice(id: id, name: name, position: position));
        }
      }
    } catch (e) {
      rethrow;
    }
    print('--获取设备列表.cameras:$cameras😆😆--');
    return cameras;
  }

  // 开始-启动相机
  @override
  Future<Map<Object, Object?>> start({String? deviceId}) async {
    if (!_pausing && textureId != null) {
      throw Exception("相机已经开始.");
    }

    // 请求权限
    await _requestCameraPermission();

    Map<String, dynamic> startResult;
    try {
      final Map<Object?, Object?>? success = await methodChannel.invokeMethod('start', {"deviceId": deviceId});
      startResult = Map<String, dynamic>.from(success as Map);
      print("---startResult: $startResult---");
    } catch (e) {
      rethrow;
    }

    int? newTextureId = startResult['textureId'] as int?;
    textureId = newTextureId;
    print('--MethodChannelWiseCamera 初始化完成.startResult:$startResult, _textureId:$textureId😆😆--');
    return startResult;
  }

  // 拍照
  @override
  Future<void> takePhoto() async {
    return await methodChannel.invokeMethod<void>('takePhoto');
  }

  @override
  Future<void> stop() async {
    if (textureId == null) {
      return;
    }

    textureId = null;
    _pausing = false;

    await methodChannel.invokeMethod<void>('stop');
  }

  @override
  Future<void> pause() async {
    if (_pausing) {
      return;
    }

    _pausing = true;

    await methodChannel.invokeMethod<void>('pause');
  }

  // 外界纹理加载相机页面
  @override
  Widget buildCameraView() {
    if (textureId == null) {
      return const SizedBox();
    }
    print('---外接纹理_textureId:$textureId---');
    return Texture(textureId: textureId!);
  }

  // 照片流事件处理
  @override
  Stream<PhotoCapture?> get photosStream {
    return eventsStream
        .where((e) => e['name'] == kPhotoEventName)
        .map((event) => _parseBarcode(event))
        .handleError(_parseBarcodeError);
  }

  // 解析数据
  PhotoCapture? _parseBarcode(Map<Object?, Object?>? event) {
    if (event == null) {
      return null;
    }
    // print('---😆😆MethodChannelMobileScanner, 监听扫描结果, event： $event😆😆---');

    if (Platform.isMacOS) {
      final Uint8List? imageBytes = event['image'] as Uint8List?;
      final String? filePath = event['filePath'] as String?;
      print('---MethodChannelWiseCamera, 监听拍照结果, filePath: $filePath---');
      return PhotoCapture(image: imageBytes, filePath: filePath, size: Size.zero);
    }

    throw Exception("支持macos");
  }

  Never _parseBarcodeError(Object error, StackTrace stackTrace) {
    throw error;
  }

  // 请求视频流权限
  Future<void> _requestCameraPermission() async {
    try {
      int? state = await methodChannel.invokeMethod<int>('state');
      print("权限state: $state");
      final int authorizationState = await methodChannel.invokeMethod<int>('state') ?? 0;

      switch (authorizationState) {
      // 已经有权限, 不需要重新获取
        case 1:
          return;
      /*
      Android没有未确定的授权状态。因此，如果权限被拒绝，请再次请求。
       */
        case 2:
        case 0:
          final bool permissionGranted = await methodChannel.invokeMethod<bool>('request') ?? false;
          if (!permissionGranted) {
            throw Exception(
              "请求权限被拒permissionDenied",
            );
          }
      }
    } catch (e) {
      // 请求权限无效, 重发异常
      rethrow;
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
  }
}
