import 'dart:async';
import 'dart:core';

import 'package:dio/dio.dart';

import 'method.dart';

typedef FetchAccessTokenCallback = String Function();
typedef FetchHeaderCallback = Future<Map<String, dynamic>> Function();
typedef AuthErrorCallback = void Function(DioException err);
typedef AuthSucceedCallback = void Function(dynamic);

/// 在请求上下文里存放刷新后 accessToken 的 key。
const String _accessTokenExtraKey = 'accessToken';

/// 标记当前 401 错误已经进入“待重试”状态，供重试拦截器识别。
const String _authRetryPendingExtraKey = '_wise_http_auth_retry_pending';

/// 标记当前请求已经完成过一次 401 重试，避免循环刷新/循环重放。
const String _authRetryAttemptedExtraKey = '_wise_http_auth_retry_attempted';

/// 401 等待队列上限，避免刷新接口异常时无限堆积请求。
const int _maxPendingAuthRequests = 100;

/// 刷新 token 请求体。
class RefreshRequest {
  /// 终端平台类型。
  final String platform;

  /// 终端平台名称。
  final String platformName;

  /// 终端平台唯一标识。
  final String platformId;

  /// 刷新 token 所需的 refreshToken。
  final String refreshToken;

  const RefreshRequest({
    required this.platform,
    required this.platformName,
    required this.platformId,
    required this.refreshToken,
  });

  /// 转成接口需要的 json 结构。
  Map<String, dynamic> toJson() => {
        'platform': platform,
        'platformName': platformName,
        'platformId': platformId,
        'refreshToken': refreshToken,
      };
}

/// 认证拦截器配置。
class AuthConfig {
  /// 刷新 token 接口地址。
  final String refreshUrl;

  /// 刷新 token 请求体。
  final RefreshRequest request;

  /// 业务侧额外透传给刷新接口的 header。
  final Map<String, dynamic>? header;

  /// 获取当前 accessToken 的回调。
  final FetchAccessTokenCallback onFetchAccessToken;

  /// 获取动态 header 的回调。
  final FetchHeaderCallback onFetchHeader;

  /// 刷新成功后的通知回调。
  final AuthSucceedCallback? onAuthSucceed;

  /// 刷新失败后的通知回调。
  final AuthErrorCallback? onAuthError;

  const AuthConfig({
    required this.refreshUrl,
    required this.request,
    this.header,
    required this.onFetchAccessToken,
    required this.onFetchHeader,
    this.onAuthSucceed,
    this.onAuthError,
  });
}

/// 负责给请求加 token，并在 401 时串行刷新 token。
class AuthInterceptor extends QueuedInterceptorsWrapper {
  /// 业务传入的认证配置。
  final AuthConfig config;

  /// 绑定主请求使用的 Dio，保证刷新 token 时尽量继承原网络配置。
  Dio? _boundDio;

  AuthInterceptor({
    required this.config,
  });

  /// 保存外部主 Dio，供刷新 token 时复用 adapter / transformer。
  void bindDio(Dio dio) {
    _boundDio = dio;
  }

  /// 在网络层重置时清空等待中的鉴权状态，避免旧请求继续干扰新连接。
  void resetState() {
    if (_refreshCompleter != null && !_refreshCompleter!.isCompleted) {
      _refreshCompleter!.completeError(StateError('WiseHttp reset'));
    }
    _refreshCompleter = null;
    _requestQueue.clear();
    _boundDio = null;
  }

  /// 存储等待刷新完成后再继续处理的 401 请求。
  final List<({DioException err, ErrorInterceptorHandler handler})>
      _requestQueue = <({DioException err, ErrorInterceptorHandler handler})>[];

  /// 当前是否已经有一个刷新 token 的任务在执行。
  Completer<RefreshResult?>? _refreshCompleter;

  /// 判断当前请求是否已经做过一次认证重试，避免死循环。
  bool _hasRetried(RequestOptions options) =>
      options.extra[_authRetryAttemptedExtraKey] == true;

