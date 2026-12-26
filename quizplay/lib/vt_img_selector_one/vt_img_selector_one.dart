import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/component/test_box_widget.dart';
import 'package:quiz_play/utils/audio_utils.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/animation_utils.dart';
import '../utils/config.dart';



class VTImgSelectorOne extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 根据语音和文本选图1
  /// ```
  /// stem：        Audio/Text
  /// options： Image  Image  Image
  /// ```
  const VTImgSelectorOne({super.key, this.listener,  this.data});

  @override
  State<StatefulWidget> createState() => _VTImgSelectorOneState();
}

class _VTImgSelectorOneState extends State<VTImgSelectorOne> with TickerProviderStateMixin {

  /// 操作日志
  QuizLogModel logModel = QuizLogModel();
  /// 错误次数
  int errorCount = 0;

  final List<_VTImgSelectorDataOption> options = [];
  String answer = "";
  String answerImage = "";
  String answerFileImage = "";
  String? answerAudio;
  String? answerFileAudio;
  QuizModelVideo? answerVideo;
  List<QuizModelGloss?>? gloss;
  TipsVideoWidgetController? stemVideoController;

  QuizModelConfig quizModelConfig = QuizModelConfig();

  List<_PosScaData> animDataList = [];
  late AnimationController _vtOptionsAnimController;
  bool isFinish = false;
  final GlobalKey globalKey = GlobalKey(debugLabel: 'option_${DateTime.now().millisecondsSinceEpoch}');
  double thisWidgetW = 600;
  double thisWidgetH = 600;
  
  double itemWidthHeight = 80.0; // 每个元素的宽度
  double spacing = 30.0; // 元素之间的间距

  bool isPad = false;

  bool isPlay = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  Duration? stemAudioDuration;

