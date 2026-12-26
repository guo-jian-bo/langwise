import 'dart:developer';
import 'dart:io';

import 'package:api/api.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:login_module/entity/login_device.dart';
import 'package:login_module/loading.dart';
import 'package:login_module/logger.dart';
import 'package:login_module/login_config.dart';
import 'package:login_module/login_logger.dart';
import 'package:login_module/toast.dart';
import 'http/http_env.dart';

import 'http/request_model.dart';

final class LoginHelper {
  static final LoginHelper _instance = LoginHelper._internal();

  factory LoginHelper() => _instance;

  LoginHelper._internal();

  Logger? _logger;
  LoginConfig? _config;
  ToastApi? _toastApi;
  LoadingApi? _loadingApi;
  HttpEnv? _currentEnv;

  bool isInit = false;

  // 初始化参数
  Future<void> init(HttpEnv env, {Logger? logger, LoginConfig? config, ToastApi? toastApi, LoadingApi? loadingApi}) async {
    log("init login module ~");
    if (isInit) {
      log("cannot duplicate init ");
      return;
    }
    isInit = true;
    _logger = logger ?? LoginLogger();
    _config = config ?? LoginConfig();
    _toastApi = toastApi;
    _loadingApi = loadingApi;
    _currentEnv = env;
  }

  // 设置环境
  void setHttpEnv(HttpEnv env) {
    _currentEnv = env;
  }

  String host() {
    return _currentEnv?.host ?? '';
  }

  LoginConfig? config() {
    return _config;
  }

  Logger logger() {
    return _logger!;
  }

  ToastApi? toast() {
    return _toastApi;
  }

  LoadingApi? loading() {
    return _loadingApi;
  }


  HttpEnv? env;

  String? _deviceType;
  String? _modelName;

