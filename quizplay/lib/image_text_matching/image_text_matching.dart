import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/audio_utils.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/config.dart';

Map<String, dynamic> test = {
      "uid": 103114,
      "type": "IMAGE_TEXT_MATCHING",
      "purpose": "LEARN",
      "stems": [
        {
          "text": "The girl is sitting.",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/CCC01E7DA0F17B6E938BC689AE57DC73.mp3?auth_key=1758108006-l5bze2nxw98m-0-652f34762e52d4caf9a3e07766726d61",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/07744807F31A9930AF267AEC80244EAF.webp?auth_key=1758108006-9takgpp5pyeh-0-63e4953b7817d5c32eabc7d037668b24"
        },
        {
          "text": "The girl is standing.",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/3042A6A5F5E5BD82E6F01B15EB08737C.mp3?auth_key=1758108006-dh77htqy0ywt-0-bbde4a87ebf2e3ce47ddce08666284bd",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/10B99C37AB909090269574FC8584126A.webp?auth_key=1758108006-kajgm4689fp8-0-99c8c641815615b771fc62f4f94aa45a"
        },
        {
          "text": "The girl is standing.",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/3042A6A5F5E5BD82E6F01B15EB08737C.mp3?auth_key=1758108006-dh77htqy0ywt-0-bbde4a87ebf2e3ce47ddce08666284bd",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/10B99C37AB909090269574FC8584126A.webp?auth_key=1758108006-kajgm4689fp8-0-99c8c641815615b771fc62f4f94aa45a"
        },
        {
          "text": "The girl is sitting.",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/CCC01E7DA0F17B6E938BC689AE57DC73.mp3?auth_key=1758108006-l5bze2nxw98m-0-652f34762e52d4caf9a3e07766726d61",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/07744807F31A9930AF267AEC80244EAF.webp?auth_key=1758108006-9takgpp5pyeh-0-63e4953b7817d5c32eabc7d037668b24"
        }
      ],
      "options": [
        {
          "text": "The girl is standing.",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/3042A6A5F5E5BD82E6F01B15EB08737C.mp3?auth_key=1758108006-dh77htqy0ywt-0-bbde4a87ebf2e3ce47ddce08666284bd",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/10B99C37AB909090269574FC8584126A.webp?auth_key=1758108006-kajgm4689fp8-0-99c8c641815615b771fc62f4f94aa45a",
          "isAnswer": false
        },
        {
          "text": "The girl is sitting.",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/CCC01E7DA0F17B6E938BC689AE57DC73.mp3?auth_key=1758108006-l5bze2nxw98m-0-652f34762e52d4caf9a3e07766726d61",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/07744807F31A9930AF267AEC80244EAF.webp?auth_key=1758108006-9takgpp5pyeh-0-63e4953b7817d5c32eabc7d037668b24",
          "isAnswer": false
        },
        {
          "text": "The girl is standing.",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/3042A6A5F5E5BD82E6F01B15EB08737C.mp3?auth_key=1758108006-dh77htqy0ywt-0-bbde4a87ebf2e3ce47ddce08666284bd",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/10B99C37AB909090269574FC8584126A.webp?auth_key=1758108006-kajgm4689fp8-0-99c8c641815615b771fc62f4f94aa45a",
          "isAnswer": true
        },
        {
          "text": "The girl is sitting.",
          "audioUrl": "https://track.timelywise.cn/knowledge/speech/CCC01E7DA0F17B6E938BC689AE57DC73.mp3?auth_key=1758108006-l5bze2nxw98m-0-652f34762e52d4caf9a3e07766726d61",
          "imageUrl": "https://img.timelywise.cn/knowledge/semantic/07744807F31A9930AF267AEC80244EAF.webp?auth_key=1758108006-9takgpp5pyeh-0-63e4953b7817d5c32eabc7d037668b24",
          "isAnswer": true
        }
      ],
      "config": {
        "uid": 1246,
        "stemDisplay": "IMAGE",
        "optionDisplay": "TEXT",
        "preTeaching": null,
        "stemAudio": true,
        "optionAudio": true,
        "questionAudio": null,
        "inputMode": null,
        "highlight": null,
        "followSentence": null,
        "breakdownLevel": null,
        "optionCount": 4,
        "errorCount": null
      }
    };

