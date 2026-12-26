


import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quiz_play/utils/asset_audio_utils.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:record/record.dart';

import 'permission_utils.dart';

class RecordingServerData{
  String pcmPath = "";
  String wavPath = "";
  int sampleRate = 16000;
  int numChannels = 1;

  RecordingServerData({
    required this.pcmPath,
    required this.wavPath,
    required this.sampleRate,
    required this.numChannels,
  });
}

/// 录音启动失败类型。
enum RecordingStartFailedType {
  /// 未开启麦克风权限。
  permissionDenied,

  /// 录音器被占用或平台抛出启动异常。
  startFailed,

  /// 其他未知异常。
  unknown,
}

/// 录音启动失败信息。
class RecordingStartFailedData {
  /// 失败类型。
  final RecordingStartFailedType type;

  /// 给用户看的提示文案。
  final String message;

  RecordingStartFailedData({
    required this.type,
    required this.message,
  });
}

/// 录音工具
class RecordingServerUtils{

  factory RecordingServerUtils() => _getInstance();

  static RecordingServerUtils get instance => _getInstance();

  static RecordingServerUtils? _instance;

  static RecordingServerUtils _getInstance() {
    _instance ??= RecordingServerUtils._internal();
    return _instance!;
  }

  RecordingServerUtils._internal(){
    try {
      _audioRecorder = AudioRecorder();
      _listenRecord();
    } catch (e) {
      print('初始化录音器时出错: $e');
    }
  }

  AudioRecorder? _audioRecorder;
  Future<void> _opQueue = Future<void>.value();
  bool _disposed = false;
  bool _isRecording = false;
  int _recordSession = 0;

  /// 录音文件路径
  String _pcmPath = "", _wavPath = "";

  int sampleRate = 16000;
  
  int numChannels = 1;

  Timer? timer;
  
  /// 录音结果
  StreamController<RecordingServerData> resultStreamController = StreamController<RecordingServerData>.broadcast();

  /// 录音音量大小订阅
  StreamSubscription<Amplitude>? _recordAmplitudeistener;
  /// 录音音量大小
  StreamController<double> waveAmplitudeStreamController = StreamController<double>.broadcast();

  /// 录音的音频数据流订阅
  StreamSubscription<Uint8List>? _recordAudioStreamSubscription;

  /// 录音文件流
  StreamController<Uint8List> recordFileStreamController = StreamController<Uint8List>.broadcast();

  /// 监听录音
  void _listenRecord(){
     /// 监听录音音量大小
    _recordAmplitudeistener?.cancel();
    _recordAmplitudeistener = _audioRecorder?.onAmplitudeChanged(const Duration(milliseconds: 500)).listen((event){
      waveAmplitudeStreamController.add(event.current);
    });
   
  }

  double _streamGain = 1.8;
  double _limiterHeadroom = 0.97;
  bool _enableStreamGain = true;

  void setStreamGain(double gain, {double limiterHeadroom = 0.97, bool enable = true}) {
    _streamGain = gain;
    _limiterHeadroom = limiterHeadroom;
    _enableStreamGain = enable;
  }

  /// 放大音量
  Uint8List _applyGainAndLimiter(Uint8List data) {
    final out = Uint8List(data.length);
    final inBd = ByteData.view(data.buffer, data.offsetInBytes, data.lengthInBytes);
    final outBd = ByteData.view(out.buffer);
    final int maxVal = (32767 * _limiterHeadroom).floor();
    final int minVal = (-32768 * _limiterHeadroom).ceil();
  
    for (int i = 0; i < data.lengthInBytes; i += 2) {
      int sample = inBd.getInt16(i, Endian.little);
      double scaled = sample * _streamGain;
      int limited = scaled.round();
      if (limited > maxVal) limited = maxVal;
      if (limited < minVal) limited = minVal;
      outBd.setInt16(i, limited, Endian.little);
    }
    return out;
  }