  Future<void> getDeviceInfo() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    if(kIsWeb){
      _deviceType = DeviceType.web.category;
      WebBrowserInfo webBrowserInfo = await deviceInfo.webBrowserInfo;
      _modelName = webBrowserInfo.browserName.name;
    }else if(Platform.isAndroid){
      _deviceType = DeviceType.android.category;
      AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      _modelName = androidInfo.name;
    }else if(Platform.isIOS) {
      _deviceType = DeviceType.ios.category;
      IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
      _modelName = iosInfo.name;
    }else if(Platform.isMacOS){
      _deviceType = DeviceType.macOS.category;
      MacOsDeviceInfo macOsInfo = await deviceInfo.macOsInfo;
      _modelName = macOsInfo.computerName;
    }else if(Platform.isWindows){
      _deviceType = DeviceType.windows.category;
      WindowsDeviceInfo windowsInfo = await deviceInfo.windowsInfo;
      _modelName = windowsInfo.computerName;
    }else if(Platform.isLinux){
      _deviceType = DeviceType.linux.category;
      LinuxDeviceInfo linuxInfo = await deviceInfo.linuxInfo;
      _modelName = linuxInfo.name;
    } else {
      _deviceType = DeviceType.other.category;
      _modelName = 'unknown';
    }
  }

  String getPlatform() {
    return _deviceType ?? DeviceType.other.category;
  }

  String getPlatformName() {
    return _modelName ?? 'unknown';
  }

  String get appId => _currentEnv?.appId ?? '';

  String get appSecret => _currentEnv?.appSecret ?? '';

  /// 发送验证码
  Future<ResponseEntity<String>> sendSms({
    required String callingCode,
    required String phoneNumber,
    Map<String, dynamic>? header,
  }) async {
    await getDeviceInfo();
    return await AuthImpl().sendSmsCode(
      path: Model.sendLoginSms,
      config: RequestConfig(
          data: AuthSmsSendRequestEntity(callingCode: callingCode, phoneNumber: phoneNumber).toJson(),
          appId: appId,
          appSecret: appSecret),
    );
  }

  ///{
  //     "callingCode": "+86",
  //     "phoneNumber": "18575550731",
  //     "smsCode": "xxxx",
  //     "deviceType": "PHONE", //必填，可取值PHONE、PAD、NTT、OTHER
  //     "modelName": "iPhone 12", //必填
  //     "deviceId": "xxx" //当新下载APP首次登录时可以不填，当不
  //                         //填时登录成功后服务器会下发设备ID给前端，前端负责保存
  // }

  // 登录
  Future<ResponseEntity<AuthSmsLoginResponseEntity<ListEntity<PlatformResponseEntity>>>> smsLogin({
    required String code,
    required String callingCode,
    required String phoneNumber,
    String? platformId,
  }) async {

    await getDeviceInfo();
    return await AuthImpl().smsLogin(
      path: Model.smsLogin,
      config: RequestConfig(
          data: AuthSmsLoginRequestEntity(
                  code: code,
                  callingCode: callingCode,
                  phoneNumber: phoneNumber,
                  platform: _deviceType ?? '',
                  platformName: _modelName ?? '',
                  platformId: platformId)
              .toJson(),
          appId: appId,
          appSecret: appSecret),
    );
  }

  // {
  // "requestId": "xxxx",
  // "ids": ["xxxx"] //用户选择的需要踢掉的设备ID列表
  // }

  /// 踢掉设备
  Future<ResponseEntity<AuthSmsLoginResponseEntity>> removeDeviceList({
    required String platform,
    required String platformId,
    required String platformName,
    required String requestId,
  }) async {

    await getDeviceInfo();
    return await AuthImpl().removeDevice(
        path: Model.removeDeviceLogin,
        config: RequestConfig(
            data: AuthSmsRemoveDeviceRequestEntity(
                    platform: platform, platformId: platformId, platformName: platformName, requestId: requestId)
                .toJson(),
            appId: appId,
            appSecret: appSecret));
  }

  /*
  {
    "refreshToken": "xxxxx",
    "deviceType": "PHONE", //必填，可取值PHONE、PAD、OTHER
    "modelName": "iPhone 12", //必填
    "deviceId": "xxx"  //必填
}
   */

  ///刷新Token 不需要传入参数，
  Future<ResponseEntity<AuthSmsLoginResponseEntity>> refreshToken(String refreshToken, String platformId) async {
    await getDeviceInfo();
    log("after get device info _deviceType = $_deviceType");

    return await AuthImpl().refreshToken(
      path: Model.refreshToken,
      config: RequestConfig(
          data: AuthRefreshTokenRequestEntity(
                  platform: _deviceType ?? '',
                  platformName: _modelName ?? '',
                  platformId: platformId,
                  refreshToken: refreshToken)
              .toJson(),
          appId: appId,
          appSecret: appSecret),
    );
  }

  ///参数requestId
  Future<ResponseEntity?> logout(
    String phoneNumber, {
    required String platformId,
    required bool requireToken,
    required String token,
    required String refreshToken,
  }) async {
    log("get cache token = $token");
    if (token.isEmpty) {
      log("before logout get token is null");
      return null;
    }

    if (refreshToken.isEmpty) {
      log("before logout get refreshToken is null");
      return null;
    }


    await getDeviceInfo();
    return await AuthImpl().logout(
        path: Model.logout,
        config: RequestConfig(
            data: AuthLogoutRequestEntity(
                    platform: _deviceType ?? '',
                    platformName: _modelName ?? '',
                    platformId: platformId,
                    refreshToken: refreshToken)
                .toJson(),
            requireToken: requireToken,
            appId: appId,
            appSecret: appSecret));
  }



  showLoading() {
    if (config()?.enableLoading == true) {
      loading()?.show();
    }
  }

  hideLoading() {
    if (config()?.enableLoading == true) {
      loading()?.show();
    }
  }

  toastMsg(String msg) {
    if (config()?.enableToast == true) {
      toast()?.showToast(msg);
    }
  }
}
