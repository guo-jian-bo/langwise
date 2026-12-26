import 'dart:async';
import 'dart:io';
import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:common_utils/common_utils.dart';
import 'package:eval/eval.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/play_icon_button.dart';
import '../component/ripple_wave_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/toast_utils.dart';
import '../utils/utils.dart';

class SpellingSpeak extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 拼读拆解
  const SpellingSpeak({super.key, this.data, this.listener});

  @override
  State<StatefulWidget> createState() => SpellingSpeakState();
}

class SpellingSpeakState extends State<SpellingSpeak> {

  /// 日志
  QuizLogModel logModel = QuizLogModel();

  QuizLogStepModel logStep = QuizLogStepModel();

  
  QuizModelConfig quizModelConfig = QuizModelConfig();
  GlobalKey<RippleWavePlusState> rippleWaveKey = GlobalKey();
  bool recordIsDisable = false;

  String? audio;
  String? audioFile;
  String image = "";
  String imageFile = "";
  String stemText = "";
  List<_SpellingSpeakData> optionList = [];
  int currentOptionIndex = -1;
  bool isReadOption = false;
  bool stemPlaying = false;

  /// 一共错误的次数
  int totalErrorCount = 0;

  bool lastAudioSpker = false;

  bool lastCompleted = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  /// 状态控制
  StreamSubscription<QuizStateType>? stateController;
  bool isPause = false;

