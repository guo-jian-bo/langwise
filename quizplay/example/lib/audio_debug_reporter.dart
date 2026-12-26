import 'dart:convert';
import 'dart:io';

class AudioDebugReporter {
  static const bool _enabled = false;
  static const String _serverUrl = 'http://192.168.58.247:7778/event';
  static const String _sessionId = 'android-audio-stall';

  static Future<void> report({
    required String hypothesisId,
    required String location,
    required String msg,
    Map<String, dynamic>? data,
    String runId = 'pre-fix',
    String? traceId,
  }) async {
    if (!_enabled) return;
    // #region debug-point A:report-event
    try {
      final HttpClient client = HttpClient()..connectionTimeout = const Duration(milliseconds: 250);
      final HttpClientRequest request = await client.postUrl(Uri.parse(_serverUrl));
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.add(utf8.encode(jsonEncode({
        'sessionId': _sessionId,
        'runId': runId,
        'hypothesisId': hypothesisId,
        'location': location,
        'msg': '[DEBUG] $msg',
        'data': data ?? <String, dynamic>{},
        'traceId': traceId,
        'ts': DateTime.now().millisecondsSinceEpoch,
      })));
      await request.close().timeout(const Duration(milliseconds: 250));
      client.close(force: true);
    } catch (_) {}
    // #endregion
  }

  static String traceId(String prefix) {
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}';
  }
}
