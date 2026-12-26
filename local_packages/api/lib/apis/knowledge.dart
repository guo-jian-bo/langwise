import 'package:api/entities/entities.dart';

abstract class KnowledgeApi {
  // 题库
  Future<
      ResponseEntity<
          KnowledgeResponseEntity<
              ExercisesResponseEntity<StemsResponseEntity, OptionsResponseEntity, ConfigResponseEntity>>>> list(
      {required String path, required RequestConfig config});
}
