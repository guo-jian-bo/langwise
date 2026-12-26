import 'package:flutter_test/flutter_test.dart';
import 'package:wise_camera/wise_camera.dart';
import 'package:wise_camera/wise_camera_platform_interface.dart';
import 'package:wise_camera/wise_camera_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockWiseCameraPlatform
    with MockPlatformInterfaceMixin
    implements WiseCameraPlatform {

  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final WiseCameraPlatform initialPlatform = WiseCameraPlatform.instance;

  test('$MethodChannelWiseCamera is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelWiseCamera>());
  });

  test('getPlatformVersion', () async {
    WiseCamera wiseCameraPlugin = WiseCamera();
    MockWiseCameraPlatform fakePlatform = MockWiseCameraPlatform();
    WiseCameraPlatform.instance = fakePlatform;

    expect(await wiseCameraPlugin.getPlatformVersion(), '42');
  });
}