  @override
  void initState() {
    super.initState();
    if (widget.data != null) {
      logModel.exerciseId = widget.data?.uid;
      logModel.mode = QuizLogMode.similarity;
      setParamData();
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if(QuizPlayConfig.of(context).isDemo){
          initStem();
        }else{
          QuizPermissionUtils.microphone(context).then((e){
            if(e){
              initStem();
              stateListener();
            }
          });
        }
      
    });
    }
    
  }

  @override
  void dispose() {
    audioPlayerEx.dispose();
    stateController?.cancel();
    super.dispose();
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      isPause = state == QuizStateType.pauseAllState;
      if (mounted) setState(() {});
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.stop();
        for(int i = 0; i < optionList.length; i++) {
          optionList[i].isErr = false;
        }
        rippleWaveKey.currentState?.stopARecordOnly();
        rippleWaveKey.currentState?.resetAnimationState();
        stemPlaying = false;
        recordIsDisable = false;
        if (mounted) setState(() {});
        
      } else if (state == QuizStateType.resumeAllState) {
        recordIsDisable = true;
        if(mounted) setState(() {});
        if(currentOptionIndex == -1){
          playStemAudio();
        }else{
          playOptionAudio(isAdd: false, isNext: false);
        }
        
      }
    });
  }

  

  void setParamData() {
    if (widget.data == null) return;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if (stems == null) return;
    if (stems.isEmpty) return;
    QuizModelStems? stem = stems.first;
    if (stem == null) return;
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    audio = stem.audioUrl;
    audioFile = stem.audioFileUrl;
    image = stem.imageUrl ?? "";
    imageFile = stem.imageFileUrl ?? "";
    stemText = stem.text ?? "";
    List<QuizModelOptions?>? options = widget.data?.options;
    if (options == null) return;
    optionList.clear();
    for (int i = 0; i < options.length; i++) {
      if (options[i] == null) return;
      optionList.add(_SpellingSpeakData(
        text: options[i]!.text ?? "",
        audio: options[i]!.audioUrl,
        audioFile: options[i]!.audioFileUrl,
      ));
    }
  }

  Future<void> initStem() async{
    await Future.delayed(const Duration(milliseconds: 500));
    recordIsDisable = true;
    if(mounted) setState(() {});
    logModel.startTime = DateTime.now();
    if(mounted) widget.listener?.onStep?.call(logModel);
    playStemAudio();
  }

  Future<void> playStemAudio() async {
    if(QuizPlayConfig.of(context).isDemo) return;
    if ((audio == "" && audioFile == "") || !(quizModelConfig.stemAudio ?? true)) {
      playOptionAudio();
      isReadOption = true;
      if (mounted) setState(() {});
      return;
    }

    if(isPause) return;

    
    stemPlaying = true;
    if (mounted) setState(() {});
    playNetAudio(
      audioFile,
      audio,
      onRes: () {
        stemPlaying = false;
        if (mounted) setState(() {});
        Future.delayed(const Duration(milliseconds: 500), () {
          isReadOption = true;
          if (mounted) setState(() {});
          playOptionAudio();
        });
      },
    );
  }

  Future<void> playOptionAudio({bool isNext = true, bool isAdd = true}) async {
    
    if(isPause) return;
    if (isNext) {
      if (currentOptionIndex + 1 > optionList.length - 1) {
        if (!lastAudioSpker) {
          isReadOption = false;
          lastAudioSpker = true;
          if (mounted) setState(() {});
          playStemPlayAudio(onRes: () {
            if(isPause) return;
            rippleWaveKey.currentState?.startRecord(onStart: () {
              logStep = QuizLogStepModel(
                startTime: DateTime.now(),
                mode: QuizLogMode.similarity,
                trigger: QuizLogTrigger.voice,
                details: QuizLogStepDetails(
                  target: stemText,
                ),
              );
            });
          });
        } else {

          // 一共有 optionList.length 个题 每个题 有三次错误机会 
          // 计算分数：总题数 * 100 - (错误次数 / 总可能错误次数) * 100
          // 每个题最多3次错误机会，所以总可能错误次数 = optionList.length * 3
          int totalQuestions = optionList.length;
          int maxPossibleErrors = totalQuestions * 3;
          
          // 计算分数：基础分数100分，根据错误百分比扣分
          double errorPercentage = totalErrorCount / maxPossibleErrors;
          int score = (100 * (1 - errorPercentage)).round();
      
          // 确保分数不低于0
          score = score < 0 ? 0 : score;

          logModel.endTime = DateTime.now();
          widget.listener?.onFinish?.call(logModel);

        }
        if(isAdd) {
          currentOptionIndex++;
        }
        
        return;
      }
      if(isAdd) {
        currentOptionIndex++;
      }
      
    }
    if (mounted) setState(() {});

    if(lastAudioSpker){

      playStemPlayAudio(onRes: () {
        if(isPause) return;
        rippleWaveKey.currentState?.startRecord(onStart: () {
          logStep = QuizLogStepModel(
            startTime: DateTime.now(),
            mode: QuizLogMode.similarity,
            trigger: QuizLogTrigger.voice,
            details: QuizLogStepDetails(
              target: stemText,
            ),
          ); 
        });
      });
    }else{
      if (!(quizModelConfig.optionAudio ?? true)) {
        if(isPause) return;
        rippleWaveKey.currentState?.startRecord(onStart: () {
          logStep = QuizLogStepModel(
            startTime: DateTime.now(),
            mode: QuizLogMode.similarity,
            trigger: QuizLogTrigger.voice,
            details: QuizLogStepDetails(
              target: optionList[currentOptionIndex].text,
            ),
          ); 
        });
        return;
    }
    playNetAudio(
      optionList[currentOptionIndex].audioFile,
      optionList[currentOptionIndex].audio,
      onRes: () {
        Future.delayed(const Duration(milliseconds: 500), () {
          if(isPause) return;
          rippleWaveKey.currentState?.startRecord(onStart: () {
            logStep = QuizLogStepModel(
              startTime: DateTime.now(),
              mode: QuizLogMode.similarity,
              trigger: QuizLogTrigger.voice,
              details: QuizLogStepDetails(
                target: optionList[currentOptionIndex].text,
              ),
            ); 
          });
        });
      },
    );
    }

    
  }

  void playNetAudio(String? filePath, String? audio, {void Function()? onRes}) {
    if (!mounted) return;
    if(QuizPlayConfig.of(context).isDemo) {
      onRes?.call();
      return;
    }
    if (!quizModelConfig.isStemAudioPermitted) {
      onRes?.call();
      return;
    }
    try {
      audioPlayerEx.playFileOrNetSync(
        filePath: filePath,
        url: audio,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      ).then((_){
        if (mounted) setState(() {});
        onRes?.call();
      }).catchError((e){
        if (mounted) setState(() {});
        onRes?.call();
      });
    } catch (e) {
      if (mounted) setState(() {});
      onRes?.call();
    }
  }

  void playStemPlayAudio({void Function()? onRes}) {
    if(QuizPlayConfig.of(context).isDemo) {
      onRes?.call();
      return;
    }
    try {
      audioPlayerEx.playFileOrNetSync(
        filePath: audioFile,
        url: audio,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      ).then((_){
        if (mounted) setState(() {});
        onRes?.call();
      }).catchError((e){
        if (mounted) setState(() {});
        onRes?.call();
      });
    } catch (e) {
      if (mounted) setState(() {});
      onRes?.call();
    }
  }

  Future<void> successFun() async {
    await AssetAudioUtils.playBingo();
    if (isPause) return;
    await Future.delayed(const Duration(seconds: 1));
    rippleWaveKey.currentState?.handleEvalCompleted(false);
    playOptionAudio();
  }

  Future<void> successErr() async {
    if (isPause) return;
    if(lastAudioSpker){
      for(int i = 0; i < optionList.length; i++) {
        optionList[i].isErr = true;
      }
    }else{
      optionList[currentOptionIndex].isErr = true;
    }
    
    rippleWaveKey.currentState?.handleEvalCompleted(false);
    if (mounted) setState(() {});
    await AssetAudioUtils.playErr();

    if (isPause) return;
    if(lastAudioSpker){
      for(int i = 0; i < optionList.length; i++) {
        optionList[i].isErr = false;
      }
    }else{
      optionList[currentOptionIndex].isErr = false;
    }
    if (mounted) setState(() {});
    totalErrorCount++;
    widget.listener?.onErrorCount?.call(totalErrorCount);
    playOptionAudio(isNext: false);
  }

  Future<void> _onEvalCallback(String pcmPath, String wavPath, int sampleRate) async {
    if (isPause) return;
    String evalText = "";
    if (lastAudioSpker) {
      evalText = stemText;
    } else {
      evalText = optionList[currentOptionIndex].text;
    }

    if (ObjectUtil.isEmptyString(pcmPath) ||
        ObjectUtil.isEmptyString(wavPath) ||
        ObjectUtil.isEmptyString(evalText)) {
      ToastUtils.showToast("出错了");
      return;
    }

    logStep.endTime = DateTime.now();

    /// 放大播放音量
    await EvalUtil.convertPcmToWav(File(pcmPath).readAsBytesSync(), wavPath, sampleRate, 1, 2.5);

    EvalEntity evalEntity = EvalEntity(
      content: evalText,
      apiType: EvalApiType.typeVoiceEval,
      audioFilePath: wavPath,
    );

    AudioEvalUtil().start(evalEntity, sampleRate: sampleRate, listener: (result) {
      if (isPause) return;
      if (result.type == EvalEventType.waitResult) {
        rippleWaveKey.currentState?.startLikeLoading(true);
      } else if (result.type == EvalEventType.evalResult) {
        rippleWaveKey.currentState?.startLikeLoading(false);
        final double score = EvalResultUtils.getScore(result.resultEntity);

        logStep.details?.similarity = score;
        logModel.steps.add(logStep.copyWith());
        widget.listener?.onStep?.call(logModel);

        bool needLike = EvalResultUtils.needLike(score, passScore: QuizPlayConfig.of(context).oralEvaluationConfig.passScore);
        if (needLike) {

          rippleWaveKey.currentState?.handleEvalCompleted(needLike);
          successFun();
        } else {
          
          successErr();
        }
      } else {
        rippleWaveKey.currentState?.startLikeLoading(false);
        successErr();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data == null) return Container();

    Widget imageWidget() {
      return TipsImageWidget(
        width: 326.wMin,
        height: 326.wMin,
        path: image,
        filePath: imageFile,
        showTrumpet:
            (quizModelConfig.isImageText || quizModelConfig.stemIsImage) && quizModelConfig.isStemAudioPermitted,
        playing: stemPlaying,
        testId: '${widget.data?.type ?? 'unknown'}_record_button',
        testLabel: stemText,
        playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
        playTestLabel: stemText,
        onTap: recordIsDisable ? null : () {
          if(recordIsDisable) return;
          if (!quizModelConfig.isStemAudioPermitted) return;

          stemPlaying = true;
          if (mounted) setState(() {});
          playNetAudio(
            audioFile,
            audio,
            onRes: () {
              stemPlaying = false;
              if (mounted) setState(() {});
              playOptionAudio(isAdd: false, isNext: false);
            },
          );
        },
      );
    }

    // quizModelConfig.stemDisplay = "IMAGE_TEXT";
    // quizModelConfig.stemAudio = false;

    return SizedBox(
      height: double.infinity,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Visibility(
            visible: quizModelConfig.isImageText,
            child: imageWidget(),
          ),
          Visibility(
            visible: !(quizModelConfig.isImageText || quizModelConfig.stemIsImage) &&
                quizModelConfig.isStemAudioPermitted,
            child: PlayIconButton(
              playing: stemPlaying,
              testId: '${widget.data?.type ?? 'unknown'}_record_button',
              testLabel: stemText,
              onTap: recordIsDisable ? null : () {
                if(recordIsDisable) return;
                playNetAudio(
                  audioFile, audio,
                  onRes: () {
                    playOptionAudio(isAdd: false, isNext: false);
                  },
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(optionList.length, (index) {
              return ErrShakeWidget(
                shake: optionList[index].isErr,
                shakeOffset: 5,
                scaleOneTime: false,
                shakeCount: 3,
                showAnimation: true,
                shakeDuration: const Duration(milliseconds: 300),
                scale: false,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6.wMin),
                    color: index == currentOptionIndex ? const Color(0xFF60C6FF) : Colors.transparent,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 50),
                    padding: EdgeInsets.symmetric(horizontal: isReadOption ? 10.wMin : 0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6.wMin),
                      color: optionList[index].isErr && !lastAudioSpker ? Colors.red : Colors.transparent,
                    ),
                    child: Text(
                      optionList[index].text,
                      style: TextStyle(
                        fontSize: quizModelConfig.isImageText ? 64.wMin : 96.wMin,
                        color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          SizedBox(width: 90.wMin),
          RippleWavePlus(
            key: rippleWaveKey,
            isPause: isPause,
            spreadSize: 400.wMin,
            childSize: 150.wMin,
            iconSize: 100.wMin,
            testId: '${widget.data?.type ?? 'unknown'}_record_button',
            testLabel: stemText,
            disable: recordIsDisable,
            onEvalCallback: _onEvalCallback,
          ),
        ],
      ),
    );
  }
}

class _SpellingSpeakData {
  String text;
  String? audio;
  String? audioFile;
  bool isErr = false;

  _SpellingSpeakData({
    required this.text,
    this.audio,
    this.audioFile,
  });
}
