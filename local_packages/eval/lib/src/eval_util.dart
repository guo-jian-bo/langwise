import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

class EvalUtil {
  /// 将文件转换为Base64
  static Future<String?> loadAsBase64(String filename) async {
    try {
      // 读取文件内容
      final file = File(filename);
      List<int> data = await file.readAsBytes(); // 读取为字节数组
      debugPrint("读取到字节数组：${data.length}");
      // 将字节数组编码为Base64字符串
      return base64Encode(data);
    } catch (e) {
      debugPrint("Error reading file: $e");
      return null;
    }
  }

  static String? truncate(String? q) {
    if (q == null) {
      return null;
    }

    int len = q.length;

    if (len <= 20) {
      return q;
    } else {
      return q.substring(0, 10) + len.toString() + q.substring(len - 10, len);
    }
  }

  static String getDigest(String? input) {
    if (input == null) {
      return "";
    }

    // 将字符串转换为 UTF-8 字节
    var bytes = const Utf8Encoder().convert(input);

    // 计算 SHA-256 哈希
    var digest = sha256.convert(bytes);

    // 返回十六进制字符串
    return digest.toString().toUpperCase();
  }

  /// pcm转wav
  static Future<void> pcmToWav(String pcmPath, {required String wavPath, int tSampleRate = 16000}) async {
    // tSampleRate采样率需要跟录音的一致. 有道语音评测默认16000
    assert(pcmPath.isNotEmpty, 'pcmFilePath cannot be empty.');

    try {
      if (!File(pcmPath).existsSync()) {
        return;
      }

      var file = File(wavPath);
      if (!file.existsSync()) {
        file.create(recursive: true);
      }

      debugPrint('开始放大音量并转wav格式，开始时间：${DateTime.now()}');

      /// 放大播放音量
      await convertPcmToWav(File(pcmPath).readAsBytesSync(), wavPath, tSampleRate, 1, 2.5);
      debugPrint('转wav格式完成，结束时间：${DateTime.now()}');
    } catch (e) {
      debugPrint('pcm转wav失败 $e');
      rethrow;
    }
  }

  static Future<File> convertPcmToWav(
      Uint8List pcmData, String outputFilePath, int sampleRate, int channels, double volumeMultiplier) async {
    int byteRate = sampleRate * channels * 2; // 2 bytes per sample (16-bit PCM)
    int blockAlign = channels * 2; // 2 bytes per sample

    Uint8List amplifiedPcmData = amplifyPcm(pcmData, volumeMultiplier);

    // WAV header
    List<int> header = [
      // RIFF header
      0x52,
      0x49,
      0x46,
      0x46,
      // 'RIFF'
      ..._intToBytes(amplifiedPcmData.length + 36, 4),
      // File size - 8 bytes for 'RIFF' and size itself
      0x57,
      0x41,
      0x56,
      0x45,
      // 'WAVE'

      // fmt subchunk
      0x66,
      0x6d,
      0x74,
      0x20,
      // 'fmt '
      0x10,
      0x00,
      0x00,
      0x00,
      // Subchunk1 size (16 for PCM)
      0x01,
      0x00,
      // Audio format (1 for PCM)
      ..._intToBytes(channels, 2),
      // Number of channels
      ..._intToBytes(sampleRate, 4),
      // Sample rate
      ..._intToBytes(byteRate, 4),
      // Byte rate
      ..._intToBytes(blockAlign, 2),
      // Block align
      0x10,
      0x00,
      // Bits per sample (16 bits)

      // data subchunk
      0x64,
      0x61,
      0x74,
      0x61,
      // 'data'
      ..._intToBytes(amplifiedPcmData.length, 4),
      // Subchunk2 size (number of bytes of PCM data)
    ];

    // Combine header and PCM data
    Uint8List wavData = Uint8List.fromList(header + amplifiedPcmData);

    // Write the WAV file
    final outputFile = File(outputFilePath);
    return await outputFile.writeAsBytes(wavData);
  }

  static Uint8List amplifyPcm(Uint8List pcmData, double multiplier) {
    ByteData byteData = ByteData.sublistView(pcmData);
    for (int i = 0; i < pcmData.length; i += 2) {
      int sample = byteData.getInt16(i, Endian.little);
      sample = (sample * multiplier).clamp(-32768, 32767).toInt(); // Clamp to avoid overflow
      byteData.setInt16(i, sample, Endian.little);
    }
    return pcmData;
  }

  static List<int> _intToBytes(int value, int length) {
    List<int> result = [];
    for (int i = 0; i < length; i++) {
      result.add(value & 0xFF);
      value = value >> 8;
    }
    return result;
  }
}
