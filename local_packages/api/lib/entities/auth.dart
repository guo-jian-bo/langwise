// 发送验证码
class AuthSmsSendRequestEntity {
  final String callingCode;
  final String phoneNumber;

  AuthSmsSendRequestEntity({required this.callingCode, required this.phoneNumber});

  Map<String, dynamic> toJson() => {"callingCode": callingCode, "phoneNumber": phoneNumber};
}

// 登录
class AuthSmsLoginRequestEntity {
  final String code;
  final String platform;
  final String platformName;
  final String callingCode;
  final String phoneNumber;
  final String? platformId;

  AuthSmsLoginRequestEntity(
      {required this.code,
      required this.platform,
      required this.platformName,
      required this.callingCode,
      required this.phoneNumber,
      this.platformId});

  Map<String, dynamic> toJson() => {
        "code": code,
        "platform": platform,
        "platformName": platformName,
        "callingCode": callingCode,
        "phoneNumber": phoneNumber,
        "platformId": platformId
      };
}

class AuthSmsLoginResponseEntity<T> {
  final String? platform;
  final String? platformId;
  final String? platformName;
  final String? callingCode;
  final int? userId;
  final String? accessToken;
  final String? refreshToken;
  final String? accessTokenExpired;
  final String? refreshTokenExpired;
  final int? expireIn;
  final String? requestId;
  final T? loginPlatforms;

  AuthSmsLoginResponseEntity(
      {this.platform,
      this.platformId,
      this.platformName,
      this.callingCode,
      this.userId,
      this.accessToken,
      this.refreshToken,
      this.accessTokenExpired,
      this.refreshTokenExpired,
      this.expireIn,
      this.requestId,
      this.loginPlatforms});

  factory AuthSmsLoginResponseEntity.fromJson(Map<String, dynamic> json, {Function? fromJson}) =>
      AuthSmsLoginResponseEntity(
          platform: json["platform"],
          platformId: json["platformId"],
          platformName: json["platformName"],
          callingCode: json["callingCode"],
          userId: json["userId"],
          accessToken: json["accessToken"],
          refreshToken: json["refreshToken"],
          accessTokenExpired: json["accessTokenExpired"],
          refreshTokenExpired: json["refreshTokenExpired"],
          expireIn: json["expireIn"],
          requestId: json["requestId"],
          loginPlatforms: json['loginPlatforms'] == null
              ? null
              : (fromJson == null ? json['loginPlatforms'] : fromJson(json['loginPlatforms'])));

  Map<String, dynamic> toJson() => {
        "platform": platform,
        "platformId": platformId,
        "platformName": platformName,
        "callingCode": callingCode,
        "userId": userId,
        "accessToken": accessToken,
        "refreshToken": refreshToken,
        "accessTokenExpired": accessTokenExpired,
        "refreshTokenExpired": refreshTokenExpired,
        "expireIn": expireIn,
        "requestId": requestId,
        "loginPlatforms": loginPlatforms,
      };
}

class PlatformResponseEntity {
  final String? platform;
  final String? platformId;
  final String? platformName;

  PlatformResponseEntity({this.platform, this.platformId, this.platformName});

  factory PlatformResponseEntity.fromJson(Map<String, dynamic> json) => PlatformResponseEntity(
      platform: json["platform"], platformId: json["platformId"], platformName: json["platformName"]);

  Map<String, dynamic> toJson() => {"platform": platform, "platformId": platformId, "platformName": platformName};
}

// 踢出设备
class AuthSmsRemoveDeviceRequestEntity {
  final String platform;
  final String platformId;
  final String platformName;
  final String requestId;

  AuthSmsRemoveDeviceRequestEntity(
      {required this.platform, required this.platformId, required this.platformName, required this.requestId});

  Map<String, dynamic> toJson() =>
      {"platform": platform, "platformId": platformId, "platformName": platformName, "requestId": requestId};
}

// 刷新AccessToken
class AuthRefreshTokenRequestEntity {
  final String platform;
  final String platformId;
  final String platformName;
  final String refreshToken;

  AuthRefreshTokenRequestEntity(
      {required this.platform, required this.platformId, required this.platformName, required this.refreshToken});

  Map<String, dynamic> toJson() =>
      {"platform": platform, "platformId": platformId, "platformName": platformName, "refreshToken": refreshToken};
}

// 退出登录
class AuthLogoutRequestEntity {
  final String platform;
  final String platformId;
  final String platformName;
  final String refreshToken;

  AuthLogoutRequestEntity({
    required this.platform,
    required this.platformName,
    required this.platformId,
    required this.refreshToken,
  });

  Map<String, dynamic> toJson() => {
        "platform": platform,
        "platformId": platformId,
        "platformName": platformName,
        "refreshToken": refreshToken,
      };
}
