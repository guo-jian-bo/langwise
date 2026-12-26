import 'dart:async';
import 'dart:math';
import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:common_utils/common_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:collection/collection.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import 'vt_image_audio_text_match_data.dart';
import 'vt_image_audio_text_match_type.dart';
import 'vt_image_audio_text_match_widget.dart';
import 'vt_match_mixin.dart';

class VtImageAudioTextMatchPage extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  const VtImageAudioTextMatchPage({super.key, this.listener, this.data});

  /*
  图文匹配,悬浮视图
   */

  @override
  State<VtImageAudioTextMatchPage> createState() => _VtImageAudioTextMatchPageState();
}

class _VtImageAudioTextMatchPageState extends State<VtImageAudioTextMatchPage> with SafeSetStateMixin, TickerProviderStateMixin, VtImageMatchPageStateMixin{


  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  static const int _maxMatchItemCount = 4;
  /// 错误次数
  int errorCount = 0;

  final _random = Random();

  late AnimationController _animationController;

  late Animation<double> _opacityAnimation;

  double _defaultItemWidth = 240.wMin, _defaultItemHeight = 240.wMin; //300
  final double _defaultItemTextWidth = 440.wMin, _defaultItemTextHeight = 240.wMin; //300


  List<VtImageAudioTextMatchData> _doubleOptions = [];



  GlobalKey mainGlobalKey = GlobalKey();

  Size mainSize = Size.zero;

  Offset mainOffset = Offset.zero;

  QuizModel? _quizPlayModel;

  StreamSubscription<QuizStateType>? stateController;

  String errPlayId = "";
  String successPlayId = "";
  /// 是否正在播放
  bool cardIsPlaying = false;

  bool backFlag = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  bool get _isVideoMatchMode =>
      (_quizPlayModel?.config?.stemDisplay == "VIDEO") ||
      (_quizPlayModel?.config?.optionDisplay == "VIDEO");

