import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:wise_http/src/auth_interceptor.dart';
import 'package:wise_http/src/base_response.dart';
/*
  * http 操作类
  *
  * 手册
  * https://github.com/flutterchina/dio/blob/master/README-ZH.md
  *
*/

class WiseHttp {
  static WiseHttp? _instance;
  Dio? _dio;
  final List<Interceptor> _customInterceptors = <Interceptor>[];
  final BaseOptions _options = BaseOptions(
    connectTimeout: const Duration(seconds: 15), // 连接服务器超时时间。
    sendTimeout: const Duration(seconds: 30), // 请求体发送超时时间。
    receiveTimeout: const Duration(seconds: 30), // 响应流前后两次接收数据的间隔。
    headers: {},
    contentType: 'application/json; charset=utf-8',
    responseType: ResponseType.json,
  );

  factory WiseHttp({String? baseUrl}) {
    if (_instance == null) {
      _instance = WiseHttp._internal(baseUrl: baseUrl);
    } else if (baseUrl != null) {
      // 如果实例已存在但需要更新baseUrl
      _instance!._updateBaseUrl(baseUrl);
    }
    return _instance!;
  }

  WiseHttp._internal({String? baseUrl}) {
    // 在创建Dio之前设置baseUrl
    if (baseUrl != null) {
      _updateBaseUrl(baseUrl);
    }
    _dio = _createDio();
  }

  /*
  * 发起请求
  */
  Future<T> request<T>(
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
    var response = await _dio?.request(
      path,
      data: data,
      queryParameters: parameters,
      options: requestOptions,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    if (![HttpStatus.ok, HttpStatus.created]
        .contains(response?.statusCode ?? 0)) {
      throw Exception('网络错误，请检查网络连接后重试！');
    }

    final respData = response?.data;
    if (respData != null && (respData is Map)) {
      if (respData.containsKey('code')) {
        final respCode = respData['code'];
        if (![HttpStatus.ok, HttpStatus.created].contains(respCode)) {
          // 非2xx
          final msg = respData.containsKey('message')
              ? respData['message']
              : '请求失败，请稍后重试';
          throw FormatException('', BaseResponse(respCode, msg));
        }
      }
    }
    return response?.data;
  }

  Future<Response<T>> fetch<T>(RequestOptions requestOptions) async {
    return await _dio!.fetch<T>(requestOptions);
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
    return _dio!.download(
      urlPath,
      savePath,
      onReceiveProgress: onReceiveProgress,
      cancelToken: cancelToken,
      data: data,
      options: options,
    );
  }

  // 添加拦截器
  void addInterceptor(Interceptor interceptor) {
    if (!_customInterceptors.contains(interceptor)) {
      _customInterceptors.add(interceptor);
    }
    _bindInterceptor(interceptor);
    if (!_dio!.interceptors.contains(interceptor)) {
      _dio!.interceptors.add(interceptor);
    }
  }

  void _bindInterceptor(Interceptor interceptor) {
    // 认证相关拦截器需要绑定主 Dio，才能在刷新 token / 401 重放时
    // 尽量复用当前请求链路的网络层配置。
    if (interceptor is AuthInterceptor) {
      interceptor.bindDio(_dio!);
    } else if (interceptor is RetryCurrentInterceptor) {
      interceptor.bindDio(_dio!);
    }
  }

  /// 设置URL
  void _updateBaseUrl(String baseUrl) {
    _options.baseUrl = baseUrl;
    _dio?.options.baseUrl = baseUrl;
  }

  Dio _createDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: _options.baseUrl,
        connectTimeout: _options.connectTimeout,
        sendTimeout: _options.sendTimeout,
        receiveTimeout: _options.receiveTimeout,
        headers: Map<String, dynamic>.from(_options.headers),
        contentType: _options.contentType,
        responseType: _options.responseType,
      ),
    );
    _dio = dio;
    _installBaseInterceptors();
    for (final interceptor in _customInterceptors) {
      _bindInterceptor(interceptor);
      dio.interceptors.add(interceptor);
    }
    return dio;
  }

  // 安装内置拦截器（目前只有 RetryInterceptor）
  void _installBaseInterceptors() {
    _dio!.interceptors.add(RetryInterceptor(
      dio: _dio!,
      logPrint: print,
      retryDelays: [
        const Duration(milliseconds: 1),
        const Duration(seconds: 3),
        const Duration(seconds: 10),
      ],
      retryEvaluator: (error, attempt) {
        if (error.type == DioExceptionType.cancel ||
            error.type == DioExceptionType.badCertificate) {
          return false;
        }

        final statusCode = error.response?.statusCode;
        if (statusCode != null) {
          return statusCode == HttpStatus.requestTimeout ||
              statusCode == HttpStatus.tooManyRequests ||
              statusCode == HttpStatus.badGateway ||
              statusCode == HttpStatus.serviceUnavailable ||
              statusCode == HttpStatus.gatewayTimeout;
        }

        return error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.sendTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.connectionError;
      },
    ));
  }

  /// 完全重置
  /// 用新的 Dio 替换旧实例，主动丢弃可能已经损坏的连接池。
  void reset() {
    final oldDio = _dio;
    final customInterceptors = List<Interceptor>.from(_customInterceptors);

    for (final interceptor in customInterceptors) {
      if (interceptor is AuthInterceptor) {
        interceptor.resetState();
      } else if (interceptor is RetryCurrentInterceptor) {
        interceptor.resetState();
      }
    }

    // 先重建拦截器列表，再让 _createDio() 统一挂载到新的 Dio 上。
    _customInterceptors.clear();
    _customInterceptors.addAll(customInterceptors);
    _dio = _createDio();

    // 关闭旧 Dio，避免旧连接继续占用资源。
    try {
      oldDio?.close(force: true);
    } catch (_) {}
  }

  
}
