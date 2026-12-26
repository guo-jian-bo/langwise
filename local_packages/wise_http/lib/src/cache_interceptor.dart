import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';

class CacheInterceptor extends DioCacheInterceptor {
  CacheInterceptor({
    Duration? maxStale,
  }) : super(
          options: CacheOptions(
            store: MemCacheStore(), // 内部使用内存存储
            policy: CachePolicy.request, // 默认策略
            maxStale: maxStale ?? const Duration(days: 7), // 最大缓存过期时间
            // 如果服务器返回 401（未授权） 或 403（禁止访问），不会尝试使用缓存。
            hitCacheOnErrorCodes: [401, 403],
          ),
        );

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // print('---😆😆缓存拦截器onRequest, data:${options.data}😆😁---');
    // 检查是否启用缓存
    if (options.extra['require-cache'] == 'true') {
      // 启用缓存时调用父类逻辑
      return super.onRequest(options, handler);
    }
    // 跳过缓存逻辑，继续请求
    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // print('---😆😆缓存拦截器,onResponse, data:${response.data}, statusCode: ${response.statusCode}😆😁---');
    // 检查是否启用缓存
    if (response.requestOptions.extra['require-cache'] == 'true') {
      // 启用缓存时，调用父类逻辑进行缓存处理
      super.onResponse(response, handler);
    } else {
      // 不启用缓存时，直接传递响应
      handler.next(response);
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // print('---😆😆缓存拦截器, response0:${err.response?.data}😆😁---');
    // 检查是否启用缓存
    if (err.requestOptions.extra['require-cache'] == 'true') {
      // 启用缓存时，调用父类逻辑进行缓存处理
      super.onError(err, handler);
    } else {
      // 不启用缓存时，直接传递响应
      handler.next(err);
    }
  }
}
