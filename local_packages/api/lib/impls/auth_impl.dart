import 'dart:developer';
import 'package:api/apis/auth.dart';
import 'package:api/entities/entities.dart';
import 'package:lib_common/common.dart';
import 'package:wise_http/wise_http.dart';

const String syncDateUrl = '/auth/date';

class AuthImpl implements AuthApi {
  // 发送验证码
  @override
  Future<ResponseEntity<String>> sendSmsCode({required String path, required RequestConfig config}) async {
    var seconds = await GeneralUtil.getSyncDate();
    final rawHeader = config.headers ?? {};
    final signature = generateSignature(config.appId, config.appSecret, seconds);
    rawHeader['APP-SIGNATURE'] = '$seconds;$signature';
    var response = await WiseHttp().request(path, Method.post,
        data: config.data,
        parameters: config.parameters,
        options: config.options,
        cancelToken: config.cancelToken,
        requireToken: config.requireToken,
        requireCache: config.requireCache,
        headers: rawHeader);
    return ResponseEntity<String>.fromJson(response);
  }

  // 登录
  @override
  Future<ResponseEntity<AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>>> smsLogin(
      {required String path, required RequestConfig config}) async {
    var seconds = await GeneralUtil.getSyncDate();
    final rawHeader = config.headers ?? {};
    final signature = generateSignature(config.appId, config.appSecret, seconds);
    rawHeader['APP-SIGNATURE'] = '$seconds;$signature';
    var response = await WiseHttp().request(path, Method.post,
        data: config.data,
        parameters: config.parameters,
        options: config.options,
        cancelToken: config.cancelToken,
        requireToken: config.requireToken,
        requireCache: config.requireCache,
        headers: rawHeader);
    return ResponseEntity<AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>>.fromJson(response,
        fromJson: (json) => AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>.fromJson(json,
            fromJson: (json) => ListEntity<PlatformResponseEntity>.fromJson(json,
                fromJson: (json) => PlatformResponseEntity.fromJson(json))));
  }

  // 踢出设备
  @override
  Future<ResponseEntity<AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>>> removeDevice(
      {required String path, required RequestConfig config}) async {
    var seconds = await GeneralUtil.getSyncDate();
    final rawHeader = config.headers ?? {};
    final signature = generateSignature(config.appId, config.appSecret, seconds);
    rawHeader['APP-SIGNATURE'] = '$seconds;$signature';
    var response = await WiseHttp().request(path, Method.post,
        data: config.data,
        parameters: config.parameters,
        options: config.options,
        cancelToken: config.cancelToken,
        requireToken: config.requireToken,
        requireCache: config.requireCache,
        headers: rawHeader);
    return ResponseEntity<AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>>.fromJson(response,
        fromJson: (json) => AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>.fromJson(json,
            fromJson: (json) => ListEntity<PlatformResponseEntity>.fromJson(json,
                fromJson: (json) => PlatformResponseEntity.fromJson(json))));
  }

  // 刷新token
  @override
  Future<ResponseEntity<AuthSmsLoginResponseEntity>> refreshToken(
      {required String path, required RequestConfig config}) async {
    var seconds = await GeneralUtil.getSyncDate();
    final rawHeader = config.headers ?? {};
    final signature = generateSignature(config.appId, config.appSecret, seconds);
    rawHeader['APP-SIGNATURE'] = '$seconds;$signature';
    var response = await WiseHttp().request(path, Method.post,
        data: config.data,
        parameters: config.parameters,
        options: config.options,
        cancelToken: config.cancelToken,
        requireToken: config.requireToken,
        requireCache: config.requireCache,
        headers: rawHeader);
    return ResponseEntity<AuthSmsLoginResponseEntity>.fromJson(response,
        fromJson: (json) => AuthSmsLoginResponseEntity.fromJson(json));
  }

  // 退出登录
  @override
  Future<ResponseEntity> logout({required String path, required RequestConfig config}) async {
    var seconds = await GeneralUtil.getSyncDate();
    final rawHeader = config.headers ?? {};
    final signature = generateSignature(config.appId, config.appSecret, seconds);
    rawHeader['APP-SIGNATURE'] = '$seconds;$signature';
    var response = await WiseHttp().request(path, Method.delete,
        data: config.data,
        parameters: config.parameters,
        options: config.options,
        cancelToken: config.cancelToken,
        requireToken: config.requireToken,
        requireCache: config.requireCache,
        headers: rawHeader);
    return ResponseEntity<String>.fromJson(response);
  }

  String generateSignature(String appId, String appSecret, int seconds) {
    final signatureParam = "WISEappId=$appId&timestamp=$seconds";
    log("signatureParam = $signatureParam");
    String signature = AlgorithmsUtils.hmacSha256(appSecret, signatureParam);
    log("end calc signature = $signature");
    return signature;
  }
}

class GeneralUtil {
  // 当前服务器时间
  static Future<int> getSyncDate() async {
    var seconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    log("current device date time seconds = $seconds");
    try {
      var syncResp = await WiseHttp().request(syncDateUrl, Method.get);
      if (syncResp is Map) {
        seconds = syncResp['date'];
      }
      log("sync time from server is => $seconds");
    } catch (e) {
      log("sync time fail reason =>$e ");
    }
    return Future.value(seconds);
  }
}
