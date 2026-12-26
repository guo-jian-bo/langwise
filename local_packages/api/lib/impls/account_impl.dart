import 'package:api/api.dart';
import 'package:wise_http/wise_http.dart';

class AccountImpl implements AccountApi {
  // 资源token
  @override
  Future<ResponseEntity<ResourceResponseEntity>> token(
      {required String path, required RequestConfig config}) async {
    final rawHeader = config.headers ?? {};
    var response = await WiseHttp().request(path, Method.post,
        data: config.data,
        parameters: config.parameters,
        options: config.options,
        cancelToken: config.cancelToken,
        requireToken: config.requireToken,
        requireCache: config.requireCache,
        headers: rawHeader);
    return ResponseEntity<ResourceResponseEntity>.fromJson(response,
        fromJson: (json) => ResourceResponseEntity.fromJson(json));
  }
}