class ImageTextMatching extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 是非判断
  const ImageTextMatching({super.key, this.data, this.listener});

  @override
  State<ImageTextMatching> createState() => _ImageTextMatchingState();
}

class _ImageTextMatchingState extends State<ImageTextMatching> with TickerProviderStateMixin{

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  
  QuizModelConfig quizModelConfig = QuizModelConfig();

  List<QuizModelStems> stemsData = [];
  List<QuizModelOptions> optionsData = [];
  Duration? optionAudioDuration = const Duration(seconds: 1);


  /// 卡片的旋转角度
  double _angle = 0.0;
  double errIconScale = 1;
  double correctIconScale = 1;

  /// 偏向 0=错误 1=正确
  int errCorr = -1;
  bool cardIsOpacity = false;

  int currentIndex = -1;

  bool showCurrectWidget = false;

  /// 回答结果 是否正确
  bool answerResult = true;

  bool startMove = false;

  bool stemIsPlaying = false;
  bool optionIsPlaying = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  StreamSubscription<QuizStateType>? stateController;



  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    if(widget.data != null){
      logModel.exerciseId = widget.data?.uid;
      WidgetsBinding.instance.addPostFrameCallback((t) async{
        logModel.startTime = DateTime.now();
        if(mounted) widget.listener?.onStep?.call(logModel);
        stateListener();
        await setParamData();
        nextStem();
      });
    }
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.stop();

        _angle = 0;
        errIconScale = 1;
        correctIconScale = 1;
        cardIsOpacity = false;
        showCurrectWidget = false;
        stemIsPlaying = false;
        optionIsPlaying = false;

