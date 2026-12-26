import 'dart:convert';

import 'package:crypto/crypto.dart';

class AlgorithmsUtils {
  static String hmacSha256(String secretKey, String content) {
    var key = utf8.encode(secretKey);
    var bytes = utf8.encode(content);

    final hmacSha256 = Hmac(sha256, key); // HMAC-SHA256
    Digest digest = hmacSha256.convert(bytes);

    return base64.encode(digest.bytes);
  }
}
