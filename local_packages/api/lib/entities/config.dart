import 'package:wise_http/wise_http.dart';

class RequestConfig {
  final String method; // "GET" 或 "POST"
  final Object? data; // POST 请求的数据
  final Map<String, dynamic>? parameters; // GET 请求的参数
  final Options? options;
  final CancelToken? cancelToken;
  final bool requireToken; // 是否需要 Token
  final bool requireCache; // 是否需要缓存
  final Map<String, dynamic>? headers; // 自定义 headers
  final String appId; // appId, 全局唯一
  final String appSecret; // appSecret, 全局唯一

  RequestConfig({
    this.method = 'GET',
    this.data,
    this.parameters,
    this.options,
    this.cancelToken,
    this.requireToken = false,
    this.requireCache = false,
    Map<String, dynamic>? headers,
    this.appId = '202411180918',
    this.appSecret = 'VXkRkk8KFVh2n4UW18xSOtVY4BgZ0tww',
  }) : headers = _mergeDefaultHeaders(headers, appId, appSecret);

  /// 合并默认的 `appId` 和 `appSecret` 到 headers
  static Map<String, dynamic> _mergeDefaultHeaders(
      Map<String, dynamic>? customHeaders, String appId, String appSecret) {
    final defaultHeaders = {'APP-ID': appId};
    return {...defaultHeaders, if (customHeaders != null) ...customHeaders};
  }
}
