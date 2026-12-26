library quiz_play;
export 'component/tips_video_widget.dart';
export 'models/quiz_model.dart' show QuizModelGloss;
export 'vt_img_selector_one/vt_img_selector_one.dart';
export 'models/models.dart';
export 'component/component.dart';
import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:quiz_play/utils/quiz_audio_player.dart';
import 'package:quiz_play/utils/recording_server_utils.dart';
import 'package:single_touch_gesture/single_touch_gesture.dart';
import 'models/oral_evaluation_config.dart';
import 'models/quiz_play_show_config.dart';
import 'models/quiz_play_style.dart';
import 'quiz_play.dart';
import 'quiz_play_type_widget.dart';
import 'utils/config.dart';
import 'utils/language_config.dart';
import 'utils/oral_evaluation_service.dart';
import 'utils/singleton_play_file_or_net.dart';

/// `quiz_play` 对外统一的资源释放入口。
///
/// 宿主 app 在合适的时机调用一次即可，
/// 用来统一释放做题包内部持有的长生命周期资源。
class QuizPlayResourceManager {
  QuizPlayResourceManager._();

  /// 统一释放 `quiz_play` 内部资源。
  static Future<void> dispose() async {
    await OralEvaluationHttpService.instance.disposeWebSocket();
    RecordingServerUtils.instance.dispose();
    await AssetAudioUtils.dispose();
    await SingletonPlayFileOrNet.disposePlayer();
  }
}

enum QuizStateType{
  /// 暂停所有状态
  pauseAllState,
  /// 恢复所有状态
  resumeAllState,
}

class QuizPlayWidget extends StatefulWidget {
  final bool isDemo;
  final bool playDemo;
  final QuizPlayListener? listener;
  final QuizModel? data;
  final List<QuizLettersModel>? letters;
  final StreamController<QuizStateType>? stateController;

  final double playSpeed;
  final List<double> playSpeedList;
  
  final OralEvaluationConfig? oralEvaluationConfig;

  final QuizPlayStyle? quizPlayStyle;

  /// 显示配置
  final QuizPlayShowConfig showConfig;

  /// 语言配置
  final LanguageConfig languageConfig;

  const QuizPlayWidget({
    super.key,
    this.listener,
    this.isDemo = true,
    this.playDemo = false,
    this.letters,
    this.data,
    this.stateController,
    this.playSpeed = 1.0,
    this.playSpeedList = const [0.5, 0.8, 0.9, 1.0, 1.1, 1.2, 1.5, 1.75, 2.0],
    this.oralEvaluationConfig = const OralEvaluationConfig(),
    this.quizPlayStyle,
    this.showConfig = const QuizPlayShowConfig(),
    this.languageConfig = const LanguageConfig(),
  });

  @override
  State<QuizPlayWidget> createState() => _QuizPlayWidgetState();
}

class _QuizPlayWidgetState extends State<QuizPlayWidget> with WidgetsBindingObserver {
  AppLifecycleState? _lastLifecycleState;
  bool get _enableWindowsLifecycleIsolation => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  StreamSubscription<AudioErrorEvent>? _audioErrorSubscription;
  StreamSubscription<AudioPlaySuccessEvent>? _audioSuccessSubscription;

  @override
  void initState() {
    super.initState();
    if (_enableWindowsLifecycleIsolation) {
      WidgetsBinding.instance.addObserver(this);
    }
    if(!widget.isDemo){
      // 初始化评测参数
      OralEvaluationHttpService.instance.initOralEvaluation(widget.oralEvaluationConfig ?? const OralEvaluationConfig());
      unawaited(_onAudioErrorListener());
    }
    
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_enableWindowsLifecycleIsolation) return;
    if (widget.isDemo) return;
    if (_lastLifecycleState == state) return;
    _lastLifecycleState = state;

    if (state == AppLifecycleState.resumed) {
      widget.stateController?.add(QuizStateType.resumeAllState);
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      widget.stateController?.add(QuizStateType.pauseAllState);
      RecordingServerUtils.instance.stopARecord(isResult: false);
      OralEvaluationHttpService.instance.stopThisTimeSend();
      unawaited(QuizPlayAudioPlayer.invalidateWindowsAudio());
    }
  }

  @override
  void dispose() {
    if (_enableWindowsLifecycleIsolation) {
      WidgetsBinding.instance.removeObserver(this);
    }
    // 包级资源统一由 QuizPlayResourceManager.dispose() 在更外层按需调用。
    _audioErrorSubscription?.cancel();
    _audioSuccessSubscription?.cancel();
    super.dispose();
  }

  /// 监听音频播放错误信息
  Future<void> _onAudioErrorListener() async{
    try {
      if(widget.listener?.onAudioSourceStatus == null) return;
      if (!mounted) return;
      _audioErrorSubscription = QuizAudioErrorMonitor.instance.addListener((AudioErrorEvent event){
        widget.listener?.onAudioSourceStatus?.call(false, event, null);
        widget.listener?.onLog?.call("quiz----err:${event.error}");
      });

      _audioSuccessSubscription = QuizAudioErrorMonitor.instance.addSuccessListener((AudioPlaySuccessEvent event){
        widget.listener?.onAudioSourceStatus?.call(true, null, event);
      });
    } catch (e) {
      widget.listener?.onLog?.call("quiz----监听全局音频播放错误信息失败: $e");
    }
  }


  @override
  Widget build(BuildContext context) {
    AppConst.width = MediaQuery.of(context).size.width;
    AppConst.height = MediaQuery.of(context).size.height;

    final quizContent = Semantics(
      identifier: "quiz_type",
      label: widget.data?.type.toString()??"",
      child: SingleTouchGestureWidget(
        child: QuizPlayTypeWidget(
          key: Key(widget.data?.type.toString()??""),
          data: widget.data,
          listener: widget.listener,
        ),
      ),
    );

    return QuizPlayConfig(
      key: ValueKey("${widget.data?.uid??""}${widget.isDemo}"),
      isDemo: widget.isDemo,
      playDemo: widget.playDemo,
      letters: widget.letters,
      stateController: widget.stateController,
      playSpeed: widget.playSpeed,
      playSpeedList: widget.playSpeedList,
      quizPlayStyle: widget.quizPlayStyle ?? const QuizPlayStyle(),
      oralEvaluationConfig: widget.oralEvaluationConfig??const OralEvaluationConfig(),
      showConfig: widget.showConfig,
      languageConfig: widget.languageConfig,
      listener: widget.listener,
      child: Theme(
        data: Theme.of(context),
        child: DefaultTextStyle.merge(
          // style: DefaultTextStyle.of(context).style,
          style: const TextStyle(
            fontFeatures: [
              ui.FontFeature.disable('liga'),
              ui.FontFeature.disable('clig'),
            ],
          ),
          child: Builder(
            builder: (context) {
              return IgnorePointer(
                ignoring: widget.isDemo,
                child: quizContent,
              );
            },
          ),
        ),
      ),
    );
  }


}
