import 'dart:async';
import 'dart:math';
import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:quiz_play/utils/quiz_audio_player.dart';
import 'package:quiz_play/utils/animation_utils.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:video_player/video_player.dart';

import '../component/errShakeWidget.dart';
import '../component/inline_adaptive_tts_text.dart';
import '../component/success_border_widget.dart';
import '../first_time_learning/first_time_learning.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../utils/asset_audio_utils.dart';
import '../utils/config.dart';

Map<String, dynamic> test = {
  "uid": 687240,
  "type": "IMMERSIVE_CHAIN",
  "purpose": "LEARN",
  "stems": [
    {
      "text": "drinking",
      "gloss": [
        {"lang": "en", "text": "drinking (alcohol)"},
        {"lang": "zh", "text": "饮酒行为"}
      ],
      "audioUrl":
          "https://track.timelywise.cn/knowledge/speech/85C10978A18FAEB51B369F340F63738D.mp3?auth_key=1762177500-1rhp7csgkvm7-0-d5e8ec46d53810963c0aded7f51c01ee",
      "imageUrl":
          "https://img.timelywise.cn/knowledge/semantic/B38C060F1A2A6D9975B60C8CC24235FB.webp?auth_key=1762177500-0jz9tpyt0eqa-0-d15e93cb9407be06f14b240ff74606ae",
      "imageKey": "knowledge/semantic/B38C060F1A2A6D9975B60C8CC24235FB.webp"
    },
    {
      "text": "eating",
      "gloss": [
        {"lang": "en", "text": "eating"},
        {"lang": "zh", "text": "吃"}
      ],
      "audioUrl":
          "https://track.timelywise.cn/knowledge/speech/EE2CF3DD9B0E3410FDEF2891FF995100.mp3?auth_key=1762177500-r7ywsh5ur9an-0-d3f0681631b6053be8923aa1ca4ac66e",
      "imageUrl":
          "https://img.timelywise.cn/knowledge/semantic/594D42876926BBD1FC1EE92602E830C7.webp?auth_key=1762177500-bu76cv0n6mcx-0-3ed607177f21fe37197c3a63df92de61",
      "imageKey": "knowledge/semantic/594D42876926BBD1FC1EE92602E830C7.webp"
    },
    {
      "text": "girl",
      "gloss": [
        {"lang": "en", "text": "girl (young female)"},
        {"lang": "zh", "text": "女孩 (年轻女性)"}
      ],
      "audioUrl":
          "https://track.timelywise.cn/knowledge/speech/41A506DBE2CE840BBC654762DC778C01.mp3?auth_key=1762177500-wrv3fpgdjmn9-0-9f9f8012323ecf4dcaba84809fa19d8e",
      "imageUrl":
          "https://img.timelywise.cn/knowledge/semantic/EF30EFBE201EF11FC5AE4839E88CECA3.webp?auth_key=1762177500-bsxq9h34205d-0-27de13b5bad7b425745b46aa3c858883",
      "imageKey": "knowledge/semantic/EF30EFBE201EF11FC5AE4839E88CECA3.webp"
    },
    {
      "text": "boy",
      "gloss": [
        {"lang": "en", "text": "boy (male child)"},
        {"lang": "zh", "text": "男孩 (男性儿童)"}
      ],
      "audioUrl":
          "https://track.timelywise.cn/knowledge/speech/2849D10A70BDF200ED274A7BF0D6DAC8.mp3?auth_key=1762177500-4p1lv8pmha15-0-35dcf27607eacb9a6aba1eac30ccc228",
      "imageUrl":
          "https://img.timelywise.cn/knowledge/semantic/F53713C3C97D972F03B853688E4CF855.webp?auth_key=1762177500-mpzbyku8eu1e-0-d7f86a40bfda1d2373dbdad84449c415",
      "imageKey": "knowledge/semantic/F53713C3C97D972F03B853688E4CF855.webp"
    }
  ],
  "config": {
    "uid": 1989,
    "stemDisplay": "IMAGE",
    "optionDisplay": "TEXT",
    "preTeaching": true,
    "stemAudio": true,
    "optionAudio": true,
    "questionAudio": null,
    "inputMode": null,
    "highlight": null,
    "followSentence": null,
    "breakdownLevel": null,
    "optionCount": 4,
    "errorCount": null
  },
  "editable": true,
  "access": "NORMAL"
};

class ImmersiveChain extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 链式沉浸
  const ImmersiveChain({super.key, this.data, this.listener});

  @override
  State<ImmersiveChain> createState() => _ImmersiveChainState();
}