  /// 将 401 失败请求放入等待队列。
  ///
  /// 当队列超过阈值时直接失败，避免刷新接口异常时请求无限堆积。
  bool _enqueueFailedRequest(
    DioException err,
    ErrorInterceptorHandler handler,
  ) {
    // 队列已满时直接拒绝，避免内存上涨和大量请求堆积。
    if (_requestQueue.length >= _maxPendingAuthRequests) {
      handler.reject(
        err.copyWith(
          message:
              'Too many pending auth requests, skip token refresh retry.',
        ),
      );
      return false;
    }
    _requestQueue.add((err: err, handler: handler));
    return true;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // 显式标记不需要 token 的请求直接放行。
    if (options.extra['require-token'] == 'false') {
      return handler.next(options);
    }

    // 为所有需要鉴权的请求补充 Authorization。
    final token = config.onFetchAccessToken.call();
    options.headers.addAll({'Authorization': 'Bearer $token'});
    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // 响应不做额外处理，直接透传。
    return handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // 没有响应对象通常是网络层错误，这里不参与 token 刷新，继续向下传递。
    if (err.response == null) {
      return handler.next(err);
    }

    if (err.response?.statusCode == 401) {
      // 已经重试过一次仍然 401，就不要再次刷新了，避免死循环。
      if (_hasRetried(err.requestOptions)) {
        return handler.next(err);
      }

      // 先入队，后续等刷新结果统一处理。
      if (!_enqueueFailedRequest(err, handler)) {
        return;
      }

      try {
        // 同一时刻只允许一个刷新任务执行，其他请求等待同一个 future。
        final RefreshResult? result = await _refreshTokenOnce(err);
        if (result?.accessToken != null) {
          // 刷新成功，批量恢复队列中的 401 请求。
          _processRequestQueue(newAccessToken: result!.accessToken);
        } else {
          throw StateError('Token refresh failed');
        }
      } catch (_) {
        // 刷新失败，统一让等待中的请求失败返回。
        _processRequestQueue(errorMessage: 'Token refresh failed');
      }
      return;
    }

    // 非 401 错误不做认证层处理。
    return handler.next(err);
  }

  /// 串行刷新 token。
  ///
  /// 如果已经有刷新任务在执行，后续请求直接等待同一个 future。
  Future<RefreshResult?> _refreshTokenOnce(DioException err) async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    RefreshResult? result;
    _refreshCompleter = Completer<RefreshResult?>();
    try {
      result = await _refreshToken(err);
      if (result?.accessToken != null) {
        // 刷新成功后通知业务侧持久化新的 token。
        config.onAuthSucceed?.call(result!.response);
        _refreshCompleter!.complete(result);
      } else {
        throw StateError('Token refresh failed');
      }
    } catch (e) {
      result = null;
      // 刷新失败后回调业务侧，比如触发退出登录。
      config.onAuthError?.call(err);
      _refreshCompleter!.completeError(e);
    } finally {
      // 本轮刷新结束后清空 completer，下次 401 才会重新发起刷新。
      _refreshCompleter = null;
    }

