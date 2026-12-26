import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
/*
  * http 操作类
  *
  * 手册
  * https://github.com/flutterchina/dio/blob/master/README-ZH.md
  *
*/

class AssistHttp {
  static final AssistHttp _instance = AssistHttp._internal();

  factory AssistHttp() {
    return _instance;
  }

  late final Dio _dio;

  AssistHttp._internal() {
    _dio = Dio(BaseOptions(
      //连接服务器超时时间，单位是毫秒.
      connectTimeout: const Duration(milliseconds: 60000),
      // 响应流上前后两次接受到数据的间隔，单位为毫秒。
      receiveTimeout: const Duration(milliseconds: 60000),
      // Http请求头.
      headers: {},
      /// 请求的Content-Type，默认值是"application/json; charset=utf-8".
      /// 如果您想以"application/x-www-form-urlencoded"格式编码请求数据,
      /// 可以设置此选项为 `Headers.formUrlEncodedContentType`,  这样[Dio]
      /// 就会自动编码请求体.
      contentType: 'application/json; charset=utf-8',
      /// [responseType] 表示期望以那种格式(方式)接受响应数据。
      /// 目前 [ResponseType] 接受三种类型 `JSON`, `STREAM`, `PLAIN`.
      ///
      /// 默认值是 `JSON`, 当响应头中content-type为"application/json"时，dio 会自动将响应内容转化为json对象。
      /// 如果想以二进制方式接受响应数据，如下载一个二进制文件，那么可以使用 `STREAM`.
      ///
      /// 如果想以文本(字符串)格式接收响应数据，请使用 `PLAIN`.
      responseType: ResponseType.json,
    ));
    if (kDebugMode) {
      // Debug包开启请求日志
      _dio.interceptors.add(LogInterceptor(
        requestBody: true,
        requestHeader: true,
        responseHeader: true,
        responseBody: true,
      ));
    }
  }

  /*
  * 发起请求
  */
  Future<Response> request<T>(
    String path,
    String method, {
    Object? data,
    Map<String, dynamic>? parameters,
    Options? options,
    CancelToken? cancelToken,
    bool requireToken = false,
    bool requireCache = false,
    Map<String, dynamic>? headers,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    /// 重新构建Options, 框架内部会compose
    var requestOptions = options ?? Options();
    requestOptions.method = method;
    requestOptions.headers ??= {};
    requestOptions.extra = {
      'require-token': requireToken ? 'true' : 'false',
      'require-cache': requireCache ? 'true' : 'false'
    };
    if (headers != null) {
      requestOptions.headers!.addAll(headers);
    }

    return await _dio.request(
      path,
      data: data,
      queryParameters: parameters,
      options: requestOptions,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );
  }

  /// 下载文件到本地, 默认GET请求.
  /// [urlPath]: 文件url.
  /// [savePath]: 本地地址.
  /// [onProgress]: 下载进度.
  Future<Response> download(
    String urlPath,
    savePath, {
    ProgressCallback? onReceiveProgress,
    CancelToken? cancelToken,
    data,
    Options? options,
  }) {
    return _dio.download(
      urlPath,
      savePath,
      onReceiveProgress: onReceiveProgress,
      cancelToken: cancelToken,
      data: data,
      options: options,
    );
  }
}
