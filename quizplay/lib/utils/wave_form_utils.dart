import 'dart:io';

import 'package:flutter/foundation.dart';

class WaveFormUtils {
  // 音频path波纹
  static Future<Uint8List?> loadDeviceFileAudioWaveform(String filePath) async {
    try {
      final File file = File(filePath);
      final Uint8List audioBytes = await file.readAsBytes();
      return audioBytes;
    } catch (e) {
      return null;
    }
  }

  // 网络音频波纹
  static Future<Uint8List?> loadRemoteAudioWaveform(String url) async {
    final HttpClient httpClient = HttpClient();
    try {
      final HttpClientRequest request = await httpClient.getUrl(Uri.parse(url));
      final HttpClientResponse response = await request.close();

      if (response.statusCode == 200) {
        return await consolidateHttpClientResponseBytes(response);
      } else {
        throw "Failed to load audio: ${response.statusCode}";
      }
    } catch (e) {
      rethrow;
    } finally {
      // 确保无论如何都关闭 httpClient
      httpClient.close();
    }
  }
}
