// import 'dart:async';
// import 'package:common_utils/common_utils.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/scheduler.dart';
// import 'package:quiz_play/utils/config.dart';

// abstract class BaseStatefulWidget extends StatefulWidget {
//   const BaseStatefulWidget({super.key});

//   @override
//   BaseStatefulWidgetState createState() => getState();

//   BaseStatefulWidgetState getState();
// }

// abstract class BaseStatefulWidgetState<T extends StatefulWidget> extends State<T> {
//   /// 页面 TAG
//   String tag = "[BaseWidgetState_";

//   late SoundPlayerUtil _soundPlayerUtil;

//   // 播放/录制音频
//   bool isPlaying = false;

//   StreamSubscription<Object>? _subscription;

//   StreamSubscription<Duration>? _positionStream;

//   // 播放状态
//   SoundProcessingState _soundProcessingState = SoundProcessingState.idle;

//   // 播放器未loaded
//   bool get isSoundIdle => _soundProcessingState.isSoundIdle;

//   // 是否正在loading
//   bool get isSoundLoading => _soundProcessingState.isSoundLoading;

//   // 是否正在缓冲中
//   bool get isSoundBuffering => _soundProcessingState.isSoundBuffering;

//   // 是否准备好
//   bool get isSoundReady => _soundProcessingState.isSoundReady;

//   // 是否播放完成
//   bool get isSoundCompleted => _soundProcessingState.isSoundCompleted;

//   // 真正完成, 因为上一个音频播放完成后, state.playing维持true。手动stop释放资源后,state.playing才会false.
//   bool get isRealSoundCompleted => isPlaying && isSoundCompleted;

//   // 播放资源
//   Uri? get uri => _soundPlayerUtil.uri;

//   @override
//   void initState() {
//     super.initState();
//     tag = "$tag $runtimeType]";

//     WidgetsBinding.instance.addPostFrameCallback((_) async {
//       if(!QuizPlayConfig.of(context).isDemo){
//         _soundPlayerUtil = SoundPlayerUtil();

//         _subscription = _soundPlayerUtil.playStateListener(listener: (SoundPlayerState state) {
//           // debugPrint(
//           //     '---BaseStatefulWidgetState,播放状态,uri:$uri,path:${uri?.path} playing: ${state.playing}, processingState: ${state.processingState}---');
//           isPlaying = state.playing;
//           _soundProcessingState = state.processingState;
//           _playStateListener?.call();
//           didChangeRecordPlayerState();
//         });

//         _positionStream = _soundPlayerUtil.playPositionListener(listener: (duration) {
//           _playPositionListener?.call(duration);
//         });
//       }
//     });

    
//   }

//   // 设置播放速度
//   Future<void> setSpeed(final double speed) async {
//     await _soundPlayerUtil.setSpeed(speed);
//   }

//   // 设置音量
//   Future<void> setVolume(double volume) async {
//     await _soundPlayerUtil.setVolume(volume);
//   }

//   Future<Duration?> setUrl(String? filePath, String? url,
//       {dynamic playTag,
//       Duration? initialPosition,
//       Function? playStateListener,
//       void Function(Duration)? playPositionListener}) async {
//     if (QuizPlayConfig.of(context).isDemo) {
//       isPlaying = true;
//       _soundProcessingState = SoundProcessingState.completed;
//       playStateListener?.call();
//       return null;
//     }
//     if (ObjectUtil.isEmpty(filePath) && ObjectUtil.isEmpty(url)) {
//       isPlaying = true;
//       _soundProcessingState = SoundProcessingState.completed;
//       playStateListener?.call();
//       return null;
//     }
//     clearListener();
//     _playStateListener = playStateListener;
//     _playPositionListener = playPositionListener;
//     try {
//       if (WidgetsBinding.instance.schedulerPhase != SchedulerPhase.idle) {
//         await WidgetsBinding.instance.endOfFrame;
//       }
//       if (ObjectUtil.isEmpty(filePath)) {
//         return await _soundPlayerUtil.setUrl(url!, initialPosition: initialPosition, tag: playTag);
//       } else {
//         return await _soundPlayerUtil
//             .setFilePath(filePath!, initialPosition: initialPosition, tag: playTag)
//             .catchError((e) async {
//           return await _soundPlayerUtil.setUrl(url!, initialPosition: initialPosition, tag: playTag);
//         });
//       }
//     } catch (e) {
//       return null;
//     }
//   }

//   Future<void> seek(Duration? position, {int? index}) async {
//     return await _soundPlayerUtil.seek(position, index: index);
//   }

//   Future<Duration?> setClip({
//     Duration? start,
//     Duration? end,
//     dynamic tag,
//   }) async {
//     try {
//       return await _soundPlayerUtil.setClip(start: start, end: end, tag: tag);
//     } catch (e) {
//       return null;
//     }
//   }

//   Future<void> playUrl({Function? playStateListener, void Function(Duration)? playPositionListener}) async {
//     try {
//       if (QuizPlayConfig.of(context).isDemo) {
//         isPlaying = true;
//         _soundProcessingState = SoundProcessingState.completed;
//         playStateListener?.call();
//         return;
//       }
//     } catch (e) {
//       isPlaying = true;
//       _soundProcessingState = SoundProcessingState.completed;
//       playStateListener?.call();
//       return;
//     }
//     clearListener();
//     _playStateListener = playStateListener;
//     _playPositionListener = playPositionListener;
//     if (WidgetsBinding.instance.schedulerPhase != SchedulerPhase.idle) {
//       await WidgetsBinding.instance.endOfFrame;
//     }
//     return await _soundPlayerUtil.playUrl();
//   }

