import 'package:api/entities/entities.dart';

abstract class AccountApi {
  // token
  Future<ResponseEntity<ResourceResponseEntity>> token({required String path, required RequestConfig config});
}
