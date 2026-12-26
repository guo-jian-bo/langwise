import 'dart:async';
import 'dart:io';

import 'package:common_utils/common_utils.dart';
import 'package:eval/eval.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/play_icon_button.dart';
import '../component/ripple_wave_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/quiz_audio_player.dart';
import '../utils/toast_utils.dart';
import '../utils/utils.dart';
import '../utils/wav_file_writer.dart';

class PronunciationAssessment extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 发音评测
  const PronunciationAssessment({super.key, this.data, this.listener});
  
  @override
  State<StatefulWidget> createState() => PronunciationAssessmentState();
}

class PronunciationAssessmentState extends State<PronunciationAssessment> {
  /// 操作日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  QuizModelConfig quizModelConfig = QuizModelConfig();
  List<QuizModelStems> allStems = [];
  int currentIndex = -1;
  GlobalKey<RippleWavePlusState> rippleWaveKey = GlobalKey();
  bool recordIsDisable = false;
  List<AssSubtitle> stemList = [];
  bool isStemPlaying = false;

  bool isEvalErr = false;

  /// 总错误次数
  int totalErrorCount = 0;

  final QuizPlayAudioPlayer audioPlayer = QuizPlayAudioPlayer();
  StreamSubscription<Duration>? _positionSubscription;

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
        if(!QuizPlayConfig.of(context).isDemo){
          QuizPermissionUtils.microphone(context).then((e){
            if(e){
              Future.delayed(const Duration(milliseconds: 500), () {
                logModel.startTime = DateTime.now();
                if(mounted) widget.listener?.onStep?.call(logModel);
                initAudio();
                playStemAudio();
                stateListener();
              });
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    unawaited(audioPlayer.dispose());
    stateController?.cancel();
    super.dispose();
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      isPause = state == QuizStateType.pauseAllState;
      if (mounted) setState(() {});
      if (state == QuizStateType.pauseAllState) {
        try {
          await audioPlayer.stop();
          rippleWaveKey.currentState?.stopARecordOnly();
          rippleWaveKey.currentState?.resetAnimationState();
          isStemPlaying = false;
          isEvalErr = false;
          if (mounted) setState(() {}); 
        } catch (_) {}
        
      } else if (state == QuizStateType.resumeAllState) {
        playStemAudio();
      }
    });
  }


  Future<void> initAudio() async{
    await _positionSubscription?.cancel();
    _positionSubscription = audioPlayer.onPositionChanged.listen((duration) {
      if (stemList.isNotEmpty) {
        int mill = duration.inMilliseconds;
        for (int i = 0; i < stemList.length; i++) {
          if (mill >= stemList[i].startTime && mill <= stemList[i].endTime) {
            stemList[i].isRead = true;
          } else {
            stemList[i].isRead = false;
          }
        }
        if (mounted) setState(() {});
      }
    });
  }

  void setParamData() {
    if (widget.data == null) return;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if (stems == null) return;
    if (stems.isEmpty) return;
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    allStems.clear();
    for (int i = 0; i < stems.length; i++) {
      if (stems[i] == null) continue;

      // stems[i]!.text = "Saturn is the sixth, planet from the sun Saturn is the sixth, planet from the sun Saturn is the sixth, planet from the sun.";
      // stems[i]!.textAss = "Dialogue: 0,0:00:00.32,0:00:03.66,en,,0,0,0,,{\\k68}Saturn{\\k28}is{\\k20}the{\\k44}sixth{\\k52},planet{\\k24}from{\\k20}the{\\k74}Sun.";
      // stems[i]!.audioUrl = "http://track.timelywise.cn/knowledge/en/definition/4rgwFsAgUHZqi67mogKiJMRgVfNyNqMOecWcdITOFQg8FSsP.mp3?auth_key=1746767281-e3k19bdtkpx1-0-9ce7d778f218e63e24ef859939ed4611";

      // stems[i]!.audioUrl = "";

      allStems.add(stems[i]!);
    }
    if (allStems.isEmpty) return;
    initStem();
    
  }

  void initStem() {
    currentIndex++;
    if (currentIndex > allStems.length - 1) {
      logModel.endTime = DateTime.now();
      widget.listener?.onFinish?.call(logModel);
      return;
    }
    stemList.clear();
    List<AssSubtitle> subtitleList =
        KaraokeSubtitlesUtils.parseKaraokeSubtitles(allStems[currentIndex].textAss ?? "");
    stemList = subtitleList;

    if (mounted) setState(() {});
  }

  Future<void> playStemAudio() async{
    if(QuizPlayConfig.of(context).isDemo) return;
    recordIsDisable = true;
    isStemPlaying = true;
    if (mounted) setState(() {});
    if(isPause || !mounted) return;

    await audioPlayer.setAudioContext();
    
    playAudio(
      data: allStems[currentIndex],
      playFinish: () {
        isStemPlaying = false;
        if (mounted) setState(() {});
        if(isPause || !mounted) return;
        
        rippleWaveKey.currentState?.startRecord(onStart: () {
          // log
          logStep = QuizLogStepModel(
            startTime: DateTime.now(),
            mode: QuizLogMode.similarity,
            trigger: QuizLogTrigger.voice,
            details: QuizLogStepDetails(
              target: allStems[currentIndex].text,
            ),
          );
        });
      },
    );
  }

  Future<void> playAudio({
    required QuizModelStems data,
    void Function()? playFinish,
  }) async {
    if (!(quizModelConfig.stemAudio ?? true)) {
      playFinish?.call();
      return;
    }

    if ((ObjectUtil.isEmpty(data.audioUrl) && ObjectUtil.isEmpty(data.audioFileUrl))) {
      playFinish?.call();
      return;
    }

    _playNetAudio(
      data.audioFileUrl,
      data.audioUrl,
      onRes: playFinish,
    );
  }

  void _playNetAudio(
    String? filePath,
    String? audio, {
    void Function()? onRes,
  }) {
    if (!mounted) return;
    isStemPlaying = true;
    if (mounted) setState(() {});
    try {
      audioPlayer.playFileOrNetSync(
        filePath: filePath,
        url: audio,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      ).then((_){
        isStemPlaying = false;
        if (mounted) setState(() {});
        onRes?.call();
      });
    } catch (e) {
      isStemPlaying = false;
      if (mounted) setState(() {});
      onRes?.call();
    }
    
  }


  Future<void> successFun() async {
    await Future.delayed(const Duration(seconds: 1));
    if (isPause) return;
    // 使用RippleWavePlus中的方法重置动画状态
    rippleWaveKey.currentState?.resetAnimationState();
    initStem();
    playStemAudio();
  }

  Future<void> successErr() async{
    if (isPause) return;
    isEvalErr = true;
    if (mounted) setState(() {});
    rippleWaveKey.currentState?.handleEvalCompleted(false);

    if (Platform.isWindows) {
      try {
        await audioPlayer.stop();
      } catch (_) {}
      await QuizPlayAudioPlayer.playAssetOnce(
        assetPath: "audios/error_audio_0.wav",
        prefix: "packages/quiz_play/assets/",
        volume: 0.4,
      );
    } else {
      await AssetAudioUtils.playErr();
    }

    if (isPause) return;
    isEvalErr = false;
    if (mounted) setState(() {});
    await Future.delayed(const Duration(milliseconds: 500));
    if (isPause) return;
    totalErrorCount++;
    widget.listener?.onErrorCount?.call(totalErrorCount);
    // 使用RippleWavePlus中的方法重置动画状态
    rippleWaveKey.currentState?.resetAnimationState();

    await Future.delayed(const Duration(milliseconds: 500));

    playStemAudio();
    // return;


    // if (errorOpportunity > 0) {
    //   playStemAudio();
    //   return;
    // }

    // initStem();
    // playStemAudio();
  }

  Future<void> _onEvalCallback(String pcmPath, String wavPath, int sampleRate) async {
    if (isPause) return;
    if (ObjectUtil.isEmptyString(pcmPath) ||
        ObjectUtil.isEmptyString(wavPath) ||
        ObjectUtil.isEmptyString(allStems[currentIndex].text)) {
      ToastUtils.showToast("出错了");
      return;
    }

    logStep.endTime = DateTime.now();

    WavFileWriter writer = WavFileWriter(File(wavPath), sampleRate, 1, 16);
    await writer.initialize();
    await writer.appendAudioData(File(pcmPath).readAsBytesSync());
    writer.close();
    if (isPause) return;

    EvalEntity evalEntity = EvalEntity(
      content: allStems[currentIndex].text!,
      apiType: EvalApiType.typeVoiceEval,
      audioFilePath: wavPath,
    );

    AudioEvalUtil().start(evalEntity, sampleRate: sampleRate, listener: (result) async{
      if (isPause) return;
      if (result.type == EvalEventType.waitResult) {
        rippleWaveKey.currentState?.startLikeLoading(true);
      } else if (result.type == EvalEventType.evalResult) {
        rippleWaveKey.currentState?.startLikeLoading(false);
        final double score = EvalResultUtils.getScore(result.resultEntity);
        logStep.details?.similarity = score;
        logModel.steps.add(logStep.copyWith());
        widget.listener?.onStep?.call(logModel);
        final bool needLike = EvalResultUtils.needLike(
          score, 
          passScore: QuizPlayConfig.of(context).oralEvaluationConfig.passScore,
        );
        if (needLike) {

          rippleWaveKey.currentState?.handleEvalCompleted(needLike);
          if (Platform.isWindows) {
            try {
              await audioPlayer.stop();
            } catch (_) {}
            await QuizPlayAudioPlayer.playAssetOnce(
              assetPath: "audios/success_audio.wav",
              prefix: "packages/quiz_play/assets/",
              volume: 0.8,
            );
          } else {
            await AssetAudioUtils.playBingo();
          }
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
    if (currentIndex == -1 || currentIndex > allStems.length - 1) return Container();
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;



    Widget imageWidget() {
      if (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText) {
        return TipsVideoWidget(
          width: 360.wMin,
          height: 360.wMin,
          posterPath: (allStems[currentIndex].imageUrl?.trim().isNotEmpty ?? false) ? allStems[currentIndex].imageUrl!.trim() : "",
          videoPath: allStems[currentIndex].video?.videoFileUrl ?? allStems[currentIndex].video?.videoUrl ?? "",
          autoPlayMuted: allStems[currentIndex].video?.isMute ?? false,
          hideCenterPlayButtonUntilFirstPlay: false,
          onWillPlay: () async {
            if (recordIsDisable) return;
            await audioPlayer.stop();
          },
          onPlayingChanged: (playing) {
            isStemPlaying = playing;
            if (mounted) setState(() {});
          },
        );
      }
      return TipsImageWidget(
        width: 360.wMin,
        height: 360.wMin,
        path: allStems[currentIndex].imageUrl ?? "",
        filePath: allStems[currentIndex].imageFileUrl ?? "",
        showTrumpet: (quizModelConfig.isImageText || quizModelConfig.stemIsImage) && quizModelConfig.isStemAudioPermitted,
        playing: isStemPlaying,
        testId: '${widget.data?.type ?? 'unknown'}_record_button_${currentIndex}',
        testLabel: allStems[currentIndex].text ?? "",
        onTap: recordIsDisable
            ? null
            : () {
                if (recordIsDisable) return;
                playStemAudio();
              },
      );
    }

    return SizedBox(
      height: double.infinity,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Visibility(
            visible: quizModelConfig.isStemAudioPermitted && (!quizModelConfig.isImageText && !quizModelConfig.stemIsImage),
            child: PlayIconButton(
              playing: isStemPlaying,
              testId: '${widget.data?.type ?? 'unknown'}_record_button_${currentIndex}',
              testLabel: allStems[currentIndex].text ?? "",
              onTap: recordIsDisable
                  ? null
                  : () {
                      if (recordIsDisable) return;
                      playStemAudio();
                    },
            ),
          ),
          Visibility(
            visible: quizModelConfig.isImageText || quizModelConfig.stemIsImage || quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText,
            child: Container(
              margin: EdgeInsets.only(top: 32.wMin),
              child: imageWidget(),
            ),
          ),
          SizedBox(height: 32.wMin),
          Visibility(
            visible: quizModelConfig.isImageText || quizModelConfig.stemIsText,
            child: ErrShakeWidget(
              shake: isEvalErr,
              shakeOffset: 5,
              scaleOneTime: false,
              shakeCount: 3,
              showAnimation: true,
              shakeDuration: const Duration(milliseconds: 300),
              scale: false,
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 64.wMin,
                    color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  children: [
                    if (stemList.isNotEmpty)
                      ...List.generate(stemList.length, (index) {
                        return WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: AnimatedContainer(
                            margin: EdgeInsets.symmetric(horizontal: 8.wMin),
                            duration: const Duration(milliseconds: 50),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6.wMin),
                              color: stemList[index].isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : null,
                            ),
                            child: Text(
                              stemList[index].text,
                              style: TextStyle(
                                fontSize: 64.wMin,
                                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      }),
                    if (stemList.isEmpty)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 50),
                          padding: EdgeInsets.symmetric(horizontal: 24.wMin),
                          child: Text(
                            allStems[currentIndex].text ?? "",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 64.wMin,
                              color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          RippleWavePlus(
            key: rippleWaveKey,
            isPause: isPause,
            spreadSize: 400.wMin,
            childSize: 150.wMin,
            iconSize: 100.wMin,
            testId: '${widget.data?.type ?? 'unknown'}_record_button_${currentIndex}',
            testLabel: allStems[currentIndex].text ?? "",
            disable: recordIsDisable,
            onStartTalking: (p0) {
              if (mounted) setState(() {});
            },
            onEvalCallback: _onEvalCallback,
          ),
        ],
      ),
    );
  }
}