//   // 播放网络音频
//   Future<void> playWithUrl(String url, {Function? playStateListener}) async {
//     if (ObjectUtil.isEmpty(url)) {
//       throw ArgumentError('音频url为空');
//     }
//     try {
//       if (QuizPlayConfig.of(context).isDemo) {
//         isPlaying = true;
//         _soundProcessingState = SoundProcessingState.completed;
//         playStateListener?.call();
//         return;
//       }
//     } catch (e) {
//       isPlaying = true;
//       _soundProcessingState = SoundProcessingState.completed;
//       playStateListener?.call();
//       return;
//     }
//     clearListener();
//     _playStateListener = playStateListener;
//     if (WidgetsBinding.instance.schedulerPhase != SchedulerPhase.idle) {
//       await WidgetsBinding.instance.endOfFrame;
//     }
//     return await _soundPlayerUtil.play(url: url);
//   }

//   // 播放本地asset音频
//   Future<void> playWithAssetPath(String assetPath, {Function? playStateListener}) async {
//     if (ObjectUtil.isEmpty(assetPath)) {
//       throw ArgumentError('音频assetPath为空');
//     }
//     try {
//       if (QuizPlayConfig.of(context).isDemo) {
//         isPlaying = true;
//         _soundProcessingState = SoundProcessingState.completed;
//         playStateListener?.call();
//         return;
//       }

//       await stop();
//       clearListener();
//       _playStateListener = playStateListener;
//       if (WidgetsBinding.instance.schedulerPhase != SchedulerPhase.idle) {
//         await WidgetsBinding.instance.endOfFrame;
//       }
//       await setSpeed(1.0);
//       return await _soundPlayerUtil.playWithAssetPath(assetPath: assetPath);
//     } catch (e) {
//       isPlaying = true;
//       _soundProcessingState = SoundProcessingState.completed;
//       playStateListener?.call();
//       return;
//     }
    
//   }

//   // 播放本地filePath音频
//   Future<void> playWithFilePath(String filePath, {Function? playStateListener}) async {
//     if (ObjectUtil.isEmpty(filePath)) {
//       throw ArgumentError('音频filePath为空');
//     }
//     try {
//       if (QuizPlayConfig.of(context).isDemo) {
//         isPlaying = true;
//         _soundProcessingState = SoundProcessingState.completed;
//         playStateListener?.call();
//         return;
//       }
//     } catch (e) {
//       isPlaying = true;
//       _soundProcessingState = SoundProcessingState.completed;
//       playStateListener?.call();
//       return;
//     }
//     clearListener();
//     _playStateListener = playStateListener;
//     return await _soundPlayerUtil.playWithFilePath(filePath: filePath);
//   }

//   /// 播放file音频 如果失败 播放网络音频
//   Future<void> playFileErrNet(
//     String? filePath,
//     String? url, {
//     Function? playStateListener,
//     Duration? initialPosition,
//     void Function(Duration)? playPositionListener,
//   }) async {
//     try {
//       if (QuizPlayConfig.of(context).isDemo) {
//         isPlaying = true;
//         _soundProcessingState = SoundProcessingState.completed;
//         playStateListener?.call();
//         return;
//       }
//     } catch (e) {
//       isPlaying = true;
//       _soundProcessingState = SoundProcessingState.completed;
//       playStateListener?.call();
//       return;
//     }
//     await setSpeed(QuizPlayConfig.of(context).playSpeed);
//     if (ObjectUtil.isEmpty(filePath) && ObjectUtil.isEmpty(url)) {
//       throw ArgumentError('音频filePath和url为空');
//     }
//     clearListener();
//     _playStateListener = playStateListener;
//     _playPositionListener = playPositionListener;
//     await stop();
    
//     if (ObjectUtil.isEmpty(filePath)) {
//       return await _soundPlayerUtil.play(url: url!, initialPosition: initialPosition);
//     } else {
//       return await _soundPlayerUtil
//           .playWithFilePath(filePath: filePath!, initialPosition: initialPosition)
//           .catchError((e) async {
//         return await _soundPlayerUtil.play(url: url!, initialPosition: initialPosition);
//       });
//     }
//   }

//   void clearListener() {
//     _playStateListener = null;
//     _playPositionListener = null;
//   }

//   // 停止播放
//   Future<void> stop() async {
//     try {
//       return await _soundPlayerUtil.stop();
//     } catch (_) {}
//   }

//   // 暂停播放
//   Future<void> pause() async {
//     try {
//       return await _soundPlayerUtil.pause();
//     } catch (_) {}
//   }

//   // 恢复播放
//   Future<void> resume() async {
//     try {
//       return await _soundPlayerUtil.audioPlayer.play();
//     } catch (_) {}
//   }

//   // 释放播放器资源
//   void audioDispose() {
//    try {
//       _soundPlayerUtil.dispose();
//    } catch (_) {}
//   }

//   // 播放状态改变回调
//   void didChangeRecordPlayerState() {}

//   // 播放监听
//   Function? _playStateListener;

//   void Function(Duration duration)? _playPositionListener;

//   @override
//   void dispose() {
//     audioDispose();
//     // print('---😆😆BaseStatefulWidget,tag:$tag销毁, dispose😆😆---');
//     _subscription?.cancel();
//     _positionStream?.cancel();
//     _positionStream = null;
//     _subscription = null;
//     _playStateListener = null;
//     _playPositionListener = null;
//     super.dispose();
//   }
// }