    return result;
  }

  /// 调用刷新 token 接口。
  ///
  /// 这里会尽量继承原请求所在 Dio 的网络层配置，避免刷新链路与主链路行为不一致。
  Future<RefreshResult?> _refreshToken(DioException err) async {
    try {
      final tokenDio = _createDerivedDio(
        err.requestOptions,
        sourceDio: _boundDio,
      );
      final Map<String, dynamic> rawHeader =
          Map<String, dynamic>.from(err.requestOptions.headers);

      // 先继承原请求 header，再叠加业务侧配置 header。
      if (config.header != null) {
        rawHeader.addAll(config.header!);
      }

      // 动态 header 最后追加，便于覆盖前面的同名字段。
      final hd = await config.onFetchHeader();
      if (hd.isNotEmpty) {
        rawHeader.addAll(hd);
      }

      final response = await tokenDio.fetch(
        RequestOptions(
          baseUrl: err.requestOptions.baseUrl,
          path: config.refreshUrl,
          method: Method.post,
          data: config.request.toJson(),
          headers: rawHeader,
        ),
      );

      // 刷新接口必须返回 2xx，其他状态都按失败处理。
      if (response.statusCode == null || response.statusCode! ~/ 100 != 2) {
        throw DioException(requestOptions: response.requestOptions);
      }

      String? accessToken;
      final responseData = response.data;

      // 兼容现有返回结构：从 data.accessToken 中提取新 token。
      if (responseData is Map && responseData['data'] is Map) {
        final dynamic newData = responseData['data'];
        if (newData is Map &&
            newData.containsKey('accessToken') &&
            newData['accessToken'] != null) {
          accessToken = newData['accessToken'].toString();
        }
      }

      return RefreshResult(accessToken: accessToken, response: response.data);
    } on DioException {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  /// 统一处理等待队列中的 401 请求。
  ///
  /// 刷新成功时给每个请求补上新 token 和重试标记；
  /// 刷新失败时统一 reject，保持现有调用方的异常接收方式不变。
  void _processRequestQueue({String? newAccessToken, String? errorMessage}) {
    final List<({DioException err, ErrorInterceptorHandler handler})> oldState =
        [..._requestQueue];
    _requestQueue.clear();

    if (newAccessToken != null) {
      for (final ({DioException err, ErrorInterceptorHandler handler}) element
          in oldState) {
        // 只补充认证重试相关字段，不覆盖原 extra，保留业务上下文。
        final extra = Map<String, dynamic>.from(element.err.requestOptions.extra);
        extra[_accessTokenExtraKey] = newAccessToken;
        extra[_authRetryPendingExtraKey] = true;
        element.err.requestOptions.extra = extra;
        element.handler.next(element.err);
      }
      return;
    }

    for (final ({DioException err, ErrorInterceptorHandler handler}) element
        in oldState) {
      element.handler.reject(
        element.err.copyWith(
          message: errorMessage ?? 'Token refresh failed',
        ),
      );
    }
  }
}

/// 负责把已经刷新成功的 401 请求重新发起一次。
class RetryCurrentInterceptor extends QueuedInterceptorsWrapper {
  /// 绑定主请求使用的 Dio，尽量复用原网络层配置。
  Dio? _boundDio;

  RetryCurrentInterceptor();

  /// 保存外部主 Dio，供重放请求时复用 adapter / transformer。
  void bindDio(Dio dio) {
    _boundDio = dio;
  }

  /// 在网络层重置时清理旧 Dio 绑定，确保后续重放使用新实例。
  void resetState() {
    _boundDio = null;
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // 只有“认证刷新成功后待重试”的 401 才会进入这里重放。
    if (err.response != null &&
        err.response!.statusCode == 401 &&
        err.requestOptions.extra[_authRetryPendingExtraKey] == true &&
        err.requestOptions.extra[_accessTokenExtraKey] != null) {
      final retryDio = _createDerivedDio(
        err.requestOptions,
        sourceDio: _boundDio,
      );

      // 重放前更新请求状态，避免再次进入刷新流程。
      final extra = Map<String, dynamic>.from(err.requestOptions.extra);
      extra[_authRetryPendingExtraKey] = false;
      extra[_authRetryAttemptedExtraKey] = true;
      err.requestOptions.extra = extra;

      // 使用新的 accessToken 覆盖旧的 Authorization。
      err.requestOptions.headers['Authorization'] =
          'Bearer ${err.requestOptions.extra[_accessTokenExtraKey]}';

      // 直接重放原始请求，成功则 resolve，失败则继续按错误链路返回。
      await retryDio
          .fetch(err.requestOptions)
          .then((response) => handler.resolve(response))
          .catchError((Object retryErr) {
        if (retryErr is DioException) {
          handler.reject(retryErr);
          return;
        }
        handler.reject(
          err.copyWith(
            error: retryErr,
            message: retryErr.toString(),
          ),
        );
      });
      return;
    }

    handler.next(err);
  }
}

/// 刷新 token 的结果对象。
class RefreshResult {
  /// 新的 accessToken。
  final String? accessToken;

  /// 刷新接口原始响应体，透传给业务回调。
  final Map<String, dynamic>? response;

  RefreshResult({this.accessToken, this.response});
}

/// 基于原请求配置派生一个新的 Dio。
///
/// 这样做的目的是让“刷新 token / 重放原请求”尽量继承原始网络配置，
/// 减少和主请求链路之间的行为差异。
Dio _createDerivedDio(
  RequestOptions requestOptions, {
  Dio? sourceDio,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: requestOptions.baseUrl,
      method: requestOptions.method,
      connectTimeout: requestOptions.connectTimeout,
      sendTimeout: requestOptions.sendTimeout,
      receiveTimeout: requestOptions.receiveTimeout,
      headers: Map<String, dynamic>.from(requestOptions.headers),
      extra: Map<String, dynamic>.from(requestOptions.extra),
      queryParameters: Map<String, dynamic>.from(requestOptions.queryParameters),
      contentType: requestOptions.contentType,
      responseType: requestOptions.responseType,
      followRedirects: requestOptions.followRedirects,
      receiveDataWhenStatusError: requestOptions.receiveDataWhenStatusError,
      validateStatus: requestOptions.validateStatus,
      persistentConnection: requestOptions.persistentConnection,
      maxRedirects: requestOptions.maxRedirects,
      listFormat: requestOptions.listFormat,
    ),
  );

  // 如果外部主 Dio 可用，则复用其 transformer，避免把旧连接池状态带到新请求里。
  if (sourceDio != null) {
    dio.transformer = sourceDio.transformer;
  }
  return dio;
}
