class EvalType {
  // 评测的语音类型
  static const String TYPE_ZH = "zh-CHS";
  static const String TYPE_EN = "en";

  static const String HOST = "openapi.youdao.com";

  /// 流式
  static const String REAL_TIME_URL = "wss://$HOST/stream_capt?";

  ///普通评测
  static const String URL = "https://$HOST/iseapi";
}