        if (mounted) setState(() {});
        
      } 
    });
  }
  
  @override
  void dispose() {
    audioPlayerEx.dispose();
    stateController?.cancel();
    super.dispose();
  }

  Future<void> setParamData() async{
    quizModelConfig = widget.data?.config??QuizModelConfig();
    stemsData.clear();
    optionsData.clear();
    List<QuizModelStems?> stems = widget.data?.stems??[];
    List<QuizModelOptions?> options = widget.data?.options??[];

    int lenght = min(options.length, stems.length);
    for(int i = 0; i < lenght; i++){
      if(stems[i] == null) continue;
      if(options[i] == null) continue;
      stemsData.add(stems[i]!);
      optionsData.add(options[i]!);
      
    }

  }

  Future<void> nextStem() async{
    bool isDemo = QuizPlayConfig.of(context).isDemo;
    double playSpeed = QuizPlayConfig.of(context).playSpeed;
    if(currentIndex + 1 > stemsData.length - 1) {
      // 一共有 stemsData.length 个题
      int totalQuestions = stemsData.length;
      // 错误次数
      int totalErrors = errorCount;
      
      // 计算正确答案数量
      int correctAnswers = totalQuestions - totalErrors;
      
      // 计算分数：(正确答案数 / 总题数) * 100，四舍五入到整数
      int score = ((correctAnswers / totalQuestions) * 100).round();

      // 确保分数不低于0
      score = score < 0 ? 0 : score;

      logModel.endTime = DateTime.now();
      widget.listener?.onFinish?.call(logModel);
      return;
    }
    await Future.delayed(const Duration(milliseconds: 200));
    _angle = 0;
    errIconScale = 1;
    correctIconScale = 1;
    cardIsOpacity = false;
    showCurrectWidget = false;
    errCorr = -1;
    answerResult = true;
    startMove = false;
    
    currentIndex++;

    logStep = QuizLogStepModel(
      startTime: DateTime.now(),
      details: QuizLogStepDetails(
        target: stemsData[currentIndex].text == optionsData[currentIndex].text ? "true" : "false", 
        pool: [stemsData[currentIndex].text??"", optionsData[currentIndex].text??""],
      ),
    );

    if(mounted) setState(() {});
  
    if(quizModelConfig.isOptionAudioPermitted && !isDemo){
      optionAudioDuration = await PlayAudioUtils.getAudioDuration(
        initSpeed: playSpeed,
        audioUrl: optionsData[currentIndex].audioUrl,
        audioFileUrl: optionsData[currentIndex].audioFileUrl,
      );
    }
    if(mounted) setState(() {});
    await Future.delayed(const Duration(milliseconds: 200));
    playOptionAudio();
  }

  void playOptionAudio({void Function()? onRes}){
    if(quizModelConfig.isOptionAudioPermitted){
      stemIsPlaying = false;
      optionIsPlaying = true;
      if(mounted) setState(() {});
      _playNetAudio(
        optionsData[currentIndex].audioFileUrl, 
        optionsData[currentIndex].audioUrl, 
        onRes: (){
          optionIsPlaying = false;
          if(mounted) setState(() {});
          onRes?.call();
        },
      );
    }else{
      onRes?.call();
    }
  }

  void playStemAudio({void Function()? onRes, bool isTip = false}){
    optionIsPlaying = false;
    if(QuizPlayConfig.of(context).isDemo){
      onRes?.call();
      return;
    }
    if(!mounted) {
      onRes?.call();
      return;
    }
    
    stemIsPlaying = true;
    if(mounted) setState(() {});

    audioPlayerEx.playFileOrNetSync(
      url: stemsData[currentIndex].audioUrl,
      filePath: stemsData[currentIndex].audioFileUrl,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_){
      stemIsPlaying = false;
      if(mounted) setState(() {});
      if(isTip){
        Future.delayed(const Duration(milliseconds: 500), (){
          onRes?.call();
        });
      }else{
        onRes?.call();
      }
    }).catchError((e){
      stemIsPlaying = false;
      if(mounted) setState(() {});
      if(isTip){
        Future.delayed(const Duration(milliseconds: 500), (){
          onRes?.call();
        });
      }else{
        onRes?.call();
      }
    });

  }

  void _playNetAudio(
    String? filePath, 
    String? audio, 
    {void Function()? onRes,
    }
  ){
    if(QuizPlayConfig.of(context).isDemo){
      onRes?.call();
      return;
    }
    if(!mounted) {
      onRes?.call();
      return;
    }
    audioPlayerEx.playFileOrNetSync(
      url: audio,
      filePath: filePath,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_){
      onRes?.call();
    }).catchError((e){
      onRes?.call();
    });
  }

  void _onPanStart(){
    if(quizModelConfig.stemAudio??true){
      playStemAudio();
    }
    _angle = 0.0;
    startMove = true;
    if(mounted) setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details){
    // 根据水平位移计算倾斜角度，最大倾斜角度限制为_maxAngle
    _angle = (_angle + details.delta.dx / 600.0).clamp(-0.5, 0.5);
    // 根据角度计算图标缩放
    errIconScale = _angle < 0 ? 1 + _angle.abs() : 1 - _angle.abs();
    if(errIconScale <= 1) errIconScale = 1;
    if(errIconScale >= 1.5) errIconScale = 1.5;
    correctIconScale = _angle > 0 ? 1 + _angle.abs() : 1 - _angle.abs();
    if(correctIconScale <= 1) correctIconScale = 1;
    if(correctIconScale >= 1.5) correctIconScale = 1.5;
    if(_angle < -0.25){
      errCorr = 0;
    }else if(_angle > 0.25){
      errCorr = 1;
    }else{
      errCorr = -1;
    }

    if(mounted) setState(() {});
  }

  void _onPanEnd({bool isTip = false}){
    startMove = false;
    if(mounted) setState(() {});
    if(errCorr == -1){
      animTo(
        onUpdate: (value) {
          _angle = _angle * (1 - value);
          errIconScale = errIconScale * (1 - value) + value;
          correctIconScale = correctIconScale * (1 - value) + value;
          if(mounted) setState(() {});
        },
      );
      return;
    }
    cardIsOpacity = true;
    if(mounted) setState(() {});
    animTo(
      milliseconds: 1000,
      onUpdate: (value) {
        double r = errCorr == 0 ? -1.5 : 1.5;
        _angle = _angle * (1 - value) + (r * value);
        errIconScale = errIconScale * (1 - value) + value;
        correctIconScale = correctIconScale * (1 - value) + value;
        if(mounted) setState(() {});
      },
      onCompleted: () {
        showCurrectWidget = true;
        if(mounted) setState(() {});
        playReslut(
          isTip: isTip,
          onRes: () {
            nextStem(); 
          },
        );
      },
    );
    
  }


  Future<void> playReslut({void Function()? onRes, bool isTip = false}) async{

    if(errCorr == 0){
      if(!(optionsData[currentIndex].isAnswer??true)){
        answerResult = true;
        if(mounted) setState(() {});
        await AssetAudioUtils.playBingo();
        onRes?.call();
      }else{
        answerResult = false;
        if(mounted) setState(() {});
        errorCount++;
        widget.listener?.onErrorCount?.call(errorCount);
        await AssetAudioUtils.playErr();
        onRes?.call();
      }
    }else{
      if(optionsData[currentIndex].isAnswer??false){
        answerResult = true;
        if(mounted) setState(() {});
        await AssetAudioUtils.playBingo();
        onRes?.call();
      }else{
        answerResult = false;
        if(mounted) setState(() {});
        errorCount++;
        widget.listener?.onErrorCount?.call(errorCount);
        await AssetAudioUtils.playErr();
        onRes?.call();
      }
    }

    logStep.endTime = DateTime.now();
    logStep.trigger = isTip ? QuizLogTrigger.click : QuizLogTrigger.swipe;
    logStep.details?.match = errCorr == 0 ? "false" : "true";
    logStep.details?.pool = [stemsData[currentIndex].text??"", optionsData[currentIndex].text??""];
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);
    
  }

  void animTo({void Function(double)? onUpdate, void Function()? onCompleted, int milliseconds = 200}) async{ 
    final AnimationController matchController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: milliseconds),
    );

    matchController.addListener(() {
      if(mounted){
        onUpdate?.call(matchController.value);
      }
    });

    matchController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        matchController.dispose();
        onCompleted?.call();
      }
    });
    matchController.forward();
  }


  @override
  Widget build(BuildContext context) {
    if(widget.data == null) return Container();
    if(currentIndex == -1) return Container();

    Widget buildIconWidget(bool left){
      String image = "assets/images/check_contained.png";
      if(left){
        image = "assets/images/x_circle_contained.png";
      }
      return Image.asset(
        image,
        package: "quiz_play",
        width: 180.wMin,
        height: 180.wMin,
      );
    }

    Widget buildStemWidget(){
      if(quizModelConfig.stemIsText){
        return Container(
          width: 480.wMin,
          alignment: Alignment.center,
          margin: EdgeInsets.only(bottom: 50.wMin),
          color: Colors.transparent,
          constraints: BoxConstraints(
            minHeight: 200.wMin,
          ),
          child: Column(
            children: [
              Visibility(
                visible: quizModelConfig.isStemAudioPermitted,
                child: PlayIconButton(
                  playing: stemIsPlaying,
                  testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${currentIndex}',
                  testLabel: stemsData[currentIndex].text ?? "",
                  onTap: () {
                    playStemAudio();
                  },
                ),
              ),
              AutoSizeText(
                stemsData[currentIndex].text??"",
                minFontSize: 6,
                maxLines: 3,
                textAlign: TextAlign.center,
                wrapWords: false,
                style: TextStyle(
                  fontSize: 96.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ],
          ),
        );
      }
      return TipsImageWidget(
        path: stemsData[currentIndex].imageUrl??"",
        filePath: stemsData[currentIndex].imageFileUrl??"",
        width: 480.wMin,
        height: 480.wMin,
        showTrumpet: quizModelConfig.isStemAudioPermitted,
        lightEffect: startMove,
        borderLight: startMove,
        playing: stemIsPlaying,
        glossList: stemsData[currentIndex].gloss,
      );
    }

    Widget buildOptionWidget(){
      
      Widget wave = TestBoxWidget(
        id: '${widget.data?.type ?? 'unknown'}_match_item_${currentIndex}',
        label: optionsData[currentIndex].text ?? '',
        child: GestureDetector(
          onTap: () {
            playOptionAudio();
          },
          child: PlayAudioWaveWidget(
            key: ValueKey(optionIsPlaying),
            audioDuration: optionAudioDuration,
            playing: optionIsPlaying,
          ),
        ),
      );

      Widget audioIcon = PlayIconButton(
        size: 80.wMin,
        playing: optionIsPlaying,
        testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${currentIndex}',
        testLabel: optionsData[currentIndex].text ?? '',
        onTap: () {
          playOptionAudio();
        },
      );

      Widget text = Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width - 300.wMin,
        ),
        child: AutoSizeText(
          optionsData[currentIndex].text??"",
          textAlign: TextAlign.center,
          maxLines: 2,
          minFontSize: 6,
          style: TextStyle(
            fontSize: 60.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      

      return Container(
        child: Row(
          spacing: 20.wMin,
          mainAxisSize: MainAxisSize.min,
          children: [
            if(quizModelConfig.isOptionAudioPermitted) audioIcon,
            quizModelConfig.optionIsAudio ? wave : text,
          ],
        ),
      );
    }

    return Container(
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            ignoring: errCorr != -1,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 100),
              opacity: showCurrectWidget ? 0 : 1,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 24.wMin,
                children: [
                  SizedBox(
                    width: 440.wMin + 440.wMin + 180.wMin + 180.wMin,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          child: TapScaleWidget(
                            onTap: () {
                              if(errCorr != -1) return;
                              errCorr = 0;
                              if(mounted) setState(() {});
                              _onPanEnd(isTip: true);
                            },
                            testId: '${widget.data?.type ?? 'unknown'}_match_item_${0}',
                            testLabel: '错误',
                            scale: 1.2,
                            child: Transform.scale(
                              scale: errIconScale,
                              child: buildIconWidget(true),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          child: TapScaleWidget(
                            onTap: () {
                              if(errCorr != -1) return;
                              errCorr = 1;
                              if(mounted) setState(() {});
                              _onPanEnd(isTip: true);
                            },
                            testId: '${widget.data?.type ?? 'unknown'}_match_item_${1}',
                            testLabel: '正确',
                            scale: 1.2,
                            child: Transform.scale(
                              scale: correctIconScale,
                              child: buildIconWidget(false),
                            ),
                          ),
                        ),
                        Transform.rotate(
                          angle: _angle,
                          alignment: const Alignment(0, 4),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 300),
                            opacity: cardIsOpacity ? 0 : 1,
                            child: TestBoxWidget(
                              id: '${widget.data?.type ?? 'unknown'}_swipe_area',
                              label: '滑动区域',
                              child: GestureDetector(
                                onHorizontalDragStart: (details) => _onPanStart(),
                                onHorizontalDragUpdate: (details) => _onPanUpdate(details),
                                onHorizontalDragEnd: (details) => _onPanEnd(),
                                child: buildStemWidget(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  buildOptionWidget(),
                ],
              ),
            ),
          ),
          SuccessfulPairingWidget(
            width: 400.wMin,
            height: 400.wMin,
            scale: showCurrectWidget,
            success: answerResult,
          ),
        ],
      ), 
    );
  }
}