  @override
  void initState() {
    super.initState();
    
    _quizPlayModel = widget.data;
    errPlayId = "err_${_quizPlayModel?.uid}_${DateTime.now().millisecondsSinceEpoch}";
    successPlayId = "success_${_quizPlayModel?.uid}_${DateTime.now().millisecondsSinceEpoch}";
    logModel.exerciseId = widget.data?.uid;
    logModel.startTime ??= DateTime.now();
    logStep.startTime ??= DateTime.now();

    WidgetsBinding.instance.addPostFrameCallback((_) async{
      stateListener();
      bool isPad = MediaQuery.of(context).size.shortestSide >= 600;
      if(!isPad) {
        _defaultItemWidth = 250.wMin;
        _defaultItemHeight = 250.wMin;
      }
      logModel.startTime ??= DateTime.now();
      logStep.startTime ??= DateTime.now();
      await Future.delayed(const Duration(milliseconds: 500));
      RenderBox? mainRender = mainGlobalKey.currentContext?.findRenderObject() as RenderBox?;
      if(mainRender == null) return;
      mainSize = mainRender.size;
      mainOffset = mainRender.localToGlobal(Offset.zero);
      
      _handleInitialData();
      _initAnimation();
      _generateRandomPositions();
      await _selectRandomVideoOnEnter();
      unawaited(preloadAllVideos());
      if(mounted) widget.listener?.onStep?.call(logModel);
      logStep.startTime = DateTime.now();
      if(mounted) setState(() {});
    });
    
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        try {
          await stopAllMedia();
          if (mounted) setState(() {});
        } catch (_) {}
        
      } 
    });
  }


  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.transparent,
      child: Align(
        key: mainGlobalKey,
        alignment: Alignment.center,
        child: _buildMainWidget(),
      ),
    );
  }


  Widget _buildMainWidget() {
    if (_doubleOptions.isEmpty) {
      return const SizedBox(
        child: null,
      );
    }
    List<AnimatedPositioned> positionItems =
        _doubleOptions.mapIndexed((int index, VtImageAudioTextMatchData option) {
      // debugPrint('--id: ${option.id}, index:$index, dx:${option.position.dx}, dy:${option.position.dy}');
      // debugPrint('--id: ${option.id}, key:${option.key}');
      return AnimatedPositioned(
          key: option.key,
          top: option.position.dy,  // 直接使用生成的位置，不再减去100
          left: option.position.dx,
          duration: const Duration(milliseconds: 100),
          child: IgnorePointer(
            ignoring: !option.isOpacity,
            child: AnimatedOpacity(
              opacity: option.isOpacity ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              onEnd: () {
                // 动画完成后,检查是否全部匹配成功,弹成功动画
                _handleCheckFullMatch();
              },
              child: VtImageAudioTextMatchWidget(
                  index: index,
                  testType: widget.data?.type,
                  width: option.width ?? _defaultItemWidth,
                  height: option.height ?? _defaultItemHeight,
                  imageMatchData: option,
                  onPlay: (selectedOption) async {
                    await playMedia(selectedOption);
                  },
                  onWillPlay: () async {
                    await stopAllMedia(exceptData: option);
                  },
                  onPlayingChanged: (playing) {
                    option.playing = playing;
                    if (mounted) setState(() {});
                  },
                  onTap: (int selectedIndex, selectedVtImageMatchData) {
                    _handleTapWidget(selectedIndex, selectedVtImageMatchData);
                  }),
            ),
          ));
    }).toList();
    return TestBoxWidget(
      id: '${widget.data?.type ?? 'unknown'}_match_option_drag',
      label: _doubleOptions.where((item) => item.isOpacity).map((item) => item.title ?? '').where((item) => item.isNotEmpty).join(' / '),
      child: GestureDetector(
        onPanStart: (DragStartDetails details) {
          // 销毁定时器
          invalidTimerUtil();
        },
        onPanUpdate: (DragUpdateDetails details) {
          invalidTimerUtil();
          _handlePanUpdate(details);
        },
        onPanEnd: (DragEndDetails details) {
          Future.delayed(const Duration(milliseconds: 300), () {
            _handleResume();
          });
        },
        child: AnimatedBuilder(
          animation: _opacityAnimation,
          builder: (BuildContext context, Widget? child) {
            // print('---😆😆隐藏 _opacityAnimation.value:${_opacityAnimation.value}😆😆---');
            return Opacity(
              // 0: 完全透明. 1: 完全显示
              opacity: _opacityAnimation.value,
              child: Container(
                width: double.infinity,
                height: double.infinity,
                color: Colors.transparent,
                child: Stack(
                  children: positionItems,
                ),
              ),
            );
            }),
        ),
    );
  }

  void _initAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    // 透明度动画
    _opacityAnimation = Tween<double>(
      // 开始是1,标识完全可见
      begin: 1,
      end: 0,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    _animationController.addStatusListener(_handleAnimationListener);
  }

  // 源数据处理
  void _handleInitialData() {
    final List<QuizModelStems?> items =
        (_quizPlayModel?.stems ?? []).take(_maxMatchItemCount).toList();
    final QuizModelConfig? config = _quizPlayModel?.config;
    final String matchType = config?.stemOptionDisplay ?? "IMAGE_TEXT";
    final List<VtImageAudioTextMatchData> newBuckets = [];
    for (int i = 0; i < items.length; i++) {
      final QuizModelStems? item = items[i];
      final VtImageAudioTextMatchType imageAudioTextMatchType = VtImageAudioTextMatchType.fromTitle(matchType);
      newBuckets.add(VtImageAudioTextMatchData(
        id: i,
        title: item?.text?.trim() ?? '',
        contentMediaUrl: item?.imageUrl,
        contentMediaFileUrl: item?.imageFileUrl,
        contentAudioUrl: item?.audioUrl,
        contentAudioFileUrl: item?.audioFileUrl,
        video: item?.video,
        width: config?.stemIsText == true ? _defaultItemTextWidth : _defaultItemWidth,
        height: config?.stemIsText == true ? _defaultItemTextHeight : _defaultItemHeight,
        display: config?.stemDisplay??"TEXT",
        playAudio: (config?.stemAudio??false) || (config?.stemIsAudio??false),
        videoController: config?.stemIsVideo == true ? TipsVideoWidgetController() : null,
        imageAudioTextMatchType: imageAudioTextMatchType,
        gloss: item?.gloss,
      ),
      );
      newBuckets.add(VtImageAudioTextMatchData(
        id: i,
        title: item?.text?.trim() ?? '',
        contentMediaUrl: item?.imageUrl,
        contentMediaFileUrl: item?.imageFileUrl,
        contentAudioUrl: item?.audioUrl,
        contentAudioFileUrl: item?.audioFileUrl,
        video: item?.video,
        width: config?.optionIsText == true ? _defaultItemTextWidth : _defaultItemWidth,
        height: config?.optionIsText == true ? _defaultItemTextHeight : _defaultItemHeight,
        display: config?.optionDisplay??"TEXT",
        playAudio: (config?.optionAudio??false) || (config?.optionIsAudio??false),
        videoController: config?.optionIsVideo == true ? TipsVideoWidgetController() : null,
        imageAudioTextMatchType: imageAudioTextMatchType,
        gloss: item?.gloss,
      ));
    }

    _doubleOptions.addAll(newBuckets);
    _doubleOptions.shuffle();

    safeSetState(() {});
  }

  // 随机生成不重叠的AnimatedPositioned
  void _generateRandomPositions() {
    // 同一个ID的两个元素, 标识一个显示图片,另一个显示文本
    final Map<int, List<VtImageAudioTextMatchData>> groupedOptions = {};

    final List<VtImageAudioTextMatchData> newDoubleOptions = [];

    final List<VtImageAudioTextMatchData> oldDoubleOptions = [..._doubleOptions];
    _doubleOptions.clear();
    
    for (int i = 0; i < oldDoubleOptions.length; i++) {
      Offset position;
      bool isOverlapping;
      VtImageAudioTextMatchData currentItem = oldDoubleOptions[i];
      // 旋转幅度
      currentItem = currentItem.copyWith(angle: currentItem.getRandomAngle());
      // 将每个项按 id 分组
      if (groupedOptions[currentItem.id] == null) {
        groupedOptions[currentItem.id] = [];
      }
      groupedOptions[currentItem.id]?.add(currentItem);

      int doCount = 10000;

      // 确保widget不会超出边界且不重叠
      do {
        
        isOverlapping = false;  // 初始假设不重叠
        // 是否重叠，注意这里考虑了顶部和底部安全区域
        position = Offset(
          _random.nextDouble() * (mainSize.width - _defaultItemWidth),
          _random.nextDouble() * (mainSize.height - _defaultItemHeight),
        );
        doCount--;
        if(doCount <= 0) break;

        // 限制边界，确保不会超出可见区域
        final double newTargetPositionX = clampDouble(position.dx, 0, (mainSize.width - (currentItem.width ?? _defaultItemWidth)));
        final double newTargetPositionY = clampDouble(position.dy, 0, (mainSize.height - (currentItem.height ?? _defaultItemHeight)));
        // 生成新的结果坐标点
        final Offset newTargetPosition = Offset(newTargetPositionX, newTargetPositionY);

        // 获取旋转后的四个顶点
        final List<CustomPoint<double>> newRotatedVertices = getRotatedVertices(
            Rect.fromLTWH(
              newTargetPosition.dx,
              newTargetPosition.dy,
              currentItem.width ?? _defaultItemWidth,
              currentItem.height ?? _defaultItemHeight,
            ),
            currentItem.angle);

        // 生成路径
        final Polygon newPolygon =
            Polygon(newRotatedVertices[0], newRotatedVertices[1], newRotatedVertices[2], newRotatedVertices[3]);

        // 保存旋转后的矩形顶点/未越界的position
        position = newTargetPosition;
        currentItem = currentItem.copyWith(rotatedVertices: newRotatedVertices);

        for (var other in newDoubleOptions) {
          if (other.index == currentItem.index) {
            continue;
          }
          // 获取旋转后的四个顶点生成路径
          final Polygon otherPolygon = Polygon(other.rotatedVertices[0], other.rotatedVertices[1],
              other.rotatedVertices[2], other.rotatedVertices[3]);

          // 使用 overlap 方法检测是否重叠
          if (overlap(newPolygon, otherPolygon)) {
            isOverlapping = true;  // 如果重叠，设置为true
            break;
          }
        }
      } while (isOverlapping);  // 当重叠时继续循环

      // 对于每个 id，我们会生成两项：一项用于显示图片，另一项用于显示文本
      final List<VtImageAudioTextMatchData> group = groupedOptions[currentItem.id]!;
      // 假设每对元素显示一个图片和一个文本
      if (group.length == 1) {
        newDoubleOptions.add(currentItem.copyWith(
          key: GlobalKey(), 
          index: i, 
          position: position, 
          isShowImage: false, 
          playAudio: currentItem.display == "AUDIO" || currentItem.playAudio,
          targetPosition: Offset.zero,
        ));
      } else {
        // 如果同一个 id 有两个元素，一个显示图片，另一个显示文本
        newDoubleOptions.add(currentItem.copyWith(
          key: GlobalKey(), 
          index: i, 
          position: position, 
          playAudio: currentItem.display == "AUDIO" || currentItem.playAudio,
          isShowImage: true, 
          targetPosition: Offset.zero,
        ));
      }
    }

    newDoubleOptions.shuffle();
    safeSetState(() {
      _doubleOptions = newDoubleOptions;
    });
    _startCompressionAnimation();
  }

  // 开始压缩动画
  void _startCompressionAnimation() {
    const double stepDistance = 1.5; // 每次移动的固定距离
    const int frameInterval = 50; // 每帧时间，单位 ms
    const int durationInMilliseconds = 7000; // 总时长 6 秒
    const int totalFrames = durationInMilliseconds ~/ frameInterval;
    int currentFrame = 0;
    // print('---😆😆currentFrame0:$currentFrame, totalFrames:$totalFrames😆😆---');
    Timer.periodic(const Duration(milliseconds: frameInterval), (timer) {
      if (currentFrame >= totalFrames) {
        timer.cancel();
        return;
      }
      // print('---😆😆currentFrame1:$currentFrame, totalFrames:$totalFrames😆😆---');

      for (int i = 0; i < _doubleOptions.length; i++) {
        VtImageAudioTextMatchData option = _doubleOptions[i];
        // 目标中心点
        final Offset centerPosition = Offset(
          mainSize.width / 2,
          mainSize.height / 2,
        );

        // 当前组件与中心点的差值
        final Offset difference = centerPosition - option.position;

        // 计算移动的距离
        final double distance = difference.distance; // 当前差值的模
        if (distance <= stepDistance) {
          // 如果已经接近目标点，直接设置为中心点
          option = option.copyWith(position: centerPosition);
          _doubleOptions[i] = option;
          continue;
        }

        // 计算移动的方向向量
        final Offset direction = difference / distance;

        // 按固定步长计算新的位置
        final Offset newTargetPosition = option.position + direction * stepDistance;

        // 检测是否重叠
        final List<CustomPoint<double>> newRotatedVertices = getRotatedVertices(
          Rect.fromLTWH(
            newTargetPosition.dx,
            newTargetPosition.dy,
            option.width ?? _defaultItemWidth,
            option.height ?? _defaultItemHeight,
          ),
          option.angle,
        );

        final Polygon newPolygon = Polygon(
          newRotatedVertices[0],
          newRotatedVertices[1],
          newRotatedVertices[2],
          newRotatedVertices[3],
        );

        bool isOverlapping = false;
        for (var other in _doubleOptions) {
          if (other.index == option.index) continue;

          final Polygon otherPolygon = Polygon(
            other.rotatedVertices[0],
            other.rotatedVertices[1],
            other.rotatedVertices[2],
            other.rotatedVertices[3],
          );

          if (overlap(newPolygon, otherPolygon)) {
            isOverlapping = true;
            break;
          }
        }

        // 如果不重叠，更新位置
        if (!isOverlapping) {
          option = option.copyWith(position: newTargetPosition, rotatedVertices: newRotatedVertices);
          _doubleOptions[i] = option;
        }
      }

      // 刷新视图
      safeSetState(() {});
      currentFrame++;
    });
  }

  final double _minGap = 10.wMin; // 期望的最小间距

  Future<void> stopAllMedia({VtImageAudioTextMatchData? exceptData}) async {
    try {
      await audioPlayerEx.stop();
    } catch (_) {}
    for (int i = 0; i < _doubleOptions.length; i++) {
      _doubleOptions[i].playing = false;
      if (identical(_doubleOptions[i], exceptData)) continue;
      await _doubleOptions[i].videoController?.stopAndReset();
    }
    if (mounted) setState(() {});
  }

  Future<void> preloadAllVideos() async {
    for (int i = 0; i < _doubleOptions.length; i++) {
      await _doubleOptions[i].videoController?.preload();
    }
  }

  Future<void> releaseAllVideos() async {
    for (int i = 0; i < _doubleOptions.length; i++) {
      await _doubleOptions[i].videoController?.release();
    }
  }

  Future<void> playVideoOnce(VtImageAudioTextMatchData selectedOption,
      {bool? muted}) async {
    if (selectedOption.display != "VIDEO") return;
    await selectedOption.videoController?.playOnce(
      muted: muted ?? selectedOption.video?.isMute ?? false,
    );
  }

  Future<void> playMedia(VtImageAudioTextMatchData selectedOption, {void Function()? onRes}) async {
    if (QuizPlayConfig.of(context).isDemo) {
      onRes?.call();
      return;
    }
    if (_shouldUseAudioForVideoFallback(selectedOption)) {
      await playStemAudio(selectedOption, onRes: onRes, allowVideoFallback: true);
      return;
    }
    if (selectedOption.display == "VIDEO") {
      if (selectedOption.playing) {
        onRes?.call();
        return;
      }
      await stopAllMedia(exceptData: selectedOption);
      await playVideoOnce(selectedOption);
      onRes?.call();
      return;
    }
    await playStemAudio(selectedOption, onRes: onRes);
  }

  Future<void> playStemAudio(
    VtImageAudioTextMatchData selectedOption, {
    void Function()? onRes,
    bool allowVideoFallback = false,
  }) async{
    final playSpeed = QuizPlayConfig.of(context).playSpeed;

    if(QuizPlayConfig.of(context).isDemo){
      onRes?.call();
      return;
    }
    
    if(!selectedOption.playAudio){
      onRes?.call();
      return;
    }
    if(selectedOption.display == "VIDEO" && !allowVideoFallback){
      onRes?.call();
      return;
    }
    cardIsPlaying = true;

    await stopAllMedia(exceptData: selectedOption);
    _updateOptionPlayingState(selectedOption.index, true);
    try {
      await audioPlayerEx.playFileOrNetSync(
        playbackRate: playSpeed,
        url: selectedOption.contentAudioUrl,
        filePath: selectedOption.contentAudioFileUrl,
        timeout: const Duration(seconds: 3)
      );
    } finally {
      cardIsPlaying = false;
      _updateOptionPlayingState(selectedOption.index, false);
      onRes?.call();
      if (mounted) setState(() {});
    }
  }

  void _updateOptionPlayingState(int? optionIndex, bool playing) {
    if (optionIndex == null) return;
    final int targetIndex = _doubleOptions.indexWhere((item) => item.index == optionIndex);
    if (targetIndex == -1) return;
    _doubleOptions[targetIndex].playing = playing;
    if (mounted) setState(() {});
  }

  Future<void> _selectRandomVideoOnEnter() async {
    if (!_isVideoMatchMode) return;
    final List<int> visibleVideoIndexes = [];
    for (int i = 0; i < _doubleOptions.length; i++) {
      final element = _doubleOptions[i];
      if (element.isOpacity && element.display == "VIDEO") {
        visibleVideoIndexes.add(i);
      }
    }
    if (visibleVideoIndexes.isEmpty) return;
    final int selectedIndex = visibleVideoIndexes[_random.nextInt(visibleVideoIndexes.length)];
    if (selectedIndex < 0) return;
    for (int i = 0; i < _doubleOptions.length; i++) {
      _doubleOptions[i].isSelected = false;
      _doubleOptions[i].isShakeAnimation = false;
    }
    final VtImageAudioTextMatchData selectedVideo = _doubleOptions[selectedIndex].copyWith(isSelected: true);
    _doubleOptions[selectedIndex] = selectedVideo;
    if (mounted) setState(() {});
    await WidgetsBinding.instance.endOfFrame;
    await selectedVideo.videoController?.preload();
    await playMedia(selectedVideo);
  }

  Future<void> _selectRandomRemainingVideo() async {
    if (!_isVideoMatchMode) return;
    final bool allMatched = _doubleOptions.every((element) => !element.isOpacity);
    if (allMatched) return;
    // reuse the enter logic to pick and play one of the remaining visible videos
    await _selectRandomVideoOnEnter();
  }

  void playAssetAudio(bool isErr){
    
    if(isErr){
      
      AssetAudioUtils.playErr();

    }else{
      AssetAudioUtils.playBingo();
    }

  }

  bool _hasPlayableAudioSource(VtImageAudioTextMatchData data) {
    final url = data.contentAudioUrl?.trim();
    final filePath = data.contentAudioFileUrl?.trim();
    return (url != null && url.isNotEmpty) || (filePath != null && filePath.isNotEmpty);
  }

  bool _hasPlayableVideoSource(VtImageAudioTextMatchData data) {
    final videoUrl = data.video?.videoFileUrl?.trim() ?? data.video?.videoUrl?.trim();
    return videoUrl != null && videoUrl.isNotEmpty;
  }

  bool _shouldUseAudioForVideoFallback(VtImageAudioTextMatchData data) {
    if (data.display != "VIDEO") return false;
    if (_hasPlayableVideoSource(data)) return false;
    if (!data.playAudio) return false;
    return _hasPlayableAudioSource(data);
  }

  Future<void> _playMatchSuccessAudioIfNeeded({
    required VtImageAudioTextMatchData first,
    required VtImageAudioTextMatchData second,
  }) async {
    if (QuizPlayConfig.of(context).isDemo) return;
    final shouldPlay =
        (first.display == "TEXT" && first.playAudio) || (second.display == "TEXT" && second.playAudio);
    if (!shouldPlay) return;

    VtImageAudioTextMatchData? candidate;
    if (first.display == "TEXT" && first.playAudio) {
      candidate = first;
    } else if (second.display == "TEXT" && second.playAudio) {
      candidate = second;
    }
    if (candidate == null) return;
    if (!_hasPlayableAudioSource(candidate)) return;
    try {
      await playStemAudio(candidate);
    } catch (_) {}
  }

  // 点击item
  void _handleTapWidget(int selectedIndex, VtImageAudioTextMatchData selectedOption) {
    // 取消定时器
    invalidTimerUtil();

    // 如果已经发生平移，恢复上次平移过的视图到原始位置
    _doubleOptions.forEachIndexed((int index, VtImageAudioTextMatchData element) {
      // 取消所有抖动
      element.isShakeAnimation = false;
      // 透明度为0的全部取消选中
      if (!element.isOpacity) {
        element.isSelected = false;
      }
      if (element.isMoved) {
        // 恢复到原始位置
        // option.position = option.originalPosition;
        // 恢复后标记为未移动
        element.isMoved = false;
      }
    });

    // 取出已经选中的元素
    int existSelectedIndex = 0;
    final VtImageAudioTextMatchData? existSelectedOption =
        _doubleOptions.firstWhereIndexedOrNull((int index, VtImageAudioTextMatchData element) {
      existSelectedIndex = index;
      return element.isSelected && element.isOpacity;
    });
    final bool wasSelected = _doubleOptions[selectedIndex].isSelected;
    if (selectedOption.display == "VIDEO" && wasSelected) {
      selectedOption = selectedOption.copyWith(isSelected: true);
    }

    if(existSelectedOption == null){
      /// 如果有音频先让选音频
      if((_quizPlayModel?.config?.stemIsAudio??false) || (_quizPlayModel?.config?.optionIsAudio??false)){
        if(selectedOption.display != "AUDIO") return;
      }
      if (_isVideoMatchMode && selectedOption.display != "VIDEO") {
        return;
      }
    }

    bool playFlag = true;
    if (ObjectUtil.isNotEmpty(existSelectedOption)) {
      /*
        列表已经有选中状态的数据,判断跟selectedOption对比,都是显示图片或者文本.
        同一类型,取消上一个的选中状态.非同一类型,进行图文匹配
        */
      if (existSelectedOption!.display == selectedOption.display) {
        final bool isSameCard = existSelectedIndex == selectedIndex;
        final bool isVideoCard = selectedOption.display == "VIDEO";
        if (isSameCard && isVideoCard) {
          selectedOption = selectedOption.copyWith(isSelected: true);
        } else {
          _doubleOptions[existSelectedIndex] = existSelectedOption.copyWith(isSelected: false);
          if(isSameCard){
            playFlag = false;
          }
        }
      } else {
        if (_isVideoMatchMode && existSelectedOption.display != "VIDEO" && selectedOption.display == "VIDEO") {
          _doubleOptions[existSelectedIndex] = existSelectedOption.copyWith(isSelected: false);
          selectedOption = selectedOption.copyWith(isSelected: true, isShakeAnimation: false);
          _doubleOptions[selectedIndex] = selectedOption;
          safeSetState(() {});
          if (playFlag) {
            unawaited(playMedia(selectedOption));
          }
          Future.delayed(const Duration(milliseconds: 300), () {
            _handleResume();
          });
          return;
        }

        if (existSelectedOption == selectedOption) {
          logStep.endTime = DateTime.now();
          logStep.trigger = QuizLogTrigger.click;
          logStep.details = QuizLogStepDetails(
            target: existSelectedOption.title,
            match: selectedOption.title,
          );
          logModel.steps.add(logStep.copyWith());
          if(mounted) widget.listener?.onStep?.call(logModel);
          logStep.startTime = DateTime.now();

          unawaited(stopAllMedia());
          playAssetAudio(false);
          safeSetState(() {
            _doubleOptions[existSelectedIndex] = existSelectedOption.copyWith(isOpacity: false, isSelected: false);
            _doubleOptions[selectedIndex] = selectedOption.copyWith(isOpacity: false, isSelected: false);
          });
          unawaited(() async {
            await _playMatchSuccessAudioIfNeeded(first: existSelectedOption, second: selectedOption);
            await _selectRandomRemainingVideo();
          }());
          return;
        }

        logStep.endTime = DateTime.now();
        logStep.trigger = QuizLogTrigger.click;
        logStep.details = QuizLogStepDetails(
          target: existSelectedOption.title,
          match: selectedOption.title,
        );
        logModel.steps.add(logStep.copyWith());
        if(mounted) widget.listener?.onStep?.call(logModel);
        logStep.startTime = DateTime.now();

        unawaited(stopAllMedia());
        playAssetAudio(true);

        // if (_isErrorUseUp) {
        //   // todo 次数用完, 错误提示, 下一题
        //   safeSetState(() {
        //     // 选中状态恢复成未选中
        //     selectedOption = selectedOption.copyWith(isShakeAnimation: true, isSelected: false);
        //     _doubleOptions[selectedIndex] = selectedOption;
        //   });
        //   // 滑动隐藏
        //   _animationController.forward(from: 0);
        //   return;
        // }

        // todo 刚选中的widget抖动
        errorCount++;
        if(mounted) widget.listener?.onErrorCount?.call(errorCount);
        selectedOption = selectedOption.copyWith(isShakeAnimation: true, isSelected: false);
      }


    }

    if(playFlag){
      unawaited(playMedia(selectedOption));
    }
    

    _doubleOptions[selectedIndex] = selectedOption;

    safeSetState(() {
      // 获取被点击的 Widget 的数据
      final double radius = ((selectedOption.width ?? _defaultItemWidth) / 2); // 圆形组件半径
      final double minDistance = (selectedOption.width ?? _defaultItemWidth) + _minGap; // 圆心最小距离 = 直径 + 间距
      // 遍历其他 Widgets，检查距离
      for (VtImageAudioTextMatchData other in _doubleOptions) {
        if (other.index == selectedOption.index) continue; // 跳过自己
        // 计算两个圆心之间的距离
        final double dx = ((selectedOption.position.dx + radius) - (other.position.dx + radius)).abs();
        final double dy = ((selectedOption.position.dy + radius) - (other.position.dy + radius)).abs();
        final double distance = sqrt(dx * dx + dy * dy);
        if (distance < minDistance) {
          // 距离不足直径，判定相邻，计算平移方向.距离小于最小距离，计算平移方向
          final Offset moveVector = (other.position - selectedOption.position).normalize() * 10.wMin;
          // 更新相邻组件的位置
          other.position += moveVector;
          // 标记发生过平移
          other.isMoved = true;
        }
      }
    });

    Future.delayed(const Duration(milliseconds: 300), () {
      _handleResume();
    });
  }

  

  // 继续定时器
  void _handleResume() {
    // 销毁计时器
    invalidTimerUtil();
    // 如果已经发生平移，恢复上次平移过的视图到原始位置
    _doubleOptions.forEachIndexed((int index, VtImageAudioTextMatchData element) {
      // 取消所有抖动
      element.isShakeAnimation = false;
    });
    initTimer();
  }

  // 标记全部匹配成功
  void _handleCheckFullMatch() {
    // 所有元素的透明度为0
    final bool existOpacity = _doubleOptions.every((VtImageAudioTextMatchData element) => !element.isOpacity);
    if (existOpacity) {
      _animationController.forward(from: 0);
      // 销毁定时器
      invalidTimerUtil();
    }
  }

  // 动画监听
  void _handleAnimationListener(AnimationStatus status) async{
    // print('---😆😆动画状态,status:${status}😆😆---');
    if (status == AnimationStatus.completed) {
      // 销毁定时器
      invalidTimerUtil();
      
      Future.delayed(const Duration(milliseconds: 300), () async{
        if(backFlag) return;
        backFlag = true;
        logModel.startTime ??= DateTime.now();
        logModel.endTime = DateTime.now();
        if(mounted) widget.listener?.onFinish?.call(logModel);
        
      });
    }
  }

  // 处理手势更新
  void _handlePanUpdate(DragUpdateDetails details) {
    // 每次update的增量,系数可变
    final double newX = (0 + details.delta.dx) / 230;
    final double newY = (0 + details.delta.dy) / 230;
    final Offset incrementPosition = Offset(newX, newY);
    // print('---😆😆处理手势更新, 每次增量, _handlePanUpdate,incrementPosition:$incrementPosition😆😆---');
    for (int i = 0; i < _doubleOptions.length; i++) {
      var currentItem = _doubleOptions[i];
      Offset newTargetPosition = Offset.zero;

      // 加上随机小间距值
      final Offset smallSpacing = currentItem.getRandomSmallSpacing();
      var newTargetOffset = incrementPosition + smallSpacing;

      // 计算新的目标位置
      newTargetPosition = currentItem.position + newTargetOffset;
      // print('---😆😆处理定时器, 新坐标,newTargetPosition:$newTargetPosition😆😆---');

      // 限制边界
      final double newTargetPositionX = clampDouble(newTargetPosition.dx, 0,
          (mainSize.width - (currentItem.width ?? _defaultItemWidth)));
      final double newTargetPositionY = clampDouble(newTargetPosition.dy, 0,
          (mainSize.height - (currentItem.height ?? _defaultItemHeight)));

      // 生成新的结果坐标点
      newTargetPosition = Offset(newTargetPositionX, newTargetPositionY);

      // 获取旋转后的四个顶点
      final List<CustomPoint<double>> currentRotatedVertices = getRotatedVertices(
          Rect.fromLTWH(
            newTargetPosition.dx,
            newTargetPosition.dy,
            currentItem.width ?? _defaultItemWidth,
            currentItem.height ?? _defaultItemHeight,
          ),
          currentItem.angle);

      // 生成路径
      final Polygon currentPolygon = Polygon(currentRotatedVertices[0], currentRotatedVertices[1],
          currentRotatedVertices[2], currentRotatedVertices[3]);

      // 保存旋转后的矩形定点
      currentItem = currentItem.copyWith(rotatedVertices: currentRotatedVertices);

      for (var other in _doubleOptions) {
        // debugPrint('---😆😆currentItem.index :${currentItem.index},other.index:${other.index} 😆😆---');
        if (currentItem.index == other.index) continue; // 跳过自己
        final Polygon otherPolygon = Polygon(
            other.rotatedVertices[0], other.rotatedVertices[1], other.rotatedVertices[2], other.rotatedVertices[3]);
        // 判断两个矩形是否重叠
        if (overlap(otherPolygon, currentPolygon)) {
          // 根据矩形区域判断两个widget是否重叠
          // debugPrint('---😆😆俩个矩形重叠啦😆😆---');
          // 重叠了, 修正
          newTargetPosition = currentItem.position - smallSpacing;
        }
      }

      _doubleOptions[i] = currentItem.copyWith(
        position: newTargetPosition,
      );

      // debugPrint('---😆😆结束_handlePanUpdate, isOverlapping: $isOverlapping😆😆---');
    }

    safeSetState(() {});
  }

  @override
  void handlePeriodicTimer() {
    for (int i = 0; i < _doubleOptions.length; i++) {
      var currentItem = _doubleOptions[i];
      Offset newTargetPosition = Offset.zero;
      // 加上随机小间距值
      final Offset smallSpacing = currentItem.getRandomSmallSpacing();
      // 计算新的目标位置
      newTargetPosition = currentItem.position + smallSpacing;
      // print('---😆😆处理定时器, 新坐标,newTargetPosition:$newTargetPosition😆😆---');
      // 限制边界
      final double newTargetPositionX = clampDouble(newTargetPosition.dx, 0,
          (mainSize.width - (currentItem.width ?? _defaultItemWidth)));
      final double newTargetPositionY = clampDouble(newTargetPosition.dy, 0,
          (mainSize.height - (currentItem.height ?? _defaultItemHeight)));

      newTargetPosition = Offset(newTargetPositionX, newTargetPositionY);

      // 获取旋转后的四个顶点
      final List<CustomPoint<double>> currentRotatedVertices = getRotatedVertices(
          Rect.fromLTWH(
            newTargetPosition.dx,
            newTargetPosition.dy,
            currentItem.width ?? _defaultItemWidth,
            currentItem.height ?? _defaultItemHeight,
          ),
          currentItem.angle);

      // 生成路径
      final Polygon currentPolygon = Polygon(currentRotatedVertices[0], currentRotatedVertices[1],
          currentRotatedVertices[2], currentRotatedVertices[3]);

      for (var other in _doubleOptions) {
        if (currentItem.index == other.index) continue; // 跳过自己
        final Polygon otherPolygon = Polygon(
            other.rotatedVertices[0], other.rotatedVertices[1], other.rotatedVertices[2], other.rotatedVertices[3]);
        // 判断两个矩形是否重叠
        if (overlap(otherPolygon, currentPolygon)) {
          // 根据矩形区域判断两个widget是否重叠
          // debugPrint('---😆😆定时器,俩个矩形重叠啦😆😆---');
          // 重叠了, 修正. 往回撤2倍
          newTargetPosition = currentItem.position - smallSpacing.scale(2, 2);
        }
      }

      // debugPrint('---😆😆定时器,结束循环,newTargetPosition:$newTargetPosition😆😆---');

      // 更新目标位置
      currentItem.position = newTargetPosition;
    }
    safeSetState(() {});
  }


  @override
  void dispose() {
    super.dispose();
    try {
      stateController?.cancel();
      unawaited(releaseAllVideos());
      audioPlayerEx.dispose();
      _animationController.removeStatusListener(_handleAnimationListener);
      _animationController.dispose();
      invalidTimerUtil();
    } catch (_) {
      
    }
  }
}