  StreamSubscription? stateController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((t) async{
      
      stateListener();
      await setParamData();
      init();
      animDataList = List.generate(options.length, (i) => _PosScaData(option: options[i]));
      _startInitialAnimation();
      _vtOptionsAnimController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 8),
      );
    });
    

    
    // ..repeat();
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        isPlay = false;
        if (mounted) setState(() {});
        await audioPlayerEx.stop();
        await stemVideoController?.stopAndReset();
      } else if (state == QuizStateType.resumeAllState) {
        _startInitialAnimation(isInit: false);
      }
    });
  }

  @override
  void dispose() {
    unawaited(stemVideoController?.release());
    audioPlayerEx.dispose();
    stateController?.cancel();
    _vtOptionsAnimController.dispose();
    super.dispose();
  }

  Future<void> setParamData() async{
    if(widget.data == null) return;
    logModel.exerciseId = widget.data?.uid;
    List<QuizModelStems?> stems = widget.data?.stems??[];
    if(stems.isEmpty) return;
    quizModelConfig = widget.data?.config??QuizModelConfig();
    QuizModelStems? stem = stems.first;
    if(stem == null) return;
    answer = stem.text??"";
    answerAudio = stem.audioUrl;
    answerFileAudio = stem.audioFileUrl;
    answerImage = stem.imageUrl??"";
    answerFileImage = stem.imageFileUrl??"";
    answerVideo = stem.video;
    unawaited(stemVideoController?.release());
    stemVideoController = quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null;

    stemAudioDuration = await PlayAudioUtils.getPlayerAudioDuration(
      audioPlayerEx: audioPlayerEx, 
      initSpeed: QuizPlayConfig.of(context).playSpeed,
    );

    List<QuizModelOptions?> optionsList = widget.data?.options??[];
    if(optionsList.isEmpty) return;
    options.clear();
    for(int i = 0; i < optionsList.length; i++){
      if(optionsList[i] == null) continue;
      options.add(_VTImgSelectorDataOption(
        img: optionsList[i]!.imageUrl??"",
        imgFile: optionsList[i]!.imageFileUrl,
        text: optionsList[i]!.text??"",
        isCorrect: optionsList[i]!.isAnswer??true,
        audio: optionsList[i]!.audioUrl,
        audioFile: optionsList[i]!.audioFileUrl,
      ));
    }

    options.shuffle();

    // options.add(options.first);
  }

  void init(){
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted) {
        isPad = MediaQuery.of(context).size.shortestSide >= 600;
      }

      int count = options.length;
      if(count > 4) count = 4;
      if(count < 3) count = 3;
      thisWidgetW = (globalKey.currentContext?.size?.width??0);
      thisWidgetH = (globalKey.currentContext?.size?.height??0);
      double minSize = min(thisWidgetW, thisWidgetH);
      if(MediaQuery.of(context).orientation == Orientation.landscape){
        spacing = 80.wMin;
      }else{
        spacing = 50.wMin;
      }
      if(isPad){
        itemWidthHeight = thisWidgetW / count - (spacing * 2);
      }else{
        if(MediaQuery.of(context).orientation == Orientation.landscape){
          itemWidthHeight = minSize / count;
        }else{
          itemWidthHeight = thisWidgetW / count - (spacing * 2);
        }
      }
      if(mounted) setState(() {});
    });
  }


  Future<void> _startInitialAnimation({bool isInit = true}) async {
    if(isInit) {
      await Future.delayed(const Duration(milliseconds: 200));
      await _animateScale(1.08, 150);
      await _animateScale(1.0, 200);
      await Future.delayed(const Duration(milliseconds: 200));
    }

    logModel.startTime = DateTime.now();
    if(mounted) widget.listener?.onStep?.call(logModel);
    
    if(mounted) {
      if(!(quizModelConfig.stemAudio??true)) return;
      isPlay = true;
      setState(() {});

      await playStemAudio();
    }
  } 

  Future<void> _animateScale(double scale, int delay) async {
    await Future.delayed(Duration(milliseconds: delay));
    for (var data in animDataList) {
      data.scale = scale;
    }
    if(mounted) setState(() {});
  }

  /// 正确
  Future<void> _animateCorrectAnswer() async {
    for (var i = 0; i < animDataList.length; i++) {
      Future.delayed(Duration(milliseconds: animDataList[i].option.isCorrect ? 200 : 100), (){
        if(mounted) setState(() => animDataList[i].top = -100.wMin);
      });
      Future.delayed(Duration(milliseconds: animDataList[i].option.isCorrect ? 300 : 200), (){
        if(mounted) setState(() => animDataList[i].top = 2000);
      });
    }
    Future.delayed(const Duration(milliseconds: 500), (){
      /// 返回正确
      animDataList.clear();
      if(mounted) setState(() {});
      logModel.endTime = DateTime.now();
      if(mounted) widget.listener?.onFinish?.call(logModel);
      
    });
  }

  /// 错误
  Future<void> _animateIncorrectAnswer() async {
    // await playStemAudio();
    return;
    // late _PosScaData currect;
    // for (var i = 0; i < animDataList.length; i++) {
    //   if (!animDataList[i].option.isCorrect) {
    //     Future.delayed(const Duration(milliseconds: 200), (){
    //       if(mounted)  setState(() => animDataList[i].top = -100.wMin);
    //     });
        
    //     Future.delayed(const Duration(milliseconds: 300), (){
    //       if(mounted)  setState(() => animDataList[i].top = 2000);
    //     });
        
    //   } else {
    //     currect = animDataList[i];
    //     Future.delayed(const Duration(milliseconds: 400), (){
    //       if(mounted)  setState(() =>  animDataList[i].scale = 1.3);
    //     });
    //   }
    // }

    // if(mounted) {
    //   print("播放音频 : 重读");
    //   if(!(quizModelConfig.stemAudio??true)) return;
    //   await playStemAudio();
    //   errNext(currect);
    // }
  }

  Future<void> errNext(_PosScaData currect) async{
    currect.scale = 1;
    if(mounted) setState(() => currect.top = 2000);
    await Future.delayed(const Duration(milliseconds: 1000));
    animDataList.clear();
    if(mounted) setState(() {});
    await Future.delayed(const Duration(milliseconds: 1000));
    logModel.endTime = DateTime.now();
    if(mounted) widget.listener?.onFinish?.call(logModel);
  }

  Future<void> playStemAudio() async {
    if(QuizPlayConfig.of(context).isDemo) return;
    isPlay = true;
    if(mounted) setState(() {});
    if (quizModelConfig.stemIsVideo) {
      await audioPlayerEx.stop();
      await stemVideoController?.playOnce();
      isPlay = false;
      if(mounted) setState(() {});
      return;
    }
    if(!quizModelConfig.isStemAudioPermitted) return;
    try {
      await audioPlayerEx.playFileOrNetSync(
        filePath: answerFileAudio,
        url: answerAudio,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      );
    } catch (_) {}
    isPlay = false;
    if(mounted) setState(() {});
  }

  Widget _buildQuestionWidget() {
    Widget playIconWidget = Visibility(
      visible: (quizModelConfig.stemAudio??true),
      child: Container(
        margin: EdgeInsets.only(right: 28.wMin),
        child: PlayIconButton(
          size: 60.wMin,
          playing: isPlay,
          testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
          testLabel: answer,
          onTap: () async{
            if(!(quizModelConfig.stemAudio??true)) return;
            await playStemAudio();
          },
        ),
      ),
    );


    if(quizModelConfig.stemIsImage){
      return TipsImageWidget(
        path: answerImage,
        filePath: answerFileImage,
        width: 370.wMin,
        height: 370.wMin,
        showTrumpet: quizModelConfig.isStemAudioPermitted,
        playing: isPlay,
        glossList: gloss,
        testId: '${widget.data?.type ?? 'unknown'}_image_item',
        testLabel: answer,
        playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
        playTestLabel: answer,
        onTap: () {
          if(!(quizModelConfig.stemAudio??true)) return;
          playStemAudio();
        },
      );
    } else if(quizModelConfig.stemIsAudio){
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          playIconWidget,
          PlayAudioWaveWidget(
            key: ValueKey(isPlay),
            playing: isPlay,
            audioDuration: stemAudioDuration,
          ),
          
        ],
      );

    } else if(quizModelConfig.stemIsVideo){
      final posterPath = answerImage.trim().isNotEmpty
          ? answerImage
          : "";
      return SizedBox(
        width: 370.wMin,
        height: 370.wMin,
        child: TipsVideoWidget(
          posterPath: posterPath,
          videoPath: answerVideo?.videoFileUrl ?? answerVideo?.videoUrl ?? "",
          autoPlayMuted: answerVideo?.isMute ?? false,
          width: 370.wMin,
          height: 370.wMin,
          controller: stemVideoController,
          glossList: gloss,
          startSeconds: answerVideo?.startSeconds,
          endSeconds: answerVideo?.endSeconds,
          lines: answerVideo?.lines,
          ass: answerVideo?.ass,
          translateAss: answerVideo?.chineseTranslateAss,
          onWillPlay: () async {
            await audioPlayerEx.stop();
          },
          onPlayingChanged: (playing) {
            isPlay = playing;
            if (mounted) setState(() {});
          },
        ),
      );

    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        playIconWidget,
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width - 100.wMin,
          ),
          child: AutoSizeText(
            answer,
            maxLines: 4,
            minFontSize: 8,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 48.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
              color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),

      ],
    );

    
  }
  



  List<Widget> _buildPositionedWidgets(int itemsPerRow, int totalRows) {
    List<Widget> positionedWidgets = [];
    
    for (int row = 0; row < totalRows; row++) {
      int startIndex = row * itemsPerRow;
      int endIndex = (startIndex + itemsPerRow) > animDataList.length ? animDataList.length : startIndex + itemsPerRow;
      List<_PosScaData> rowItems = animDataList.sublist(startIndex, endIndex);

      double rowWidth = rowItems.length * (itemWidthHeight + spacing) - spacing;
      double leftOffset = (thisWidgetW - rowWidth) / 2; // 计算当前行的左边距，使其居中

      for (int column = 0; column < rowItems.length; column++) {
        _PosScaData value = rowItems[column];
        if(!isFinish){
          value.left = leftOffset + column * (itemWidthHeight + spacing);
          value.top = row * (itemWidthHeight + spacing);
        }

        positionedWidgets.add(
          AnimatedPositioned(
            duration: const Duration(milliseconds: 200),
            left: (value.scale == 1.3) ? (thisWidgetW - itemWidthHeight) / 2 : value.left,
            top: (value.scale == 1.3) ? 0 : value.top,
            width: itemWidthHeight,
            height: itemWidthHeight,
            child: AnimatedScale(
              scale: value.scale,
              duration: const Duration(milliseconds: 150),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  IgnorePointer(
                    ignoring: isFinish,
                    child: _VtImgSelectorOneOptions(
                      optionIndex: startIndex + column,
                      option: value.option,
                      answer: answer,
                      testType: widget.data?.type,
                      quizModelConfig: quizModelConfig,
                      itemWidthHeight: itemWidthHeight,
                      vtOptionsAnimController: _vtOptionsAnimController,
                      audioPlayerEx: audioPlayerEx,
                      onTapStart: (val) {
                        // if(mounted) setState(() => isFinish = true);
                        if(mounted) setState(() => isFinish = val);
                      },
                      onStatus: (isCorrect) {
                        isPlay = false;
                        if(mounted) setState(() {});
                        isCorrect ? _animateCorrectAnswer() : _animateIncorrectAnswer();

                        logModel.steps.add(QuizLogStepModel(
                          startTime: logModel.startTime,
                          endTime: DateTime.now(),
                          trigger: QuizLogTrigger.click,
                          details: QuizLogStepDetails(
                            target: answer,
                            match: value.option.text,
                          ),
                        ));

                        if(mounted) widget.listener?.onStep?.call(logModel);

                        errorCount ++;
                        widget.listener?.onErrorCount?.call(errorCount);


                      }
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    return positionedWidgets;
  }



  @override
  Widget build(BuildContext context) {
    if(widget.data == null) return Container(); 
    isPad = MediaQuery.of(context).size.shortestSide >= 600;

    int itemsPerRow = 0;
    int totalRows = 0;
    if(thisWidgetW != 0){
      itemsPerRow = (thisWidgetW / (itemWidthHeight + spacing)).floor(); // 计算每行最多容纳的元素数
      try {
        totalRows = (animDataList.length / itemsPerRow).ceil(); // 总行数
      } catch (_) {
        
      }
    }
    double topH = (thisWidgetH - itemWidthHeight) / 2 - 200.wMin;
    return SizedBox(
      key: globalKey,
      width: MediaQuery.of(context).size.width,
      height: MediaQuery.of(context).size.height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.max,
        children: [
          SizedBox(height: topH <= 0 ? 0 : topH),
          _buildQuestionWidget(),
          SizedBox(height: (quizModelConfig.stemIsImage || quizModelConfig.stemIsVideo) ? 50.wMin : 100.wMin),
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: _buildPositionedWidgets(itemsPerRow, totalRows),
            ),
          ),
        ],
      ),
    );
  }
}


class _VtImgSelectorOneOptions extends StatefulWidget {
  final int optionIndex;
  final _VTImgSelectorDataOption option;
  final String answer;
  final String? testType;
  final AnimationController vtOptionsAnimController;
  final void Function(bool status) onStatus;
  final void Function(bool isStart) onTapStart;
  final double itemWidthHeight;
  final QuizModelConfig quizModelConfig;
  final AudioPlayerEx audioPlayerEx;
  const _VtImgSelectorOneOptions({
    required this.optionIndex,
    required this.vtOptionsAnimController,
    required this.onStatus,
    required this.option,
    required this.answer,
    required this.testType,
    required this.onTapStart, 
    required this.itemWidthHeight, 
    required this.quizModelConfig, 
    required this.audioPlayerEx,
  });

  @override
  State<StatefulWidget> createState() => _VtImgSelectorOneOptionsState();
}

class _VtImgSelectorOneOptionsState extends State<_VtImgSelectorOneOptions> with TickerProviderStateMixin {
  late AnimationController _vtErrAnimController;
  late Animation<double> _errAnimation;
  bool onTapFlag = false;
  final GlobalKey globalKey = GlobalKey();


  @override
  void initState() {
    super.initState();
    _vtErrAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _errAnimation = Tween<double>(begin: 0, end: 0.2).animate(
      CurvedAnimation(parent: _vtErrAnimController, curve: Curves.elasticIn),
    );
    
  }


  Future<void> _onTapOption() async{
    if(mounted) setState(() {});
    widget.onTapStart(true);
    if (_vtErrAnimController.isAnimating) return;

    if (widget.option.isCorrect) {
      widget.vtOptionsAnimController.repeat();
    
      await playOptionAudio();
      AnimationUtils.showSuccessfulAnimation(globalKey, context);
      await AssetAudioUtils.playBingo();
      if(mounted) widget.onStatus(true);
      
    } else {

      await playOptionAudio();
      widget.vtOptionsAnimController.stop();
      _vtErrAnimController.repeat(reverse: true);
      Future.delayed(const Duration(seconds: 1), (){
        if(_vtErrAnimController.status == AnimationStatus.forward){
          _vtErrAnimController.reverse(from: 0);
        }else{
          _vtErrAnimController.reset();
        }
      });

      await AssetAudioUtils.playErr();
      widget.onStatus(false);
        
      widget.vtOptionsAnimController.repeat();
      await Future.delayed(const Duration(milliseconds: 500));
      
      if(mounted) widget.onTapStart(false);
      if(mounted) setState(() {});
    }
  }

  Future<void> playOptionAudio() async {
    if(!widget.quizModelConfig.isOptionAudioPermitted) return;
    widget.option.isPlaying = true;
    if(mounted) setState(() {});
    try {
      await widget.audioPlayerEx.playFileOrNetSync(
        filePath: widget.option.audioFile,
        url: widget.option.audio,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      );
    } catch (_) {}
    widget.option.isPlaying = false;
    if(mounted) setState(() {});
  }

  @override
  void dispose() {
    _vtErrAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if(widget.quizModelConfig.optionIsText){ // 文本
      return GestureDetector(
        onTapDown: (_) {
          if(mounted) setState(() => onTapFlag = true);
        },
        onTapUp: (_) {
          
          _onTapOption();
      
          if(mounted) setState(() => onTapFlag = false);
        },
        onTapCancel: ()  {
          if(mounted) setState(() => onTapFlag = false);
        },
        child: TestBoxWidget(
          id: '${widget.testType}_option_${widget.optionIndex}',
          label: widget.option.text,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 80),
            scale: onTapFlag ? 1.05 : 1,
            child: SizedBox(
              width: widget.itemWidthHeight,
              height: widget.itemWidthHeight,
              key: globalKey,
              child: AnimatedBuilder(
                animation: _vtErrAnimController,
                builder: (_, __) => Transform.rotate(
                  angle: _errAnimation.value,
                  child: TipsImageWidget(
                    path: widget.option.img,
                    width: widget.itemWidthHeight,
                    height: widget.itemWidthHeight,
                    lightEffect: true,
                    borderLight: true,
                    showTrumpet: widget.quizModelConfig.optionAudio??true,
                    playing: widget.option.isPlaying,
                    testId: '${widget.testType}_option_${widget.optionIndex}',
                    testLabel: widget.option.text,
                    playTestId: '${widget.testType}_play_audio_button_${widget.optionIndex}',
                    playTestLabel: widget.option.text,
                    onPlay: () {
                      playOptionAudio();
                    },
                    child: AutoSizeText(
                      widget.option.text,
                      minFontSize: 4,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 40.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                        color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }else if(widget.quizModelConfig.optionIsAudio){ // 声音
      return SizedBox(
        width: widget.itemWidthHeight,
        height: widget.itemWidthHeight,
        key: globalKey,
        child: TestBoxWidget(
          id: '${widget.testType}_option_${widget.optionIndex}',
          label: widget.option.text,
          child: AnimatedBuilder(
            animation: _vtErrAnimController,
            builder: (_, __) => Transform.rotate(
              angle: _errAnimation.value,
              child: TrumpetWidget(
                width: widget.itemWidthHeight,
                height: widget.itemWidthHeight,
                scale: 1.05,
                playing: widget.option.isPlaying,
                onTap: () {
                  _onTapOption();
                },
              ),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTapDown: (_) {
        if(mounted) setState(() => onTapFlag = true);
      },
      onTapUp: (_) {
        _onTapOption();
        if(mounted) setState(() => onTapFlag = false);
      },
      onTapCancel: ()  {
        if(mounted) setState(() => onTapFlag = false);
      },
      child: TestBoxWidget(
        id: '${widget.testType}_option_${widget.optionIndex}',
        label: widget.option.text,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 80),
          scale: onTapFlag ? 1.05 : 1,
          child: SizedBox(
            width: widget.itemWidthHeight,
            height: widget.itemWidthHeight,
            key: globalKey,
            child: AnimatedBuilder(
              animation: _vtErrAnimController,
              builder: (_, __) => Transform.rotate(
                angle: _errAnimation.value,
                child: TipsImageWidget(
                  path: widget.option.img,
                  filePath: widget.option.imgFile,
                  width: widget.itemWidthHeight,
                  height: widget.itemWidthHeight,
                  lightEffect: true,
                  borderLight: true,
                  showTrumpet: widget.quizModelConfig.optionAudio??true,
                  playing: widget.option.isPlaying,
                  testId: '${widget.testType}_option_${widget.optionIndex}',
                  testLabel: widget.option.text,
                  playTestId: '${widget.testType}_play_audio_button_${widget.optionIndex}',
                  playTestLabel: widget.option.text,
                  onPlay: () {
                    playOptionAudio();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );



    


    // return GestureDetector(
    //   onTapDown: (_) {
    //     setState(() => onTapFlag = true);
    //   },
    //   onTapUp: (_) {
    //     setState(() => onTapFlag = false);
    //     _onTapOption();
    //   },
    //   onTapCancel: () => setState(() => onTapFlag = false),
    //   child: AnimatedScale(
    //     duration: const Duration(milliseconds: 80),
    //     scale: onTapFlag ? 1.05 : 1,

    //     child: SizedBox(
    //       width: widget.itemWidthHeight,
    //       height: widget.itemWidthHeight,
    //       child: AnimatedBuilder(
    //         animation: _vtErrAnimController,
    //         builder: (_, __) => Transform.rotate(
    //           angle: _errAnimation.value,
    //           child: Stack(
    //             alignment: Alignment.center,
    //             children: [
    //               _buildBackgroundWidget(),
    //               Container(
    //                 width: widget.itemWidthHeight,
    //                 height: widget.itemWidthHeight,
    //                 padding: EdgeInsets.all(widget.itemWidthHeight / 4.5),
    //                 child: ClipRRect(
    //                   borderRadius: BorderRadius.circular(10),
    //                   child: Image.network(
    //                     widget.option.img,
    //                     fit: BoxFit.cover,
    //                   ),
    //                 ),
    //               ),
    //               AnimatedOpacity(
    //                 duration: const Duration(milliseconds: 300),
    //                 opacity: trueFlag ? 1 : 0,
    //                 child: AnimatedScale(
    //                   scale: 1.6,
    //                   duration: const Duration(milliseconds: 300),
    //                   child: SizedBox(
    //                     width: widget.itemWidthHeight,
    //                     height: widget.itemWidthHeight,
    //                     child: Image.asset(
    //                       "packages/quiz_play/assets/images/bg_star.png",
    //                       fit: BoxFit.fill,
    //                     ),
    //                   ),
    //                 ),
    //               ),
    //             ],
    //           ),
    //         ),
    //       ),
    //     ),
    //   ),
    // );

  }

  // Widget _buildBackgroundWidget() {
  //   return AnimatedBuilder(
  //     animation: widget.vtOptionsAnimController,
  //     builder: (context, child) {
  //       return Transform.rotate(
  //         angle: -(widget.vtOptionsAnimController.value * 2 * pi),
  //         child: Image.asset(
  //           "packages/quiz_play/assets/images/xingqiu_bg.png", // 星球背景图片
  //           fit: BoxFit.fill,
  //           cacheWidth: 200,
  //           cacheHeight: 200,
  //           width: widget.itemWidthHeight,
  //           height: widget.itemWidthHeight,
  //         ),
  //       );
  //     }
  //   );
  // }
}

class _PosScaData {
  double top = 0;
  double left = 0;
  double scale = 0;
  _VTImgSelectorDataOption option;
  _PosScaData({
    required this.option,
  });
}

class _VTImgSelectorDataOption{
  String text;
  String img;
  String? imgFile;
  String? audio;
  String? audioFile;
  bool isCorrect;
  bool isPlaying = false;
  /// 选项的音标
  List<QuizModelGloss?>? gloss;

  _VTImgSelectorDataOption({
    required this.text,
    required this.img,
    this.imgFile,
    this.audio,
    this.audioFile,
    this.isCorrect = false,
  });
}