 /// * 开启录音
  Future<void> startRecord({
    required BuildContext context,
    int timerSeconds = 10,
    void Function(String pcmPath, String wavPath, int sampleRate, int channels)? onStart,
    void Function(Uint8List data)? onData,
    void Function(RecordingStartFailedData data)? onFailed,
  }) async {
    if (!Platform.isWindows) {
      final bool isDemo = QuizPlayConfig.of(context).isDemo;

      if (QuizPlayConfig.of(context).isDemo) {
        return;
      }

      final bool isMicrophoneGranted =
          (await QuizPermissionUtils.microphone(context));
      print("---是否有麦克风权限isMicrophoneGranted: $isMicrophoneGranted---");
      if (!isMicrophoneGranted) {
        onFailed?.call(
          RecordingStartFailedData(
            type: RecordingStartFailedType.permissionDenied,
            message: "未开启麦克风权限，请先授权后再试",
          ),
        );
        return;
      }

      await AssetAudioUtils.playTap(isPlay: !isDemo);

      timer?.cancel();

      try {
        await stopARecord(isResult: false);

        final pcmFile = await _createFile();

        if (!await pcmFile.exists()) {
          throw Exception('无法创建录音文件');
        }

        int devSampleRate = _getRecommendedSampleRate();

        final config = RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: devSampleRate,
          numChannels: numChannels,
          streamBufferSize: 3200,
        );

        Stream<Uint8List>? stream = await _audioRecorder?.startStream(config);

        if (stream == null) throw Exception('无法创建录音流');

        _recordAudioStreamSubscription = stream.listen((data) {
          try {
            Uint8List processedData = data;
            if (Platform.isIOS && devSampleRate != sampleRate) {
              processedData = _resampleAudioData(data, devSampleRate, sampleRate);
            }
            if (_enableStreamGain) {
              processedData = _applyGainAndLimiter(processedData);
            }
            onData?.call(processedData);
            recordFileStreamController.add(processedData);
            pcmFile.writeAsBytesSync(processedData, mode: FileMode.append);
          } catch (e) {
            debugPrint('文件写入错误: $e');
          }
        });

        onStart?.call(_pcmPath, _wavPath, sampleRate, numChannels);

        timer = Timer.periodic(Duration(seconds: timerSeconds), (t) {
          t.cancel();
          stopARecord();
        });
      } on PlatformException catch (e) {
        print("录音异常e:$e");
        onFailed?.call(
          RecordingStartFailedData(
            type: RecordingStartFailedType.startFailed,
            message: '录音启动失败，请检查麦克风是否被占用',
          ),
        );
      } catch (e) {
        print("无法录音e:$e");
        onFailed?.call(
          RecordingStartFailedData(
            type: RecordingStartFailedType.unknown,
            message: '录音启动失败，请稍后重试',
          ),
        );
      }
      return;
    }