class _ImmersiveChainState extends State<ImmersiveChain>
    with TickerProviderStateMixin {
  /// 操作日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  QuizModelConfig quizModelConfig = QuizModelConfig();

  List<_ImmersiveChainOptionData> optionList = [];
  _ImmersiveChainOptionData? currentStemData;

  /// 是否展示前置学习
  bool showPreLearning = false;

  /// 页面是否显示题干
  bool isShowPageStem = false;

  /// 是否显示选项
  bool isShowOption = true;

  /// 是否禁用页面
  bool isDisablePage = true;

  bool isQuestionTransitioning = true;

  bool mountedVideo = false;
  bool _videoPaused = false;

  OverlayEntry? overlayEntry;
  final List<OverlayEntry> _overlayEntries = [];

  Color? successBorderColor;

 AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  QuizPlayAudioPlayer _windowsAudioPlayer = QuizPlayAudioPlayer();
  Future<void> _stopAllMediaQueue = Future<void>.value();
  Completer<void>? _audioInterruptCompleter;
  int _lastVideoPreviewTriggerMs = 0;
  StreamSubscription<QuizStateType>? stateController;


  bool isDemo = true;
  bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  int get _stemShowType {
    if (quizModelConfig.stemIsText) return 1;
    if (quizModelConfig.stemIsAudio) return 2;
    if (quizModelConfig.stemIsVideo) return 3;
    return 0;
  }

  int get _optionShowType {
    if (quizModelConfig.optionIsText) return 1;
    if (quizModelConfig.optionIsAudio) return 2;
    if (quizModelConfig.optionIsVideo) return 3;
    return 0;
  }
  int _resolveDisplayType({
    required int baseType,
    required QuizModelVideo? video,
    required String? image,
    required String? text,
    required String? audio,
  }) {
    if (baseType == 3) {
      return video?.hasPlayableSource == true ? 3 : 0;
    }
    return baseType;
  }

  Future<void> _waitForNextFrame() {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      completer.complete();
    });
    return completer.future;
  }

  bool get _hasActiveStem => mounted && currentStemData != null;

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    setParamData();
    unawaited(audioPlayerEx.setAudioContext());
  }

  @override
  void dispose() {
    _removeAllOverlays();
    stateController?.cancel();
    unawaited(releaseAllVideos());
    _signalAudioInterrupted();
    audioPlayerEx.dispose();
    unawaited(_windowsAudioPlayer.dispose());
    super.dispose();
  }

  void _signalAudioInterrupted() {
    final completer = _audioInterruptCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    _audioInterruptCompleter = null;
  }

  Completer<void> _prepareAudioInterrupt() {
    _signalAudioInterrupted();
    final completer = Completer<void>();
    _audioInterruptCompleter = completer;
    return completer;
  }

  Future<void> _recoverAudioPlayer() async {
    try {
      audioPlayerEx.dispose();
    } catch (_) {}
    audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
    unawaited(audioPlayerEx.setAudioContext());
  }

  Future<void> _recoverWindowsAudioPlayer() async {
    try {
      await _windowsAudioPlayer.dispose();
    } catch (_) {}
    _windowsAudioPlayer = QuizPlayAudioPlayer();
  }

  void setParamData() {
    // widget.data = QuizModel.fromJson(test);
    if (widget.data == null) return;
    logModel.exerciseId = widget.data?.uid;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if (stems == null) return;
    quizModelConfig = widget.data?.config ?? QuizModelConfig();

    showPreLearning = quizModelConfig.preTeaching ?? true;

    logModel.startTime = DateTime.now();
    if (mounted) widget.listener?.onStep?.call(logModel);

    for (int i = 0; i < stems.length; i++) {
      if (optionList.length == 4) break;
            final stem = stems[i];
      final resolvedOptionType = _resolveDisplayType(//todo
        baseType: _optionShowType,
        video: stem?.video,
        image: stem?.imageUrl,
        text: stem?.text,
        audio: stem?.audioUrl,
      );
      optionList.add(_ImmersiveChainOptionData(
        text: stems[i]?.text,
        audio: stems[i]?.audioUrl,
        audioFile: stems[i]?.audioFileUrl,
        image: stems[i]?.imageUrl,
        imageFile: stems[i]?.imageFileUrl,
        video: stems[i]?.video,
        type: resolvedOptionType,
        videoController:
            resolvedOptionType == 3 ? TipsVideoWidgetController() : null,
        key: GlobalKey(),
        gloss: stems[i]?.gloss,
      ));
    }

    if (!showPreLearning) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        isDemo = QuizPlayConfig.of(context).isDemo;
        await Future.delayed(const Duration(milliseconds: 800));
        if (!mounted) return;
        startThisQuiz(isAnimation: false);
      });
    }
  }

  /// 开始做题动画
  Future<void> startThisQuiz({bool isAnimation = true}) async {
    if (!mounted) return;
    _removeAllOverlays();
    bool isAllComplete = randomAnswer();
    if (!isAllComplete) {
      isDisablePage = false;
      isQuestionTransitioning = false;
      _setVideoInteractionLocked(false);
      if (mounted) setState(() {});
      return;
    }
    isDemo = QuizPlayConfig.of(context).isDemo;
    if (isDemo) {
      isShowPageStem = true;
      isDisablePage = true;
      isQuestionTransitioning = false;
      _setVideoInteractionLocked(true);
      currentStemData?.isShrink = false;
      currentStemData?.isMove = false;
      currentStemData?.playing = false;
      currentStemData?.hoverPreviewPlayed = false;
      currentStemData?.offset = Offset.zero;
      currentStemData?.opacity = 1;
      for (int i = 0; i < optionList.length; i++) {
        optionList[i].isShrink = false;
        optionList[i].isMove = false;
        optionList[i].playing = false;
        optionList[i].hoverPreviewPlayed = false;
        optionList[i].offset = Offset.zero;
        optionList[i].opacity = 1;
      }
      if (mounted) setState(() {});
      return;
    }
    currentStemData?.hoverPreviewPlayed = false;
    for (int i = 0; i < optionList.length; i++) {
      optionList[i].hoverPreviewPlayed = false;
    }
    isQuestionTransitioning = true;
    _setVideoInteractionLocked(true);
    if (currentStemData?.type == 3) {
      currentStemData?.suppressCenterPlayButton = true;
    }
    currentStemData?.isShrink = false;
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      isDemo = QuizPlayConfig.of(context).isDemo;

      stateListener();
      isShowPageStem = true;

      if (mounted) setState(() {});
      await _waitForNextFrame();
      if (!mounted) return;
      unawaited(preloadAllVideos());
      if (_hasActiveStem && !isDemo) {
        createOverlay(currentStemData!);
        currentStemData?.isMove = true;
        if (mounted) setState(() {});
      }

      await Future.delayed(const Duration(milliseconds: 16));
      if (!mounted) return;
      if (mounted) setState(() {});
      initOptionPosition(isAnimation: isAnimation);
      await Future.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      startOptionExpandAnimation();
      await Future.delayed(const Duration(milliseconds: 120));
      if (!_hasActiveStem) return;

      if (_hasActiveStem) {
        onPanCancel(currentStemData!);
      }

      logStep.startTime = DateTime.now();
      logStep.trigger = QuizLogTrigger.drag;
      logStep.details = QuizLogStepDetails(
        target: currentStemData?.text,
      );

      isDisablePage = false;
      isQuestionTransitioning = false;
      _setVideoInteractionLocked(false);
      if (mounted) setState(() {});
    });
  }

  void stateListener() {
    if (stateController != null) return;
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        await stopAllMedia();
        if (!kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.windows)) {
          await releaseAllVideos();
          _videoPaused = true;
          mountedVideo = false;
          if (mounted) setState(() {});
        }
      } else if (state == QuizStateType.resumeAllState) {
        if (!kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.windows)) {
          _videoPaused = false;
          mountedVideo = true;
          if (mounted) setState(() {});
        }
      }
    });
  }

  /// 随机答案
  bool randomAnswer() {
    optionList.shuffle();
    List<_ImmersiveChainOptionData> tempList = [];
    for (int i = 0; i < optionList.length; i++) {
      if (optionList[i].isComplete) continue; // 已经完成的不随机
      tempList.add(optionList[i]);
    }
    if (tempList.isEmpty) {
      // 说明已经完成所有

      Future.delayed(const Duration(milliseconds: 200), () {
        if (!mounted) return;
        _removeAllOverlays();
        logModel.endTime = DateTime.now();
        widget.listener?.onFinish?.call(logModel);
      });
      return false;
    }
    // 随机一个
    int randomIndex = Random().nextInt(tempList.length);
    _ImmersiveChainOptionData randomData = tempList[randomIndex];
    randomData.isComplete = true;
    currentStemData = _ImmersiveChainOptionData(
      text: randomData.text,
      audio: randomData.audio,
      audioFile: randomData.audioFile,
      image: randomData.image,
      imageFile: randomData.imageFile,
      video: randomData.video,
      type: _stemShowType,
      isStem: true,
      gloss: randomData.gloss,
      videoController: _stemShowType == 3 ? TipsVideoWidgetController() : null,
      key: GlobalKey(),
    );
    return true;
  }

  Future<void> stopAllMedia({_ImmersiveChainOptionData? exceptData}) {
    _stopAllMediaQueue = _stopAllMediaQueue.then((_) async {
      try {
        bool shouldRebuild = false;
        try {
          final isPlaying = _isWindows
              ? _windowsAudioPlayer.isPlaying
              : audioPlayerEx.isPlaying;
          if (isPlaying) {
            shouldRebuild = true;
          }
          if (_isWindows) {
            await _windowsAudioPlayer.stop().timeout(const Duration(seconds: 2));
          } else {
            await audioPlayerEx.stop().timeout(const Duration(seconds: 2));
          }
        } catch (_) {}
        _signalAudioInterrupted();
        for (int i = 0; i < optionList.length; i++) {
          if (identical(optionList[i], exceptData)) continue;
          final controller = optionList[i].videoController;
          if (controller != null && controller.isPlayingEffective) {
            shouldRebuild = true;
            optionList[i].playing = false;
            optionList[i].hoverPreviewPlayed = false;
            try {
              await controller.stopAndReset().timeout(const Duration(seconds: 2));
            } catch (_) {}
          }
        }
        if (!identical(currentStemData, exceptData)) {
          final controller = currentStemData?.videoController;
          if (controller != null && controller.isPlayingEffective) {
            shouldRebuild = true;
            currentStemData?.playing = false;
            currentStemData?.hoverPreviewPlayed = false;
            try {
              await controller.stopAndReset().timeout(const Duration(seconds: 2));
            } catch (_) {}
          }
        }
        if (shouldRebuild && mounted) setState(() {});
      } catch (_) {}
    });
    return _stopAllMediaQueue;
  }

  Future<void> _stopAudioOnly() async {
    try {
      final wasPlaying = _isWindows
          ? _windowsAudioPlayer.isPlaying
          : audioPlayerEx.isPlaying;
      if (!wasPlaying) return;
      if (_isWindows) {
        await _windowsAudioPlayer.stop().timeout(const Duration(seconds: 2));
      } else {
        await audioPlayerEx.stop().timeout(const Duration(seconds: 2));
      }
    } catch (_) {}
    _signalAudioInterrupted();
  }

  Future<void> preloadAllVideos() async {
    final futures = <Future<void>>[];
    for (int i = 0; i < optionList.length; i++) {
      final controller = optionList[i].videoController;
      if (controller != null) {
        futures.add(controller.preload().catchError((_) {}));
      }
    }
    final stemController = currentStemData?.videoController;
    if (stemController != null) {
      futures.add(stemController.preload().catchError((_) {}));
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  Future<void> releaseAllVideos() async {
    for (int i = 0; i < optionList.length; i++) {
      await optionList[i].videoController?.release();
    }
    await currentStemData?.videoController?.release();
  }

  void _setVideoInteractionLocked(bool locked) {
    for (int i = 0; i < optionList.length; i++) {
      optionList[i].videoInteractionLocked = locked;
    }
    currentStemData?.videoInteractionLocked = locked;
  }

  Future<void> playVideoOnce(_ImmersiveChainOptionData data,
      {bool? muted}) async {
    if (data.type != 3) return;
    await data.videoController
        ?.playOnce(muted: muted ?? data.video?.isMute ?? false);
  }

  /// 初始化选项答案的位置 选项都初始化到答案的位置
  void initOptionPosition({bool isAnimation = true}) {
    RenderBox? renderBox =
        currentStemData?.key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    // 获取当前题干的位置
    Offset currentStemPosition = renderBox.localToGlobal(Offset.zero);
    Size currentStemSize = renderBox.size;

    // 把四个选项的位置设置为题干的位置
    for (int i = 0; i < optionList.length; i++) {
      // 获取选项的RenderBox
      RenderBox? optionRenderBox =
          optionList[i].key.currentContext?.findRenderObject() as RenderBox?;
      if (optionRenderBox == null) continue;

      // 获取选项的位置和大小
      Offset optionPosition = optionRenderBox.localToGlobal(Offset.zero);
      Size optionSize = optionRenderBox.size;

      // 计算偏移量，使选项中心与题干中心对齐
      double offsetX = currentStemPosition.dx -
          optionPosition.dx +
          (currentStemSize.width - optionSize.width) / 2;
      double offsetY = currentStemPosition.dy -
          optionPosition.dy +
          (currentStemSize.height - optionSize.height) / 2;

      // 设置选项的偏移量
      if (isAnimation) {
        optionList[i].isShrink = true;
        try {
          AnimationUtils.toOffset(
            begin: optionList[i].offset,
            end: Offset(offsetX, offsetY),
            that: this,
            milliseconds: 100,
            onUpdate: (p0, p1) {
              optionList[i].offset = p0;
              overlayEntry?.markNeedsBuild();
              if (mounted) setState(() {});
              return mounted;
            },
          );
        } catch (_) {}
      } else {
        optionList[i].offset = Offset(offsetX, offsetY);
      }
    }
    if (mounted) setState(() {});
  }

  /// 开启选项散开动画
  Future<void> startOptionExpandAnimation() async {
    for (int i = 0; i < optionList.length; i++) {
      optionList[i].isShrink = false;
      if (isDemo) {
        optionList[i].offset = Offset.zero;
        if (mounted) setState(() {});
        continue;
      }
      try {
        AnimationUtils.toOffset(
          begin: optionList[i].offset,
          end: Offset.zero,
          that: this,
          milliseconds: 100,
          onUpdate: (p0, p1) {
            optionList[i].offset = p0;
            if (mounted) setState(() {});
            return mounted;
          },
          onCompleted: () {
            Future.delayed(const Duration(milliseconds: 1000), () {
              if (!mounted) return;
              mountedVideo = true;
              setState(() {});
            });
          }
        );
      } catch (_) {}
    }

    if (_hasActiveStem) {
      await Future.delayed(const Duration(milliseconds: 200));
      if (!_hasActiveStem) return;
      playMedia(currentStemData!);
    }
  }

  /// * 获取触碰的选项
  /// * [data] 题干数据
  _ImmersiveChainOptionData? getTouchedOption(_ImmersiveChainOptionData data) {
    RenderBox? stemRenderBox =
        data.key.currentContext?.findRenderObject() as RenderBox?;
    if (stemRenderBox == null) return null;

    List<_ImmersiveChainOptionData> touchOptions = [];

    for (int i = 0; i < optionList.length; i++) {
      // 跳过当前正在拖动的选项
      if (optionList[i] == data) continue;

      // 获取当前遍历到的选项的渲染对象
      RenderBox? optionRenderBox =
          optionList[i].key.currentContext?.findRenderObject() as RenderBox?;
      if (optionRenderBox == null) continue;

      // 计算两个选项的全局位置和尺寸，创建Rect对象
      final Rect stemRect =
          stemRenderBox.localToGlobal(data.offset) & stemRenderBox.size;
      final Rect optionRect =
          optionRenderBox.localToGlobal(Offset.zero) & optionRenderBox.size;

      // 使用overlaps方法检查两个矩形是否重叠
      if (stemRect.overlaps(optionRect)) {
        touchOptions.add(optionList[i]);
      }
    }
    if (touchOptions.isEmpty) return null;

    // 对比touchOptions哪个触碰区域大就返回哪个
    if (touchOptions.length == 1) return touchOptions.first;

    _ImmersiveChainOptionData maxOverlapOption = touchOptions.first;
    double maxOverlapArea = 0;

    for (var option in touchOptions) {
      RenderBox? optionRenderBox =
          option.key.currentContext?.findRenderObject() as RenderBox?;
      if (optionRenderBox == null) continue;

      final Rect stemRect =
          stemRenderBox.localToGlobal(data.offset) & stemRenderBox.size;
      final Rect optionRect =
          optionRenderBox.localToGlobal(Offset.zero) & optionRenderBox.size;

      // 计算重叠区域
      final Rect intersection = stemRect.intersect(optionRect);
      final double overlapArea = intersection.width * intersection.height;

      if (overlapArea > maxOverlapArea) {
        maxOverlapArea = overlapArea;
        maxOverlapOption = option;
      }
    }

    return maxOverlapArea > 0 ? maxOverlapOption : null;
  }

  /// 获取拖动的选项是否和题干触碰
  /// * [data] 拖动的选项数据
  bool optionIsTouchedStem(_ImmersiveChainOptionData data) {
    RenderBox? dataRen =
        data.key.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return false;
    RenderBox? stemRen =
        currentStemData?.key.currentContext?.findRenderObject() as RenderBox?;
    if (stemRen == null) return false;

    // 计算选项和题干的全局位置和尺寸，创建Rect对象
    final Rect dataRect = dataRen.localToGlobal(data.offset) & dataRen.size;
    final Rect stemRect = stemRen.localToGlobal(Offset.zero) & stemRen.size;

    // 使用overlaps方法检查两个矩形是否重叠
    return dataRect.overlaps(stemRect);
  }

  /// 获取当前触碰或被触碰的选项
  _ImmersiveChainOptionData? getTouchedOrDraggedOption(
      _ImmersiveChainOptionData data) {
    _ImmersiveChainOptionData? optionData;

    try {
      if (data.isStem) {
        // 拖动的是题干
        _ImmersiveChainOptionData? touchedOption = getTouchedOption(data);
        if (touchedOption == null) return null;
        optionData = touchedOption;
      } else {
        // 拖动的是选项
        bool isTouchedStem = optionIsTouchedStem(data);
        if (!isTouchedStem) return null;
        optionData = data;
      }
      return optionData;
    } finally {
      for (int i = 0; i < optionList.length; i++) {
        if (optionData?.text == optionList[i].text) continue;
        optionList[i].isTouched = false;
      }
      if (mounted) setState(() {});
    }
  }

  /// 创建OverlayEntry
  void createOverlay(_ImmersiveChainOptionData data) {
    if (!mounted || data.isMove) return;
    _removeAllOverlays();

    RenderBox? dataRen =
        data.key.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return;
    Offset dataloc = dataRen.localToGlobal(Offset.zero);
    final OverlayState? overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    final entry = OverlayEntry(
      builder: (context) {
        return IgnorePointer(
          ignoring: true,
          child: Container(
            alignment: Alignment.topLeft,
            child: Transform.translate(
              offset: dataloc,
              child: SizedBox(
                width: dataRen.size.width,
                height: dataRen.size.height,
                child: Material(
                  color: Colors.transparent,
                  child: _buildOptionItemWidget(data, isDrapWidget: true),
                ),
              ),
            ),
          ),
        );
      },
    );
    overlayEntry = entry;
    _overlayEntries.add(entry);
    overlay.insert(entry);
  }

  /// 开始拖动
  void onPanStart(DragStartDetails details, _ImmersiveChainOptionData data) {
    createOverlay(data);

    data.isMove = true;
    _lastVideoPreviewTriggerMs = 0;
    for (int i = 0; i < optionList.length; i++) {
      optionList[i].hoverPreviewPlayed = false;
    }
    currentStemData?.hoverPreviewPlayed = false;
    if (mounted) setState(() {});

    playMedia(data);
  }

  /// 拖动中
  Future<void> onPanUpdate(
      DragUpdateDetails details, _ImmersiveChainOptionData data) async {
    data.offset += details.delta;
    overlayEntry?.markNeedsBuild();
    if (mounted) setState(() {});

    _ImmersiveChainOptionData? optionData = getTouchedOrDraggedOption(data);
    if (optionData == null) {
      data.isTouched = false;
      currentStemData?.isTouched = false;
      return;
    }

    final bool newTouch =
        !optionData.isTouched || !(currentStemData?.isTouched ?? false);
    optionData.isTouched = true;
    currentStemData?.isTouched = true;
    if (data.isStem) {
      if (newTouch && data.type != 3 && optionData.type == 3) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final delta = now - _lastVideoPreviewTriggerMs;
        if (delta < 150) return;
        _lastVideoPreviewTriggerMs = now;
        await _stopAudioOnly();
        await stopAllMedia(exceptData: optionData);
        await playVideoOnce(optionData);
      }
    } else {
      if (newTouch && data.type != 3 && currentStemData?.type == 3) {
        final stem = currentStemData;
        if (stem != null) {
          final now = DateTime.now().millisecondsSinceEpoch;
          final delta = now - _lastVideoPreviewTriggerMs;
          if (delta < 150) return;
          _lastVideoPreviewTriggerMs = now;
          await _stopAudioOnly();
          await stopAllMedia(exceptData: stem);
          await playVideoOnce(stem);
        }
      }
    }
    if (mounted) setState(() {});
  }

  /// 拖动结束
  void onPanEnd(DragEndDetails details, _ImmersiveChainOptionData data) {
    isDisablePage = true;
    _ImmersiveChainOptionData? optionData = getTouchedOrDraggedOption(data);
    if (optionData == null) {
      onDragEndAnimation(data, onCompleted: () async {
        await stopAllMedia();
        isDisablePage = false;
        isQuestionTransitioning = false;
        _setVideoInteractionLocked(false);
        if (mounted) setState(() {});
        onPanCancel(data);
      });
      return;
    }

    logStep.endTime = DateTime.now();
    logStep.details?.match = optionData.text;
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);

    // 开始判断
    if (optionData.text != currentStemData?.text) {
      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);

      // 错误
      onDragEndAnimation(data, onCompleted: () async {
        await stopAllMedia();
        onPanCancel(data);
        currentStemData?.isTouched = false;
        optionData.isTouched = false;
        data.isShake = true;
        if (mounted) setState(() {});
        await AssetAudioUtils.playErr();
        data.isShake = false;
        isDisablePage = false;
        if(mounted) setState(() {});

        // try {
          // await _playErrorSfx();
        // } finally {
        //   data.isShake = false;
        //   isDisablePage = false;
        //   isQuestionTransitioning = false;
          // _setVideoInteractionLocked(false);
        //   if (mounted) setState(() {});
        // }
      });
      return;
    }

    isQuestionTransitioning = true;
    _setVideoInteractionLocked(true);
    // if (mounted) setState(() {});

    onDataOpacityAnimation(data, onCompleted: () async {
      bool advanced = false;
      try {
        await stopAllMedia();
        if (!_hasActiveStem) return;
        onPanCancel(data);
        createOverlay(currentStemData!);
        currentStemData?.isMove = true;
        // if (mounted) setState(() {});
        await Future.delayed(const Duration(milliseconds: 100));
        if (!_hasActiveStem) return;
        if (data.isStem) {
          optionData.showSuccessBorder = true;
        } else {
          currentStemData?.showSuccessBorder = true;
        }
        for (int i = 0; i < optionList.length; i++) {
          optionList[i].isTouched = false;
        }
        overlayEntry?.markNeedsBuild();

        if (mounted) setState(() {});
        await stopAllMedia(); 
        if (!_hasActiveStem) return;
        await _playCurrentStemAudioIfNeeded();
        if (!_hasActiveStem) return;
        await AssetAudioUtils.playBingo();
        if (!_hasActiveStem) return;

        initOptionPosition();

        await Future.delayed(const Duration(milliseconds: 200));
        if (!_hasActiveStem) return;
        onPanCancel(currentStemData!);

        if (data.isStem) {
          optionData.showSuccessBorder = false;
        } else {
          currentStemData?.showSuccessBorder = false;
        }
        currentStemData?.isShrink = false;
        isShowPageStem = false;
        if (mounted) setState(() {});
        await Future.delayed(const Duration(milliseconds: 100));
        if (!mounted) return;
        advanced = true;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          initOptionPosition(isAnimation: false);
          data.opacity = 1;
          currentStemData?.opacity = 1;
          if (mounted) setState(() {});
          await Future.delayed(const Duration(milliseconds: 100));
          if (!mounted) return;
          startThisQuiz();
        });
      } finally {
        if (!advanced) {
          isDisablePage = false;
          isQuestionTransitioning = false;
          _setVideoInteractionLocked(false);
          if (mounted) setState(() {});
        }
      }
    });
  }

  /// 拖动取消
  void onPanCancel(_ImmersiveChainOptionData data) {
    try {
      _removeAllOverlays();
      data.isMove = false;
      data.offset = Offset.zero;
      data.isTouched = false;
      currentStemData?.isMove = false;
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _removeAllOverlays() {
    for (final entry in _overlayEntries) {
      try {
        entry.remove();
      } catch (_) {}
    }
    _overlayEntries.clear();
    overlayEntry = null;
  }

  /// data逐渐消失动画
  void onDataOpacityAnimation(_ImmersiveChainOptionData data,
      {void Function()? onCompleted}) {
    try {
      AnimationUtils.toAnimation(
        begin: 1,
        end: 0,
        that: this,
        milliseconds: 200,
        curve: Curves.easeInOut,
        onUpdate: (p0, p1) {
          data.opacity = p0;
          overlayEntry?.markNeedsBuild();
          if (mounted) setState(() {});
        },
        onCompleted: () {
          onCompleted?.call();
        },
      );
    } catch (_) {}
  }

  /// 拖动的data归位动画
  void onDragEndAnimation(_ImmersiveChainOptionData data,
      {void Function()? onCompleted}) {
    try {
      AnimationUtils.toOffset(
        begin: data.offset,
        end: Offset.zero,
        that: this,
        milliseconds: 100,
        curve: Curves.easeInOut,
        onUpdate: (p0, p1) {
          data.offset = p0;
          overlayEntry?.markNeedsBuild();
          if (mounted) setState(() {});
          return mounted;
        },
        onCompleted: () {
          onCompleted?.call();
        },
      );
    } catch (_) {}
  }

  Future<void> _playCurrentStemAudioIfNeeded() async {
    final data = currentStemData;
    if (data == null) return;
    if (!quizModelConfig.isStemAudioPermitted) return;
    final hasAudioSource =
        (data.audio?.trim().isNotEmpty ?? false) ||
        (data.audioFile?.trim().isNotEmpty ?? false);
    if (!hasAudioSource) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    await stopAllMedia();
    final interrupt = _prepareAudioInterrupt();
    data.playing = true;
    overlayEntry?.markNeedsBuild();
    if (mounted) setState(() {});
    try {
      if (_isWindows) {
        await _windowsAudioPlayer.stop().catchError((_) {});
        final playFuture = _windowsAudioPlayer.playFileOrNetSync(
          url: data.audio,
          filePath: data.audioFile,
          playbackRate: playSpeed,
          timeout: const Duration(seconds: 35),
        );
        await Future.any([playFuture, interrupt.future])
            .timeout(const Duration(seconds: 35));
      } else {
        await audioPlayerEx.stop().catchError((_) {});
        final playFuture = audioPlayerEx.playFileOrNetSync(
          url: data.audio,
          filePath: data.audioFile,
          playbackRate: playSpeed,
        );
        await Future.any([playFuture, interrupt.future])
            .timeout(const Duration(seconds: 35));
      }
    } catch (_) {
    } finally {
      if (identical(_audioInterruptCompleter, interrupt)) {
        _signalAudioInterrupted();
      }
      data.playing = false;
      overlayEntry?.markNeedsBuild();
      if (mounted) setState(() {});
    }
  }

  Future<void> playMedia(_ImmersiveChainOptionData data,
      {bool? muted}) async {
    if (data.type == 3) {
      await _stopAudioOnly();
      await stopAllMedia(exceptData: data);
      await playVideoOnce(data, muted: muted);
      return;
    }
    await playAudio(data);
  }

  Future<void> playAudio(_ImmersiveChainOptionData data) async {
    if (isDemo) return;
    if (data.playing) return;
    if (data.type == 3) return;
    if (data.audio == null && data.audioFile == null) return;
    final playSpeed = QuizPlayConfig.of(context).playSpeed;
    if (data.isStem) {
      if (!quizModelConfig.isStemAudioPermitted) return;
    } else {
      if (!quizModelConfig.isOptionAudioPermitted) return;
    }
    currentStemData?.playing = false;
    for (var item in optionList) {
      item.playing = false;
    }

    await stopAllMedia();
    final interrupt = _prepareAudioInterrupt();
    data.playing = true;
    overlayEntry?.markNeedsBuild();
    if (mounted) setState(() {});
    try {
      if (_isWindows) {
        final playFuture = _windowsAudioPlayer.playFileOrNetSync(
          url: data.audio,
          filePath: data.audioFile,
          playbackRate: playSpeed,
          timeout: const Duration(seconds: 35),
        );
        await Future.any([playFuture, interrupt.future])
            .timeout(const Duration(seconds: 35));
      } else {
        final playFuture = audioPlayerEx.playFileOrNetSync(
          url: data.audio,
          filePath: data.audioFile,
          playbackRate: playSpeed,
        );
        await Future.any([playFuture, interrupt.future])
            .timeout(const Duration(seconds: 35));
      }
    } on TimeoutException {
      if (_isWindows) {
        await _recoverWindowsAudioPlayer();
      } else {
        await _recoverAudioPlayer();
      }
    } on PlatformException {
      if (_isWindows) {
        await _recoverWindowsAudioPlayer();
      } else {
        await _recoverAudioPlayer();
      }
    } catch (_) {
    } finally {
      if (identical(_audioInterruptCompleter, interrupt)) {
        _signalAudioInterrupted();
      }
      data.playing = false;
      overlayEntry?.markNeedsBuild();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data == null) return Container();
    successBorderColor =
        QuizPlayConfig.of(context).quizPlayStyle.cFeedbackSuccessBorder;
    if (showPreLearning) {
      return FirstTimeLearning(
        data: widget.data,
        onResult: (result, {steps, logSteps}) {
          if (!mounted) return;
          showPreLearning = false;
          if (mounted) setState(() {});
          logModel.steps.addAll(logSteps ?? []);
          startThisQuiz(isAnimation: false);
        },
      );
    }

    if (currentStemData == null) return Container();

    bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    Widget contentWidget = Container();

    if (optionList.length == 1) {
      contentWidget = Column(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildOptionItemWidget(optionList[0]),
          _buildOptionItemWidget(currentStemData!),
        ],
      );
    } else if (optionList.length == 2) {
      if (!isLandscape) {
        contentWidget = Column(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildOptionItemWidget(optionList[0]),
            _buildOptionItemWidget(currentStemData!),
            _buildOptionItemWidget(optionList[1]),
          ],
        );
      } else {
        contentWidget = Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildOptionItemWidget(optionList[0]),
            _buildOptionItemWidget(currentStemData!),
            _buildOptionItemWidget(optionList[1]),
          ],
        );
      }
    } else if (optionList.length == 3) {
      if (!isLandscape) {
        contentWidget = Column(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildOptionItemWidget(optionList[0]),
            _buildOptionItemWidget(currentStemData!),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOptionItemWidget(optionList[1]),
                _buildOptionItemWidget(optionList[2]),
              ],
            ),
          ],
        );
      } else {
        contentWidget = Column(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildOptionItemWidget(optionList[0]),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOptionItemWidget(optionList[1]),
                _buildOptionItemWidget(currentStemData!),
                _buildOptionItemWidget(optionList[2]),
              ],
            ),
          ],
        );
      }
    } else if (optionList.length >= 4) {
      if (!isLandscape) {
        contentWidget = Column(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOptionItemWidget(optionList[0]),
                _buildOptionItemWidget(optionList[1]),
              ],
            ),
            _buildOptionItemWidget(currentStemData!),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOptionItemWidget(optionList[2]),
                _buildOptionItemWidget(optionList[3]),
              ],
            ),
          ],
        );
      } else {
        contentWidget = Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOptionItemWidget(optionList[0]),
                _buildOptionItemWidget(optionList[1]),
              ],
            ),
            _buildOptionItemWidget(currentStemData!),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOptionItemWidget(optionList[2]),
                _buildOptionItemWidget(optionList[3]),
              ],
            ),
          ],
        );
      }
    }

    return IgnorePointer(
      ignoring: isDisablePage,
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: contentWidget,
      ),
    );
  }

  /// 选项和题干
  Widget _buildOptionItemWidget(_ImmersiveChainOptionData data,
      {bool isDrapWidget = false}) {
    Widget optionBodyWidget = Container();
    if (data.type == 1) {
      optionBodyWidget = _buildOptionItemTextWidget(data);
    } else if (data.type == 2) {
      optionBodyWidget = _buildOptionItemAudio(data);
    } else if (data.type == 3) {
      optionBodyWidget =
          _buildOptionItemVideoWidget(data, isDrapWidget: isDrapWidget);
    } else {
      optionBodyWidget = _buildOptionItemImageWidget(data);
    }

    Widget bodyWidget = optionBodyWidget;
    if (data.isStem) {
      bodyWidget = AnimatedScale(
        duration: const Duration(milliseconds: 200),
        curve: Curves.elasticOut,
        scale: isShowPageStem ? 1 : 0,
        child: Opacity(
          opacity: data.opacity,
          child: optionBodyWidget,
        ),
      );
    } else {
      bodyWidget = Opacity(
        opacity: data.opacity,
        child: optionBodyWidget,
      );
    }

    final shouldBlockVideoInteractions = data.type == 3 &&
        (data.videoInteractionLocked || data.showSuccessBorder);

    final int itemIndex = optionList.indexOf(data);
    final String itemRole = data.isStem ? 'chain_stem_item' : 'chain_option_drag_item';
    final String itemLabel = data.text ?? '';
    final String itemId = '${widget.data?.type ?? 'unknown'}_${itemRole}_${itemIndex < 0 ? 0 : itemIndex}';
    final gestureWidget = TestBoxWidget(
      id: itemId,
      label: itemLabel,
      child: GestureDetector(
        onPanStart: (details) => onPanStart(details, data),
        onPanUpdate: (details) => onPanUpdate(details, data),
        onPanEnd: (details) => onPanEnd(details, data),
        onPanCancel: () => onPanCancel(data),
        child: Opacity(
          opacity: (!isDrapWidget && data.isMove) ? 0 : 1,
          child: SizedBox(
            key: !isDrapWidget ? data.key : null,
            child: Transform.translate(
              offset: data.offset,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 100),
                curve: data.isShrink ? Curves.easeIn : Curves.elasticOut,
                scale: (data.isShrink ? 0 : 1),
                child: ErrShakeWidget(
                  shakeOffset: 5,
                  scaleOneTime: false,
                  shakeCount: 3,
                  showAnimation: true,
                  shakeDuration: const Duration(milliseconds: 300),
                  shake: data.isShake,
                  scale: false,
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 100),
                    scale: isDrapWidget ? 1 : (data.isTouched ? 1.03 : 1),
                    child: bodyWidget,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final interactiveWidget = data.type == 3
        ? gestureWidget
        : TapScaleWidget(
            onTap: () {
              playAudio(data);
            },
            testId: itemId,
            testLabel: itemLabel,
            scale: 1.01,
            child: gestureWidget,
          );
    return IgnorePointer(
      ignoring: isDrapWidget || shouldBlockVideoInteractions,
      child: interactiveWidget,
    );
  }

  Widget _buildOptionItemVideoWidget(_ImmersiveChainOptionData data,
      {bool isDrapWidget = false}) {
    final posterPath =
        (data.image?.trim().isNotEmpty ?? false) ? data.image!.trim() : "";
    final shouldUsePosterOnly =
        _videoPaused || (!mountedVideo && !data.isStem);
    if (!isDrapWidget && shouldUsePosterOnly) {
      return SuccessBorderWidget(
        width: 400.wMin,
        height: 400.wMin,
        showSuccessBorder: data.showSuccessBorder,
        borderRadius: 32.wMin,
        successBorderColor: successBorderColor,
        child: TipsImageWidget(
          path: posterPath,
          filePath: data.imageFile,
          backColor: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
          width: 400.wMin,
          height: 400.wMin,
          borderRadius: 32.wMin,
          lightEffect: data.isMove || data.isTouched,
          borderLight: data.isTouched,
          showTrumpet: false,
          playing: false,
        ),
      );
    }
    if (isDrapWidget) {
      final vc = data.videoController;
      final canMirror = mountedVideo &&
          vc?.isReadyForExternalRender == true &&
          vc!.videoRenderController != null &&
          vc.isPlaying;
      return SuccessBorderWidget(
        width: 400.wMin,
        height: 400.wMin,
        showSuccessBorder: data.showSuccessBorder,
        borderRadius: 32.wMin,
        successBorderColor: successBorderColor,
        child: IgnorePointer(
          ignoring: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32.wMin),
            child: Stack(
              fit: StackFit.expand,
              children: [
                TipsImageWidget(
                  path: posterPath,
                  filePath: data.imageFile,
                  glossList: data.gloss,
                  backColor: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
                  width: 400.wMin,
                  height: 400.wMin,
                  borderRadius: 32.wMin,
                  lightEffect: data.isMove || data.isTouched,
                  borderLight: data.isTouched,
                  showTrumpet: false,
                  playing: false,
                ),
                if (canMirror)
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 140),
                    opacity: vc.isPlaying ? 1 : 0,
                    child: Video(
                      controller: vc.videoRenderController!,
                      controls: (state) => const SizedBox.shrink(),
                      fit: BoxFit.cover,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
    return SuccessBorderWidget(
      width: 400.wMin,
      height: 400.wMin,
      showSuccessBorder: data.showSuccessBorder,
      borderRadius: 32.wMin,
      successBorderColor: successBorderColor,
      child: TipsVideoWidget(
        posterPath: posterPath,
        videoPath: data.video?.videoFileUrl ?? data.video?.videoUrl ?? "",
        autoPlayMuted: data.video?.isMute ?? false,
        glossList: data.gloss,
        backColor: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
        width: 400.wMin,
        height: 400.wMin,
        borderRadius: 32.wMin,
        lightEffect: data.isMove || data.isTouched,
        borderLight: data.isTouched,
        startSeconds: data.video?.startSeconds,
        endSeconds: data.video?.endSeconds,
        lines: data.video?.lines,
        ass: data.video?.ass,
        translateAss: data.video?.chineseTranslateAss,
        controller: data.videoController,
        showExpandButton:
            !data.videoInteractionLocked && !isQuestionTransitioning,
        enableInternalTapToPlay:
            !data.videoInteractionLocked && !isQuestionTransitioning,
        showCenterPlayButton: !data.suppressCenterPlayButton &&
            !data.videoInteractionLocked &&
            !isQuestionTransitioning,
        onWillPlay: () async {
          await stopAllMedia(exceptData: data);
        },
        onBeforeExpand: () async {
          return !data.videoInteractionLocked &&
              !isQuestionTransitioning &&
              !data.showSuccessBorder;
        },
        onExpand: () async {
          await stopAllMedia(exceptData: data);
        },
        onPlayingChanged: (playing) {
          data.playing = playing;
          if (!playing && data.suppressCenterPlayButton) {
            data.suppressCenterPlayButton = false;
          }
          overlayEntry?.markNeedsBuild();
          if (mounted) setState(() {});
        },
      ),
    );
  }

  Widget _buildOptionItemTextWidget(_ImmersiveChainOptionData data) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    final bool hasAudioSource = data.audio != null || data.audioFile != null;
    final bool audioPermitted = data.isStem
        ? quizModelConfig.isStemAudioPermitted
        : quizModelConfig.isOptionAudioPermitted;
    final bool showAudioPlayButton = hasAudioSource && audioPermitted;

    return SuccessBorderWidget(
      width: 624.wMin,
      height: 400.wMin,
      showSuccessBorder: data.showSuccessBorder,
      borderRadius: 32.wMin,
      successBorderColor: successBorderColor,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        width: 624.wMin,
        height: 400.wMin,
        alignment: Alignment.center,
        padding: EdgeInsets.all(10.wMin),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32.wMin),
          color: Colors.transparent,
          border: Border.all(
            color: quizPlayStyle.cBorderBrand
                .withValues(alpha: data.isTouched ? 1 : 0),
            width: 3.wMin,
          ),
        ),
        child: DefaultTextStyle(
            style: DefaultTextStyle.of(context).style,
            child: Center(
              child: InlineAdaptiveTtsText(
                showBorder: true,
                text: data.text ?? "",
                showAudioPlayButton: showAudioPlayButton,
                playing: data.playing,
                maxLines: 6,
                minFontSize: 12,
                maxFontSize: 60.wMin * quizPlayStyle.fontSizeMultiple,
                fallbackWidth: 604.wMin,
                autoAlignSingleLine: true,
                style: TextStyle(
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  fontWeight: FontWeight.w600,
                  shadows: [
                    Shadow(
                      color: QuizPlayConfig.of(context)
                          .quizPlayStyle
                          .cBgPrimary
                          .withValues(alpha: 0.5),
                      offset: Offset(0, 2.wMin),
                      blurRadius: 10.wMin,
                    ),
                  ],
                ),
              ),
            )),
      ),
    );
  }

  Widget _buildOptionItemImageWidget(_ImmersiveChainOptionData data) {
    return SuccessBorderWidget(
      width: 400.wMin,
      height: 400.wMin,
      showSuccessBorder: data.showSuccessBorder,
      borderRadius: 32.wMin,
      successBorderColor: successBorderColor,
      child: TipsImageWidget(
        path: data.image ?? "",
        filePath: data.imageFile,
        glossList: data.gloss,
        backColor: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
        width: 400.wMin,
        height: 400.wMin,
        borderRadius: 32.wMin,
        lightEffect: data.isMove,
        borderLight: data.isTouched,
        showTrumpet: data.isStem
            ? quizModelConfig.isStemAudioPermitted
            : quizModelConfig.isOptionAudioPermitted,
        playing: data.playing,
      ),
    );
  }

  Widget _buildOptionItemAudio(_ImmersiveChainOptionData data) {
    return SuccessBorderWidget(
      width: 400.wMin,
      height: 400.wMin,
      showSuccessBorder: data.showSuccessBorder,
      borderRadius: 32.wMin,
      successBorderColor: successBorderColor,
      child: TrumpetWidget(
        width: 400.wMin,
        height: 400.wMin,
        borderRadius: 32.wMin,
          dragging: data.isMove,
        borderLight: data.isTouched,
      ),
    );
  }
}

class _ImmersiveChainOptionData {
  String? text;
  String? audio;
  String? audioFile;
  String? image;
  String? imageFile;
  QuizModelVideo? video;
  int type;

  bool playing = false;

  /// 是否正在拖动
  bool isMove = false;

  /// 是否被触摸
  bool isTouched = false;

  bool isComplete = false;

  Offset offset = Offset.zero;

  double opacity = 1;

  bool isStem;

  List<QuizModelGloss?>? gloss;

  bool hoverPreviewPlayed = false;

  bool suppressCenterPlayButton = false;

  bool videoInteractionLocked = false;

  TipsVideoWidgetController? videoController;

  GlobalKey key;

  /// 是否显示成功的边框
  bool showSuccessBorder = false;

  /// 是否抖动
  bool isShake = false;

  /// 是否缩小
  bool isShrink = true;

  _ImmersiveChainOptionData({
    this.text,
    this.audio,
    this.audioFile,
    this.image,
    this.imageFile,
    this.video,
    this.type = 0,
    this.isStem = false,
    this.gloss,
    this.videoController,
    required this.key,
  });
}
