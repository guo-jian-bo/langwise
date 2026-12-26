import 'package:api/api.dart';
import 'package:wise_http/wise_http.dart';

class KnowledgeImpl implements KnowledgeApi {
  // 题库
  @override
  Future<
      ResponseEntity<
          KnowledgeResponseEntity<
              ExercisesResponseEntity<StemsResponseEntity, OptionsResponseEntity, ConfigResponseEntity>>>> list(
      {required String path, required RequestConfig config}) async {
    final rawHeader = config.headers ?? {};
    var response = await WiseHttp().request(path, Method.get,
        data: config.data,
        parameters: config.parameters,
        options: config.options,
        cancelToken: config.cancelToken,
        requireToken: config.requireToken,
        requireCache: config.requireCache,
        headers: rawHeader);
    return ResponseEntity<
            KnowledgeResponseEntity<
                ExercisesResponseEntity<StemsResponseEntity, OptionsResponseEntity,
                    ConfigResponseEntity>>>.fromJson(response,
        fromJson: (json) => KnowledgeResponseEntity<
                ExercisesResponseEntity<StemsResponseEntity, OptionsResponseEntity, ConfigResponseEntity>>.fromJson(
            json,
            fromJson: (json) =>
                ExercisesResponseEntity<StemsResponseEntity, OptionsResponseEntity, ConfigResponseEntity>.fromJson(
                    json,
                    fromJsonStems: (json) => StemsResponseEntity.fromJson(json),
                    fromJsonOptions: (json) => OptionsResponseEntity.fromJson(json),
                    fromJsonConfig: (json) => ConfigResponseEntity.fromJson(json))));
  }
}