    return _runExclusive(() async {
      if (_disposed) return;
      final bool isDemo = QuizPlayConfig.of(context).isDemo;
      if (isDemo) return;

      final bool isMicrophoneGranted =
          (await QuizPermissionUtils.microphone(context));
      if (!isMicrophoneGranted) {
        onFailed?.call(
          RecordingStartFailedData(
            type: RecordingStartFailedType.permissionDenied,
            message: "未开启麦克风权限，请先授权后再试",
          ),
        );
        return;
      }

      await AssetAudioUtils.playTap(isPlay: !isDemo);

      timer?.cancel();

      final int session = ++_recordSession;
      try {
        await _stopInternal(isResult: false);

        if (_audioRecorder == null) {
          _audioRecorder = AudioRecorder();
          _listenRecord();
        }

        final pcmFile = await _createFile();
        if (!await pcmFile.exists()) {
          throw Exception('无法创建录音文件');
        }

        final int devSampleRate = _getRecommendedSampleRate();

        final config = RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: devSampleRate,
          numChannels: numChannels,
          streamBufferSize: 3200,
        );

        final Stream<Uint8List>? stream =
            await _audioRecorder?.startStream(config);
        if (stream == null) {
          throw Exception('无法创建录音流');
        }

        _isRecording = true;
        _recordAudioStreamSubscription = stream.listen((data) {
          if (_disposed || !_isRecording || session != _recordSession) return;
          try {
            Uint8List processedData = data;
            if (Platform.isIOS && devSampleRate != sampleRate) {
              processedData =
                  _resampleAudioData(data, devSampleRate, sampleRate);
            }
            if (_enableStreamGain) {
              processedData = _applyGainAndLimiter(processedData);
            }
            onData?.call(processedData);
            recordFileStreamController.add(processedData);
            pcmFile.writeAsBytesSync(processedData, mode: FileMode.append);
          } catch (e) {
            debugPrint('文件写入错误: $e');
          }
        });

        onStart?.call(_pcmPath, _wavPath, sampleRate, numChannels);

        timer = Timer.periodic(Duration(seconds: timerSeconds), (t) {
          t.cancel();
          stopARecord();
        });
      } on PlatformException catch (e) {
        _isRecording = false;
        debugPrint("录音异常e:$e");
        onFailed?.call(
          RecordingStartFailedData(
            type: RecordingStartFailedType.startFailed,
            message: '录音启动失败，请检查麦克风是否被占用',
          ),
        );
      } catch (e) {
        _isRecording = false;
        debugPrint("无法录音e:$e");
        onFailed?.call(
          RecordingStartFailedData(
            type: RecordingStartFailedType.unknown,
            message: '录音启动失败，请稍后重试',
          ),
        );
      }
    });
  }

  /// * 停止录音
  /// * [onResult] 录音结果回调
  /// * [isResult] 是否返回录音结果
  Future<String?> stopARecord({
    void Function(String pcmPath, String wavPath, int sampleRate, int channels)? onResult,
    bool isResult = true,
  }) async {
    if (!Platform.isWindows) {
      return _stopInternal(onResult: onResult, isResult: isResult);
    }
    return _runExclusive(() async {
      return _stopInternal(onResult: onResult, isResult: isResult);
    });
  }

  Future<String?> _stopInternal({
    void Function(String pcmPath, String wavPath, int sampleRate, int channels)? onResult,
    bool isResult = true,
  }) async {
    timer?.cancel();
    _isRecording = false;

    try {
      if (_audioRecorder == null) {
        print('录音器未初始化，无法停止录音');
        return null;
      }

      await _recordAudioStreamSubscription?.cancel();
      _recordAudioStreamSubscription = null;

      if (Platform.isIOS) {
        await Future.delayed(const Duration(milliseconds: 100));
      }

      String? res;
      try {
        res = await _audioRecorder?.stop();
      } catch (e) {
        print('停止录音时出错: $e');
      }

      if (res != null && res.isNotEmpty) {
        debugPrint("录音文件路径:$res");
      }

      if (Platform.isIOS) {
        await Future.delayed(const Duration(milliseconds: 100));
      }

      final bool shouldEmitResult;
      if (Platform.isWindows) {
        shouldEmitResult = isResult && _pcmPath.trim().isNotEmpty;
      } else {
        shouldEmitResult = isResult && (res == null || res.isEmpty);
      }

      if (shouldEmitResult) {
        onResult?.call(_pcmPath, _wavPath, sampleRate, numChannels);
        resultStreamController.add(
          RecordingServerData(
            pcmPath: _pcmPath,
            wavPath: _wavPath,
            sampleRate: sampleRate,
            numChannels: numChannels,
          ),
        );
      }
      return res ?? '';
    } catch (e) {
      print('停止录音时出错: $e');
      return null;
    }
  }

  int _getRecommendedSampleRate() {
    if (Platform.isIOS) {
      // iOS: 使用硬件支持的采样率，避免崩溃
      return 44100; // iOS 硬件通常支持44.1kHz
    } else {
      // Android: 可以直接使用16kHz
      return 16000;
    }
  }

  Future<File> _createFile() async {
    var tempDir = await getTemporaryDirectory();
    final String pcmPath = '${tempDir.path}/eval_audio.pcm';
    final String wavPath = '${tempDir.path}/eval_audio.wav';

    var outputPcmFile = File(pcmPath);
    try {
      if (await outputPcmFile.exists()) {
        await outputPcmFile.delete();
      }
    } catch (_) {}
    await outputPcmFile.create(recursive: true);

    final outputWavFile = File(wavPath);
    try {
      if (await outputWavFile.exists()) {
        await outputWavFile.delete();
      }
    } catch (_) {}
    _pcmPath = pcmPath;
    _wavPath = wavPath;
    debugPrint('_pcmPath ==> $_pcmPath');
    return outputPcmFile;
  }

  Future<T> _runExclusive<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _opQueue = _opQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    }).catchError((_) {});
    return completer.future;
  }

  /// 实时重采样音频数据
  /// [data] 原始音频数据
  /// [sourceSampleRate] 源采样率
  /// [targetSampleRate] 目标采样率
  Uint8List _resampleAudioData(Uint8List data, int sourceSampleRate, int targetSampleRate) {
    // 如果采样率相同，直接返回原始数据
    if (sourceSampleRate == targetSampleRate) {
      return data;
    }
    
    try {
      // 将字节数据转换为16位整数样本
      Int16List samples = Int16List(data.length ~/ 2);
      for (int i = 0; i < samples.length; i++) {
        samples[i] = data[i * 2] | (data[i * 2 + 1] << 8);
      }
      
      // 计算重采样后的样本数量
      double ratio = targetSampleRate / sourceSampleRate;
      int newLength = (samples.length * ratio).round();
      Int16List newSamples = Int16List(newLength);
      
      // 线性插值重采样
      for (int i = 0; i < newLength; i++) {
        double srcPos = i / ratio;
        int srcPosInt = srcPos.floor();
        double frac = srcPos - srcPosInt;
        
        if (srcPosInt >= samples.length - 1) {
          newSamples[i] = samples[samples.length - 1];
        } else {
          // 线性插值
          int sample1 = samples[srcPosInt];
          int sample2 = samples[srcPosInt + 1];
          newSamples[i] = (sample1 + (sample2 - sample1) * frac).round();
        }
      }
      
      // 将16位整数样本转换回字节数据
      Uint8List newData = Uint8List(newSamples.length * 2);
      for (int i = 0; i < newSamples.length; i++) {
        newData[i * 2] = newSamples[i] & 0xFF;
        newData[i * 2 + 1] = (newSamples[i] >> 8) & 0xFF;
      }
    
      return newData;
    } catch (e) {
      return data;
    }
  }

  void dispose() {
    _disposed = true;
    if (!Platform.isWindows) {
      timer?.cancel();
      timer = null;
      _isRecording = false;
      resultStreamController.close();
      _recordAmplitudeistener?.cancel();
      _recordAmplitudeistener = null;
      _recordAudioStreamSubscription?.cancel();
      _recordAudioStreamSubscription = null;
      recordFileStreamController.close();
      waveAmplitudeStreamController.close();
      try {
        _audioRecorder?.dispose();
      } catch (e) {
        print('释放录音器资源时出错: $e');
      }
      _audioRecorder = null;
      _instance = null;
      return;
    }
    _instance = null;
    _runExclusive(() async {
      timer?.cancel();
      timer = null;
      _isRecording = false;
      try {
        await resultStreamController.close();
      } catch (_) {}
      try {
        await _recordAmplitudeistener?.cancel();
        _recordAmplitudeistener = null;
      } catch (_) {}
      try {
        await _recordAudioStreamSubscription?.cancel();
        _recordAudioStreamSubscription = null;
      } catch (_) {}
      try {
        await recordFileStreamController.close();
      } catch (_) {}
      try {
        await waveAmplitudeStreamController.close();
      } catch (_) {}
      try {
        await _audioRecorder?.dispose();
      } catch (e) {
        print('释放录音器资源时出错: $e');
      }
      _audioRecorder = null;
    });
  }

}
