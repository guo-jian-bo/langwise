import 'package:api/entities/entities.dart';

abstract class AuthApi {
  // 发送验证码
  Future<ResponseEntity<String>> sendSmsCode({required String path, required RequestConfig config});

  // 登录
  Future<ResponseEntity<AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>>> smsLogin(
      {required String path, required RequestConfig config});

  // 踢出设备
  Future<ResponseEntity<AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>>> removeDevice(
      {required String path, required RequestConfig config});

  // 刷新token
  Future<ResponseEntity<AuthSmsLoginResponseEntity>> refreshToken(
      {required String path, required RequestConfig config});

  // 退出登录
  Future<ResponseEntity> logout({required String path, required RequestConfig config});
}
