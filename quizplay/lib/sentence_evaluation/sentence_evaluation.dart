import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/utils/karaoke_subtitles_utils.dart';
import 'package:quiz_play/utils/oral_evaluation_service.dart';
import 'package:quiz_play/utils/toast_utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/microphone_widget.dart';
import '../component/play_icon_button.dart';
import '../component/quiz_next_button_widget.dart';
import '../component/tap_scale_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../models/sheng_tong_response_model.dart';
import '../utils/log_data_utils.dart';
import '../utils/oral_evaluation_utils.dart';
import '../utils/recording_server_utils.dart';
import '../utils/utils.dart';
import '../utils/wav_file_writer.dart';
import 'sentence_evaluation_fun.dart';
import 'sentence_evaluation_result_widget.dart';

Map<String, dynamic> test = {
  "uid": 400241,
  "type": "PRONUNCIATION_ASSESSMENT",
  "purpose": "LEARN",
  "contentList": [
    {
      "uid": 154672,
      "type": "EN_SENTENCE",
      "semanticId": 731846
    }
  ],
  "stems": [
    {
      "text": "My name is Judy.",
      "textAss": "Dialogue: 0,0:00:00.24,0:00:01.44,Default,,0,0,0,,{\\k25}My {\\k25}name {\\k16}is {\\k54}Judy.",
      "gloss": [
        {
          "lang": "zh",
          "text": "我叫朱迪。"
        }
      ],
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/9D9B06BEAF11DA51310AC159F2F34D2A.mp3?auth_key=1780846748-lhgn9x38mw8y-0-20fe7b640f2c360b938c9a44b5a241d1",
      "styleId": 10,
      "imageUrl": "https://img.timelywise.cn/knowledge/semantic/CC8282D92691F2412879603752D3B57C.webp?auth_key=1780846748-mkbs4748t27v-0-ef0a26c62db48c2e93123aa1488e889c",
      "imageKey": "knowledge/semantic/CC8282D92691F2412879603752D3B57C.webp",
      "imageMd5": "CC8282D92691F2412879603752D3B57C",
      "video": {
        "styleId": 10,
        "videoId": 1640065,
        "videoUrl": "https://video.timelywise.cn/video/generated/3DD16E73ECF739429AC93FCDCBAA9EA4.mp4?auth_key=1780846748-vkk36es28zby-0-08e7f213f80e73f640aa85169339adc3",
        "videoKey": "video/generated/3DD16E73ECF739429AC93FCDCBAA9EA4.mp4",
        "duration": 3.88,
        "startSeconds": 0.06,
        "endSeconds": 1.88,
        "md5": "3DD16E73ECF739429AC93FCDCBAA9EA4",
        "isMute": false,
        "firstFrameUrl": "https://img.timelywise.cn/knowledge/semantic/CC8282D92691F2412879603752D3B57C.webp?auth_key=1780846748-mkbs4748t27v-0-ef0a26c62db48c2e93123aa1488e889c",
        "firstFrameKey": "knowledge/semantic/CC8282D92691F2412879603752D3B57C.webp",
        "firstFrameMd5": "CC8282D92691F2412879603752D3B57C",
        "ass": "Dialogue: 0,0:00:00.56,0:00:01.95,Default,,0,0,0,,{\\k21}My{\\k33}name{\\k19}is{\\k66}Judy.",
        "translateAss": [
          {
            "lang": "zh",
            "text": "Dialogue: 0,0:00:00.56,0:00:01.95,Default,,0,0,0,,我叫Judy。"
          }
        ]
      }
    }
  ],
  "options": [],
  "config": {
    "uid": 1166,
    "stemDisplay": "IMAGE_TEXT",
    "optionDisplay": "TEXT",
    "preTeaching": null,
    "stemAudio": true,
    "optionAudio": false,
    "questionAudio": null,
    "inputMode": null,
    "highlight": null,
    "followSentence": null,
    "breakdownLevel": null,
    "optionCount": null,
    "errorCount": null
  },
  "guide": [
    {
      "lang": "en",
      "text": "Look at the picture and text, listen to the pronunciation, then record your voice to practice. Tap to listen again if needed."
    },
    {
      "lang": "zh",
      "text": "观察图片和文字，听标准发音后跟读录音练习。可重复点击收听发音。"
    }
  ],
  "estimatedTime": 6,
  "access": "NORMAL"
};

class SentenceEvaluation extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;

  /// 句子评测
  const SentenceEvaluation({super.key, this.data, this.listener});

  @override
  State<SentenceEvaluation> createState() => _SentenceEvaluationState();
}

class _SentenceEvaluationState extends State<SentenceEvaluation> {
  /// 日志
  QuizLogModel logModel = QuizLogModel();

  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  // 所有单词
  List<SentenceEvaluationWordModel> wordList = [];

  // 所有选项 用作评测音标发给声通
  List<QuizModelOptions> optionList = [];

  QuizModelConfig quizModelConfig = QuizModelConfig();
  String? audio;
  String? audioFile;
  String? image;
  String? imageFile;
  String? stemContentText;

  /// 题干的音标
  List<QuizModelGloss?>? gloss;
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;

  bool get _shouldShowStemVideo {
    if (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText) return true;
    if (quizModelConfig.isImageText) {
      final url = video?.videoFileUrl ?? video?.videoUrl;
      return url != null && url.trim().isNotEmpty;
    }
    return false;
  }

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  /// 评测结果
  ShengTongResponseModel? shengTongResponse;

  /// 要显示的评测结果表格数据
  List<SentenceEvaluationResultTableModel> resultTableList = [];

  /// 选择的单词下标
  int selectWordIndex = 0;

  MicrophoneController microphoneController = MicrophoneController();

  /// 状态控制
  StreamSubscription<QuizStateType>? stateController;
  StreamSubscription<RecordingServerData>? streamSubscription;
  StreamSubscription<double>? waveAmplitudeSubscription;
  StreamSubscription<Uint8List>? recordFileStreamController;

  /// 录音结果流
  StreamSubscription<ShengTongResponseModel>? recordResultStreamController;

  /// 结算的音量大小水波纹呢大小
  double? waveAmplitudeSize;
  bool isPause = false;

  bool stemPlaying = false;

  /// 是否抖动题干 错误时抖动
  bool isShakeStem = false;

  bool isShowResult = false;

  /// 是否是手动结束评测
  bool isManualCloseEvaluation = false;

  WavFileWriter? wavFileWriter;
  String? audioWavPath;

  /// 是否显示题目
  bool initShowPage = false;

  Timer? volumeTimer;

  /// 是否录音音量为0
  bool isVolumeZero = false;

  /// 手动结束录音后的超时定时器
  Timer? manualEndTimer;

  /// 是否正在等待评测结果
  bool isWaitingForResult = false;
  bool isEvaluationActive = false;
  bool _isResetting = false;
  int _flowSessionId = 0;
  final Object _socketOwnerToken = Object();

  bool get _showStemMediaControls {
    return isShowResult && !isEvaluationActive;
  }

  int _createFlowSession() {
    _flowSessionId++;
    return _flowSessionId;
  }

  void _invalidateFlowSession() {
    _flowSessionId++;
  }

  bool _isCurrentFlowSession(int sessionId) {
    return sessionId == _flowSessionId;
  }

  void _setMicrophoneTypeIfMounted(MicrophoneEnum type) {
    microphoneController.setType(type);
    if (mounted) setState(() {});
  }

  void _setEvaluationActive(bool value) {
    if (isEvaluationActive == value) return;
    isEvaluationActive = value;
    if (mounted) setState(() {});
  }

  Future<void> _cancelEvaluationSubscriptions({void Function(dynamic data)? onLog}) async {
    onLog?.call("quiz----开始清理评测相关订阅");
    await recordFileStreamController?.cancel();
    recordFileStreamController = null;
    await streamSubscription?.cancel();
    streamSubscription = null;
    await recordResultStreamController?.cancel();
    recordResultStreamController = null;
    await waveAmplitudeSubscription?.cancel();
    waveAmplitudeSubscription = null;
  }

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    initData();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!QuizPlayConfig.of(context).isDemo) {
        QuizPermissionUtils.microphone(context).then((e) async {
          if (e) {
            widget.listener?.onLog
                ?.call("quiz----有录音权限 开始执行评测  -------  start");
            logModel.startTime = DateTime.now();
            logModel.mode = QuizLogMode.similarity;
            if (mounted) widget.listener?.onStep?.call(logModel);
            await Future.delayed(const Duration(milliseconds: 500));
            initShowPage = true;
            if (mounted) setState(() {});
            stateListener();
            bool listenerSuccess = await listenerRecord();
            if (!listenerSuccess) {
              widget.listener?.onLog?.call("quiz----listenerRecord失败，不启动录音流程");
              microphoneController.setType(MicrophoneEnum.reStart);
              if (mounted) setState(() {});
              return;
            }
            await Future.delayed(const Duration(milliseconds: 300));

            initAudio();
            startFlow();
          } else {
            widget.listener?.onLog?.call("quiz----没有录音权限");
            initShowPage = true;
            if (mounted) setState(() {});
          }
        });
      } else {
        initShowPage = true;
        if (mounted) setState(() {});
      }
    });
  }

  @override
  void dispose() {
    volumeTimer?.cancel();
    manualEndTimer?.cancel();
    RecordingServerUtils.instance.stopARecord(isResult: false);
    bool isDemo = QuizPlayConfig.of(context).isDemo;
    if(!isDemo){
      OralEvaluationHttpService.instance.stopThisTimeSend();
    }
    audioPlayerEx.dispose();
    unawaited(videoController?.release());
    stateController?.cancel();
    unawaited(_cancelEvaluationSubscriptions());
    wavFileWriter?.close();
    unawaited(OralEvaluationHttpService.instance.disposeWebSocket(ownerToken: _socketOwnerToken));
    super.dispose();
  }

  Future<void> initData() async {
    if (widget.data == null) return;
    logModel.exerciseId = widget.data?.uid;
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    if (widget.data?.stems == null) return;
    if (widget.data!.stems!.isEmpty) return;
    QuizModelStems? stems = widget.data?.stems?.first;
    if (stems == null) return;
    audio = stems.audioUrl;
    audioFile = stems.audioFileUrl;
    image = stems.imageUrl;
    imageFile = stems.imageFileUrl;
    video = stems.video;
    videoController =
        _shouldShowStemVideo ? TipsVideoWidgetController() : null;
    stemContentText = stems.text;
    gloss = stems.gloss;

    String? stemText = stems.text;
    String? stemAssText = stems.textAss;

    widget.listener?.onLog?.call(
        "quiz----原始数据:${LogDataUtils.toSingleLineJsonSafe(widget.data!.toJson())}");

    List<AssSubtitle> subtitleList = [];
    if (stemAssText != null) {
      subtitleList = KaraokeSubtitlesUtils.parseKaraokeSubtitles(stemAssText,
          splitSymbol: false);
      widget.listener?.onLog?.call(
          "quiz----解析后subtitleList数量：${subtitleList.length}，内容：${subtitleList.map((e) => e.text).toList()}");
    } else {
      List<String> textList =
          KaraokeSubtitlesUtils.splitTextIntoUnits(stemText ?? "");
      if (textList.isNotEmpty) {
        subtitleList = textList
            .map((e) => AssSubtitle(text: e, startTime: -1, endTime: -1))
            .toList();
      }
    }

    for (int i = 0; i < subtitleList.length; i++) {
      wordList.add(SentenceEvaluationWordModel(
        word: subtitleList[i].text,
        subtitle: subtitleList[i],
      ));
    }

    widget.listener?.onLog
        ?.call("quiz----初始化显示的文本：${wordList.map((e) => e.word).join(" ")}");

    List<QuizModelOptions?>? options = widget.data?.options;
    if (options != null) {
      for (int i = 0; i < options.length; i++) {
        if (options[i] == null) continue;
        optionList.add(options[i]!);
      }
    }
  }

  Future<void> initAudio() async {
    if (!mounted) return;
    if (QuizPlayConfig.of(context).isDemo) return;
    audioPlayerEx.onPositionChanged.listen((position) {
      if (audioPlayerEx.isPlaying && !isShowResult) {
        int mill = position.inMilliseconds;
        for (int i = 0; i < wordList.length; i++) {
          AssSubtitle? subtitle = wordList[i].subtitle;
          if (subtitle == null) continue;
          if (mill >= subtitle.startTime && mill <= subtitle.endTime) {
            wordList[i].subtitle?.isRead = true;
            break;
          } else {
            wordList[i].subtitle?.isRead = false;
          }
        }
        if (mounted) setState(() {});
      }
    });
  }

  void stateListener() {
    if (QuizPlayConfig.of(context).isDemo) return;
    stateController = QuizPlayConfig.of(context)
        .stateController
        ?.stream
        .listen((state) async {
      isPause = state == QuizStateType.pauseAllState;
      if (mounted) setState(() {});
      if (state == QuizStateType.pauseAllState) {
        _invalidateFlowSession();
        // isShowResult = false;
        RecordingServerUtils.instance.stopARecord(isResult: false);
        microphoneController.setType(MicrophoneEnum.reStart);
        await _cancelEvaluationSubscriptions(onLog: widget.listener?.onLog);
        OralEvaluationHttpService.instance.stopThisTimeSend();

        await OralEvaluationHttpService.instance.disposeWebSocket(ownerToken: _socketOwnerToken);

        try {
          await audioPlayerEx.stop();
          await videoController?.stopAndReset();
          microphoneController.setType(MicrophoneEnum.reStart);
          for (int i = 0; i < wordList.length; i++) {
            wordList[i].subtitle?.isRead = false;
          }
        } catch (_) {}
        stemPlaying = false;

        isEvaluationActive = false;
        if (mounted) setState(() {});
      } else if (state == QuizStateType.resumeAllState) {
        bool listenerSuccess = await listenerRecord();
        if (!listenerSuccess) {
          widget.listener?.onLog
              ?.call("quiz----resumeAllState listenerRecord失败");
          microphoneController.setType(MicrophoneEnum.reStart);
          if (mounted) setState(() {});
          return;
        }
        if (!isShowResult) {
          await resetAllState();
        }
        if (mounted) setState(() {});
      }
    });
  }

  /// 监听录音结果
  /// 返回 true 表示初始化成功，false 表示失败
  Future<bool> listenerRecord() async {
    await _cancelEvaluationSubscriptions(onLog: widget.listener?.onLog);
    widget.listener?.onLog?.call("quiz----listenerRecord 开始连接WebSocket");
    bool connected = await OralEvaluationHttpService.instance.connectWebSocket(
      ownerToken: _socketOwnerToken,
      onLog: widget.listener?.onLog,
    );
    if (!mounted) {
      widget.listener?.onLog?.call("quiz----listenerRecord mounted=false, 退出");
      return false;
    }
    if (!connected) {
      widget.listener?.onLog?.call("quiz----listenerRecord WebSocket连接失败");
      ToastUtils.showToast("网络连接失败，请检查网络后重试");
      microphoneController.setType(MicrophoneEnum.reStart);
      if (mounted) setState(() {});
      return false;
    }
    widget.listener?.onLog?.call("quiz----listenerRecord WebSocket连接完成，发送初始化数据");
    OralEvaluationHttpService.instance.sendInitData(onLog: widget.listener?.onLog);

    recordFileStreamController = RecordingServerUtils.instance.recordFileStreamController.stream.listen((Uint8List event) async {
      wavFileWriter?.appendAudioData(event);
      OralEvaluationHttpService.instance.sendData(event, onLog: widget.listener?.onLog);
    });
    widget.listener?.onLog?.call("quiz----listenerRecord 录音文件流监听已设置");

    /// 录音结果
    streamSubscription = RecordingServerUtils.instance.resultStreamController.stream.listen((RecordingServerData event) async {
      widget.listener?.onLog?.call("quiz----收到录音结果流事件");
      volumeTimer?.cancel();
      volumeTimer = null;
      OralEvaluationHttpService.instance.stopThisTimeSend(onLog: widget.listener?.onLog);
    });
    widget.listener?.onLog?.call("quiz----listenerRecord 录音结果流监听已设置");

    /// 评测结果
    recordResultStreamController = OralEvaluationHttpService.instance.websocketStreamController?.stream.listen((ShengTongResponseModel event) {
      widget.listener?.onLog?.call("quiz----收到WebSocket评测结果 eof=${event.eof}");
      handleRecordResult(event);
    });
    widget.listener?.onLog?.call("quiz----listenerRecord 评测结果流监听已设置, websocketStreamController=${OralEvaluationHttpService.instance.websocketStreamController != null}");

    waveAmplitudeSubscription = RecordingServerUtils.instance.waveAmplitudeStreamController.stream.listen((double event) {
      if (event > -60) {
        // 基于iOS Recorder.swift中的实际振幅范围：-160.0dB（安静）到 0.0dB（最大音量）
        // 实际使用时，我们关注的时候是人声范围，大约在 -60dB 到 -10dB 之间
        // 将分贝值限制在 -60 到 0 之间
        double clampedDb = event.clamp(-60.0, 0.0);

        // 将负分贝值映射到0-1的比例（接近0表示声音大，接近-60表示声音小）
        double normalizedRatio = (clampedDb + 60) / 60;

        // 将比例应用到波纹大小计算上
        final double spread = 180.wMin + (300.wMin - 180.wMin) * normalizedRatio;

        // 确保spread不小于childSize且不大于spreadSize
        waveAmplitudeSize = spread.clamp(180.wMin, 300.wMin);
      } else {
        waveAmplitudeSize = null;
      }

      checkVolumeZero(event);

      if (mounted) setState(() {});
    });

    return true;
  }

  /// 如果录音的音量为0 那么开始定时器 5秒没有收到音 那么就认为录音失败 就提示用户
  Future<void> checkVolumeZero(double event) async {
    if (event != -160 || isPause) {
      isVolumeZero = false;
      volumeTimer?.cancel();
      volumeTimer = null;
      return;
    }
    if (volumeTimer != null) return;
    isVolumeZero = true;
    volumeTimer?.cancel();
    volumeTimer = null;
    volumeTimer = Timer.periodic(const Duration(seconds: 5), (Timer timer) async {
      timer.cancel();
      volumeTimer = null;
      if (mounted) setState(() {});
      ToastUtils.showToast("录音失败，请检查麦克风是否可用");
      await RecordingServerUtils.instance.stopARecord(isResult: false);
      OralEvaluationHttpService.instance.stopThisTimeSend();
      wavFileWriter?.close();
      microphoneController.setType(MicrophoneEnum.reStart);
    });
  }

  /// 处理评测结果
  Future<void> handleRecordResult(ShengTongResponseModel model) async {
    widget.listener?.onLog?.call(
        "quiz----handleRecordResult 开始处理 eof=${model.eof} errId=${model.errId} isVolumeZero=$isVolumeZero isManualCloseEvaluation=$isManualCloseEvaluation");
    widget.listener?.onLog?.call(
        "quiz----接收声通评测数据 ${LogDataUtils.toSingleLineJsonSafe(model.toJson())}");
    if (_isResetting ||
        (!isEvaluationActive &&
            !isWaitingForResult &&
            !isManualCloseEvaluation)) {
      widget.listener?.onLog?.call(
          "quiz----handleRecordResult 当前不在有效评测会话中，忽略本次结果");
      return;
    }
    if (isVolumeZero) {
      widget.listener?.onLog
          ?.call("quiz----handleRecordResult isVolumeZero=true, 跳过处理");
      return;
    }

    shengTongResponse = model;

    double passScore =
        QuizPlayConfig.of(context).oralEvaluationConfig.passScore;

    wordList = SentenceEvaluationFun.settingData(
        wordList, model, passScore, stemContentText ?? "");
    widget.listener?.onLog
        ?.call("quiz----根据评测结果显示的文本1：${wordList.map((e) => e.word).join(" ")}");
    if (mounted) setState(() {});
    if (model.errId != null) {
      widget.listener?.onLog
          ?.call("quiz----声通评测失败 errId:${model.errId} error:${model.error}");
      ToastUtils.showToast("网络不稳定，评测失败:${model.errId}");
      microphoneController.setType(MicrophoneEnum.disabled);
      _setEvaluationActive(false);
      wavFileWriter?.close();
      await RecordingServerUtils.instance.stopARecord(isResult: false);
      await Future.delayed(const Duration(milliseconds: 500));
      resetAllState();
      return;
    }

    if (!isManualCloseEvaluation && model.eof != 1) {
      /// 判断有没有读完
      for (int i = 0; i < wordList.length; i++) {
        if (wordList[i].wordData == null) {
          widget.listener?.onLog
              ?.call("quiz----单词匹配失败 ${wordList[i].word} 判定没有结束, 继续等待");
          return;
        }
      }
      widget.listener?.onLog?.call("quiz----所有单词已匹配，但eof!=1，继续等待最终结果");
    }

    /// 关闭文件写入流
    wavFileWriter?.close();

    // 读完就结束录音
    await RecordingServerUtils.instance.stopARecord(isResult: model.eof != 1);
    widget.listener?.onLog?.call("quiz----调用结束录音 isResult=${model.eof != 1}");
    await Future.delayed(const Duration(milliseconds: 500));

    if (model.eof != 1) {
      widget.listener?.onLog?.call("quiz----eof=${model.eof} != 1, 等待最终评测结果");
      return;
    }

    widget.listener?.onLog?.call("quiz----eof=1, 准备调用onRecordEnd");
    onRecordEnd();
  }

  /// 录音结束处理
  Future<void> onRecordEnd() async {
    widget.listener?.onLog?.call("quiz----onRecordEnd 开始执行");
    if (_isResetting) {
      widget.listener?.onLog?.call("quiz----onRecordEnd 当前正在重置，忽略结束流程");
      return;
    }
    // 取消超时定时器
    manualEndTimer?.cancel();
    manualEndTimer = null;
    isWaitingForResult = false;
    _setEvaluationActive(false);
    isVolumeZero = false;
    volumeTimer?.cancel();
    volumeTimer = null;
    widget.listener?.onLog
        ?.call("quiz----录音结束 onRecordEnd MicrophoneEnum=loading");
    microphoneController.setType(MicrophoneEnum.loading);

    logStep.endTime = DateTime.now();
    logStep.details?.similarity =
        shengTongResponse?.result?.overall?.toDouble() ?? 0;
    logStep.details?.recordId = shengTongResponse?.recordId;
    logModel.steps.add(logStep.copyWith());
    widget.listener?.onStep?.call(logModel);

    double passScore =
        QuizPlayConfig.of(context).oralEvaluationConfig.passScore;
    bool isJudgeScore =
        QuizPlayConfig.of(context).oralEvaluationConfig.isJudgeScore;
    bool hideResultAutoEnd =
        QuizPlayConfig.of(context).oralEvaluationConfig.hideResultAutoEnd;
    double overall = shengTongResponse?.result?.overall?.toDouble() ?? 0;

    if (overall >= passScore || !isJudgeScore) {
      // 正确
      wordList = SentenceEvaluationFun.settingData(
          wordList, shengTongResponse, passScore, stemContentText ?? "",
          isLast: true);
      widget.listener?.onLog?.call(
          "quiz----根据评测结果显示的文本2：${wordList.map((e) => e.word).join(" ")}");

      EvalWordsRequestParameterModel reqData =
          SentenceEvaluationFun.buildRequestParam(
        content: stemContentText,
        exerciseId: widget.data?.uid,
        wordList: wordList,
      );
      widget.listener?.onLog?.call("quiz----onRecordEnd 请求服务端获取标准单词数据");
      // 请求服务端 获取标准单词数据
      EvalWordsResultModel? res =
          await widget.listener?.onEvalObtainWordData?.call(reqData);
      if (res == null) {
        widget.listener?.onLog?.call("quiz----onRecordEnd 服务端返回单词数据为空，重置状态");
        microphoneController.setType(MicrophoneEnum.disabled);
        _setEvaluationActive(false);
        await Future.delayed(const Duration(milliseconds: 500));
        resetAllState();
        return;
      }
      widget.listener?.onLog?.call("quiz----onRecordEnd 服务端返回单词数据成功");

      // 处理单词数据
      wordList = SentenceEvaluationFun.handleEvalWordsResult(res, wordList);
      widget.listener?.onLog?.call(
          "quiz----根据评测结果显示的文本3：${wordList.map((e) => e.word).join(" ")}");

      /// 评测完成不显示结果自动结束
      if (hideResultAutoEnd && isJudgeScore) {
        widget.listener?.onLog?.call(
            "quiz----onRecordEnd 评测完成不显示结果自动结束 MicrophoneEnum=success --- 正常结束");
        microphoneController.setType(MicrophoneEnum.success);
        _setEvaluationActive(false);
        await AssetAudioUtils.playBingo();
        await Future.delayed(const Duration(seconds: 1));
        logModel.endTime = DateTime.now();
        widget.listener?.onLog?.call("quiz----onRecordEnd 调用onFinish完成");
        widget.listener?.onFinish?.call(logModel);
        return;
      }

      handleWordClick(0, playing: false);
      isShowResult = true;
      if (mounted) setState(() {});

      widget.listener?.onLog
          ?.call("quiz----onRecordEnd 显示结果页面 MicrophoneEnum=reStart --- 正常结束");
      microphoneController.setType(MicrophoneEnum.reStart);
      _setEvaluationActive(false);

      logModel.endTime = DateTime.now();
      if (mounted) widget.listener?.onLogMidwayReport?.call(logModel);
      return;
    }

    widget.listener?.onLog?.call(
        "quiz----onRecordEnd 评分不及格 overall=$overall < passScore=$passScore MicrophoneEnum=disabled");
    microphoneController.setType(MicrophoneEnum.disabled);
    _setEvaluationActive(false);

    isShakeStem = true;
    if (mounted) setState(() {});

    await AssetAudioUtils.playErr();

    isShakeStem = false;
    if (mounted) setState(() {});

    errorCount++;
    if (mounted) {
      bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
      if (isContinue == false) {
        // widget.listener?.onLog?.call("quiz---- onRecordEnd APP阻止继续执行");
        return;
      }
    }
    await Future.delayed(const Duration(milliseconds: 300));

    resetAllState();
  }

  bool _canSelectWordDetails(SentenceEvaluationWordModel word) {
    final hasPhonemes = (word.wordData?.phonemes ?? []).isNotEmpty;
    final hasPhonics = (word.standardData?.phonics ?? []).isNotEmpty;
    return hasPhonemes || hasPhonics;
  }

  /// 点击某个单词 处理每个单词的数据
  Future<void> handleWordClick(int index, {bool playing = true}) async {
    if (index < 0 || index >= wordList.length) return;
    SentenceEvaluationWordModel word = wordList[index];
    if (!_canSelectWordDetails(word)) {
      widget.listener?.onLog?.call(
          "quiz----handleWordClick 跳过无明细词块 word=${word.word} start=${word.subtitle?.startTime} end=${word.subtitle?.endTime}");
      return;
    }
    // if(word.standardData?.phonics == null) return; //daiding
    selectWordIndex = index;
    double passScore =
        QuizPlayConfig.of(context).oralEvaluationConfig.passScore;
    resultTableList.clear();

    List<ShengTongResponseModelResultWordsPhonemes?> phonemes =
        word.wordData?.phonemes ?? [];

    List<EvalWordsResultModelListPhonics?> phonics =
        word.standardData?.phonics ?? [];

    bool containsLetter = RegExp(r'[a-zA-Z]').hasMatch(word.word);

    for (int i = 0; i < phonemes.length; i++) {
      String? phonetic;
      String? phoneticAudioUrl;
      if (i < phonics.length) {
        phonetic = phonics[i]?.ipa ?? "";
        phoneticAudioUrl = phonics[i]?.url;
      } else {
        phonetic = phonemes[i]?.phoneme;
      }

      resultTableList.add(SentenceEvaluationResultTableModel(
        phonetic: phonetic,
        actual: phonemes[i]?.phoneme ?? "",
        score: phonemes[i]?.pronunciation,
        judgment: OralEvaluationUtils.getJudgmentStr(
          phonemes[i]?.pronunciation?.toDouble(),
          passScore,
          containsLetter
              ? (phonemes[i] == null ? 4 : word.wordData?.readType)
              : 0,
        ),
        start: phonemes[i]?.span?.start,
        end: phonemes[i]?.span?.end,
        sysAudioUrl: phoneticAudioUrl,
      ));
    }

    if (mounted) setState(() {});

    if (!playing) return;
    if (word.standardData?.contentIpa?.url == null) return;

    for (int i = 0; i < wordList.length; i++) {
      wordList[i].subtitle?.isRead = false;
    }
    if (mounted) setState(() {});

    audioPlayerEx.playFileOrNetSync(
      url: word.standardData!.contentIpa!.url!,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).catchError((e){});
  }

  Future<void> startFlow() async {
    if(!mounted) return;
    if (QuizPlayConfig.of(context).isDemo) return;
    final int flowSession = _createFlowSession();
    widget.listener?.onLog?.call("quiz----startFlow 开始执行");
    await playStemAudio();
    widget.listener?.onLog
        ?.call("quiz----startFlow playStemAudio完成 isPause=$isPause");
    if (isPause || _isResetting || !_isCurrentFlowSession(flowSession)) {
      widget.listener?.onLog?.call("quiz----暂停状态1 return");
      return;
    }

    await Future.delayed(const Duration(milliseconds: 200));
    if (isPause || _isResetting || !_isCurrentFlowSession(flowSession)) {
      widget.listener?.onLog?.call("quiz----暂停状态2 return");
      return;
    }
    for (int i = 0; i < wordList.length; i++) {
      wordList[i].subtitle?.isRead = false;
    }
    if (mounted) setState(() {});
    if (isPause || _isResetting || !_isCurrentFlowSession(flowSession)) {
      widget.listener?.onLog?.call("quiz----暂停状态3 return");
      return;
    }

    if (!mounted) {
      widget.listener?.onLog?.call("quiz----startFlow mounted=false, 退出");
      return;
    }
    try {
      wavFileWriter?.close();
    } catch (_) {}

    _setMicrophoneTypeIfMounted(MicrophoneEnum.loading);
    widget.listener?.onLog?.call("quiz----startFlow 标准音频结束，麦克风切换为loading，准备启动录音");

    widget.listener?.onLog?.call("quiz----startFlow 准备调用startRecord");
    bool recordStarted = false;
    await RecordingServerUtils.instance.startRecord(
      context: context,
      timerSeconds: 20,
      onStart: (String pcmPath, String wavPath, int sampleRate, int channels) {
        recordStarted = true;
        widget.listener?.onLog?.call(
            "quiz----startRecord onStart回调触发 pcmPath=$pcmPath sampleRate=$sampleRate channels=$channels");
        if (isPause || _isResetting || !_isCurrentFlowSession(flowSession)) {
          widget.listener?.onLog?.call("quiz----暂停状态4 return");
          RecordingServerUtils.instance.stopARecord(isResult: false);
          return;
        }

        widget.listener?.onLog?.call("quiz----开启录音成功，发送开始评测数据");

        for (int i = 0; i < wordList.length; i++) {
          wordList[i].subtitle?.isRead = false;
        }
        if (mounted) setState(() {});

        audioWavPath = wavPath;
        if (audioWavPath != null) {
          wavFileWriter =
              WavFileWriter(File(audioWavPath!), sampleRate, channels, 16);
          wavFileWriter?.initialize();
        }

        OralEvaluationHttpService.instance.sendStartOralData(
          // 可能需要移动到开启录音之前
          word: stemContentText ?? "",
          sampleRate: sampleRate,
          channel: channels,
          dictDialect:
              QuizPlayConfig.of(context).oralEvaluationConfig.dictDialect,
          age: QuizPlayConfig.of(context).oralEvaluationConfig.age,
          optionList: optionList,
          onLog: widget.listener?.onLog,
        );

        microphoneController.setType(MicrophoneEnum.recording);
        _setEvaluationActive(true);
        widget.listener?.onLog?.call("quiz----MicrophoneEnum设置为recording");
        logStep = QuizLogStepModel(
          startTime: DateTime.now(),
          mode: QuizLogMode.similarity,
          trigger: QuizLogTrigger.voice,
          details: QuizLogStepDetails(
            target: stemContentText,
          ),
        );
      },
    );
    widget.listener?.onLog?.call(
        "quiz----startFlow startRecord调用完成 recordStarted=$recordStarted isEvaluationActive=$isEvaluationActive");
    if (!mounted || isPause || _isResetting || !_isCurrentFlowSession(flowSession)) {
      return;
    }
    if (!recordStarted && !isEvaluationActive && !isWaitingForResult && !isShowResult) {
      widget.listener?.onLog?.call("quiz----startFlow 录音未真正启动，直接回退为reStart状态");
      _setMicrophoneTypeIfMounted(MicrophoneEnum.reStart);
    }
  }

  Future<void> playStemAudio() async {
    try {
      if (QuizPlayConfig.of(context).isDemo) return;
      if (!quizModelConfig.isStemAudioPermitted) {
        return;
      }

      await videoController?.stopAndReset();
      stemPlaying = true;
      if (!mounted) return;
      for (int i = 0; i < wordList.length; i++) {
        wordList[i].subtitle?.isRead = false;
      }
      if (mounted) setState(() {});
      widget.listener?.onLog?.call("quiz----开始播放音频");
      await audioPlayerEx.playFileOrNetSync(
        url: audio,
        filePath: audioFile,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      );
      widget.listener?.onLog?.call("quiz----播放音频结束");
    } catch (_) {
      widget.listener?.onLog?.call("quiz----播放音频失败");
    } finally {
      stemPlaying = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _stopCurrentMediaAndRecording() async {
    widget.listener?.onLog?.call("quiz----停止当前音频/视频和录音流程");
    _invalidateFlowSession();
    volumeTimer?.cancel();
    volumeTimer = null;
    manualEndTimer?.cancel();
    manualEndTimer = null;
    isWaitingForResult = false;
    isManualCloseEvaluation = false;
    _setEvaluationActive(false);
    bool isDemo = QuizPlayConfig.of(context).isDemo;
    try {
      await RecordingServerUtils.instance.stopARecord(isResult: false);
    } catch (_) {}
    if(!isDemo){
      OralEvaluationHttpService.instance.stopThisTimeSend();
    }
    
    try {
      await audioPlayerEx.stop();
    } catch (_) {}
    try {
      await videoController?.stopAndReset();
    } catch (_) {}
    try {
      wavFileWriter?.close();
    } catch (_) {}
    stemPlaying = false;
  }

  Future<void> resetAllState() async {
    if (_isResetting) {
      widget.listener?.onLog?.call("quiz----resetAllState 重入触发，忽略本次请求");
      return;
    }
    _isResetting = true;
    widget.listener?.onLog?.call("quiz----resetAllState 开始重置状态");
    isShowResult = false;
    if (mounted) setState(() {});
    await _stopCurrentMediaAndRecording();
    isWaitingForResult = false;
    isEvaluationActive = false;
    isVolumeZero = false;
    selectWordIndex = 0;
    isShowResult = false;
    isManualCloseEvaluation = false;
    waveAmplitudeSize = null;
    for (final element in wordList) {
      element.isScored = false;
      element.type = null;
    }
    microphoneController.setType(MicrophoneEnum.disabled);
    if (mounted) setState(() {});
    await Future.delayed(const Duration(milliseconds: 500));
    logModel = QuizLogModel();
    logModel.startTime = DateTime.now();
    logModel.mode = QuizLogMode.similarity;
    if (mounted) widget.listener?.onStep?.call(logModel);
    widget.listener?.onLog?.call("quiz----resetAllState 重置完成，准备重新开始流程");
    _isResetting = false;
    await startFlow();
  }

  /// 播放回放录音
  Future<void> playReplayRecording() async {
    if (audioWavPath == null) return;
    try {
      await audioPlayerEx.setPlaybackRate(1.0);
      await audioPlayerEx.playFileOrNetSync(
        url: audioWavPath!,
        filePath: audioWavPath!,
      );
    } catch (_) {}
  }

  /// 播放实际发音
  Future<void> playActualPronunciation(
      SentenceEvaluationResultTableModel data) async {
    if (audioWavPath == null) return;
    await audioPlayerEx.setSource(DeviceFileSource(audioWavPath!));
    await audioPlayerEx.setPlaybackRate(1.0);
    audioPlayerEx.playSegment(
      source: DeviceFileSource(audioWavPath!),
      startTime: Duration(milliseconds: (data.start ?? 0) * 10),
      endTime: Duration(milliseconds: (data.end ?? 0) * 10),
    ).catchError((_){});
  }

  /// 播放标准发音
  Future<void> playStandardPronunciation(
      SentenceEvaluationResultTableModel data) async {
    if (data.sysAudioUrl == null) return;
    try {
      await audioPlayerEx.setPlaybackRate(1.0);
      await audioPlayerEx.playFromUrl(
        url: data.sysAudioUrl!,
      );
    } catch (_) {}
  }

  /// 播放用户单词发音
  Future<void> playUserWordPronunciation(
      ShengTongResponseModelResultWordsSpan? span) async {
    if (span == null) return;
    if (audioWavPath == null) return;
    try {
      await audioPlayerEx.setSource(DeviceFileSource(audioWavPath!));
      await audioPlayerEx.setPlaybackRate(1.0);
      await audioPlayerEx.playSegment(
        source: DeviceFileSource(audioWavPath!),
        startTime: Duration(milliseconds: (span.start ?? 0) * 10),
        endTime: Duration(milliseconds: (span.end ?? 0) * 10),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    double resultWidth =
        715.wMin + 68.wMin + MediaQuery.of(context).padding.right;

    return AnimatedOpacity(
      opacity: initShowPage ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: LayoutBuilder(
          builder: (context, constraints) {
            double height = constraints.maxHeight;
            return Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding:
                      EdgeInsets.only(right: isShowResult ? resultWidth : 0),
                  child: _buildBodyWidget(),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  right: isShowResult ? 0 : -resultWidth,
                  height: height,
                  child: AnimatedOpacity(
                    opacity: isShowResult ? 1 : 0,
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      padding: EdgeInsets.only(right: 68.wMin, top: 20.wMin),
                      child: SentenceEvaluationResultWidget(
                        totalScore: shengTongResponse?.result?.overall ?? 0,
                        testType: widget.data?.type,
                        tableList: resultTableList,
                        pronunciationPercent:
                            (shengTongResponse?.result?.pronunciation ?? 0)
                                .toDouble(),
                        completenessPercent:
                            (shengTongResponse?.result?.integrity ?? 0)
                                .toDouble(),
                        speed: (shengTongResponse?.result?.speed ?? 0),
                        fluencyPercent:
                            (shengTongResponse?.result?.fluency ?? 0)
                                .toDouble(),
                        wordData:
                            wordList.isEmpty ? null : wordList[selectWordIndex],
                        onPlayAudio: () async {
                          await playReplayRecording();
                        },
                        onTapTableItem: (colum, row, data) {
                          if (row == 0) {
                            playStandardPronunciation(data);
                          } else if (row == 1) {
                            playActualPronunciation(data);
                          }
                        },
                        onPlayWordAudio: (span) async {
                          await playUserWordPronunciation(span);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        floatingActionButton: _buildFlotButtonWidget(),
      ),
    );
  }

  Widget _buildFlotButtonWidget() {
    if (!isShowResult) return const SizedBox();
    return QuizNextButtonWidget(
      testId: '${widget.data?.type ?? 'unknown'}_next_button',
      testLabel: '下一题',
      onTap: () {
        logModel.endTime = DateTime.now();
        logModel.isReport = false;
        widget.listener?.onFinish?.call(logModel);
      },
    );
  }

  Widget _buildBodyWidget() {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildBodyStemWidget(),
          SizedBox(height: 10.wMin),
          _buildStemTextRowWidget(),
          SizedBox(height: 10.wMin),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 100),
            opacity: isShowResult ? 1 : 0,
            child: Text(
              "点击单词，查看单词和音素发音分数",
              style: TextStyle(
                fontSize: 24.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          MicrophoneWidget(
            controller: microphoneController,
            spread: waveAmplitudeSize,
            mainBoxSize: 280.wMin,
            iconSize: 170.wMin,
            recordTestId: '${widget.data?.type ?? 'unknown'}_record_button',
            recordTestLabel: stemContentText ?? "",
            restartTestId: '${widget.data?.type ?? 'unknown'}_record_button_${1}',
            restartTestLabel: '重新录音',
            onTapRecord: () {
              volumeTimer?.cancel();
              volumeTimer = null;
              isVolumeZero = false;
              isManualCloseEvaluation = true;
              wavFileWriter?.close();
              RecordingServerUtils.instance.stopARecord();
              microphoneController.setType(MicrophoneEnum.loading);
              isWaitingForResult = true;
              _setEvaluationActive(true);
              widget.listener?.onLog?.call("quiz----手动结束录音，启动5秒超时定时器");

              // 手动结束录音后，启动超时定时器，5秒内没有收到eof=1的结果就强制调用onRecordEnd
              manualEndTimer?.cancel();
              manualEndTimer = Timer(const Duration(seconds: 5), () {
                widget.listener?.onLog
                    ?.call("quiz----手动结束录音超时，强制调用onRecordEnd");
                if (mounted && isWaitingForResult) {
                  onRecordEnd();
                }
              });
            },
            onTapReStart: () {
              if (_isResetting) return;
              resetAllState();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStemTextRowWidget() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: 24.wMin),
    
        _buildBodyStemContainerWidget(),
      ],
    );
  }

  Widget _buildBodyStemContainerWidget() {
    return ErrShakeWidget(
      shake: isShakeStem,
      shakeOffset: 5,
      scaleOneTime: false,
      shakeCount: 3,
      showAnimation: true,
      shakeDuration: const Duration(milliseconds: 300),
      scale: false,
      child: Wrap(
        runSpacing: 8.wMin,
        alignment: WrapAlignment.center,
        children: List.generate(wordList.length+1, (index) {
          return index==wordList.length?Visibility(
            visible:quizModelConfig.isStemAudioPermitted && _showStemMediaControls,
            child: IgnorePointer(
              ignoring: !_showStemMediaControls,
              child: Padding(
                padding: EdgeInsets.only(top: 24.wMin,left: 12),
                child: _buildStemPlayIconWidget(),
              ),
            ),
          ):_buildBodyStemContainerItemWidget(wordList[index], index);
        }),
      ),
    );
  }

  Widget _buildBodyStemContainerItemWidget(
      SentenceEvaluationWordModel data, int index) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    Color textColor = quizPlayStyle.cTextPrimary;
    Color bgColor = Colors.transparent;

    if (data.subtitle?.isRead ?? false) {
      bgColor = quizPlayStyle.cTextBrand.withValues(alpha: 0.8);
    }
    if (selectWordIndex == index && isShowResult) {
      if (data.type == OralEvaluationResultPronunciationEnum.correct) {
        textColor = quizPlayStyle.cTextPrimary;
        bgColor = quizPlayStyle.cFeedbackSuccessText;
      } else if (data.type == OralEvaluationResultPronunciationEnum.miss) {
        textColor = Colors.white;
        bgColor = quizPlayStyle.cFeedbackErrorText;
      } else if (data.type == OralEvaluationResultPronunciationEnum.confuse ||
          data.type == OralEvaluationResultPronunciationEnum.extra) {
        textColor = Colors.white;
        bgColor = quizPlayStyle.cFeedbackWarningText;
      }
    } else if (data.isScored) {
      if (data.type == OralEvaluationResultPronunciationEnum.correct) {
        textColor = quizPlayStyle.cFeedbackSuccessText;
      } else if (data.type == OralEvaluationResultPronunciationEnum.miss) {
        textColor = quizPlayStyle.cFeedbackErrorText;
      } else if (data.type == OralEvaluationResultPronunciationEnum.confuse ||
          data.type == OralEvaluationResultPronunciationEnum.extra) {
        textColor = quizPlayStyle.cFeedbackWarningText;
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          data.subtitle?.leftSpace??"",
          style: TextStyle(
            fontSize: 68.wMin * quizPlayStyle.fontSizeMultiple,
            color: textColor,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
        TapScaleWidget(
          testId: '${widget.data?.type ?? 'unknown'}_word_chip_${index}',
          testLabel: data.word,
          onTap: !isShowResult || !_canSelectWordDetails(data)
              ? null
              : () {
                  handleWordClick(index);
                },
          scale: 1.01,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            padding: EdgeInsets.symmetric(horizontal: 8.wMin),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16.wMin),
            ),
            child: Text(
              data.word,
              style: TextStyle(
                fontSize: 68.wMin * quizPlayStyle.fontSizeMultiple,
                color: textColor,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
        ),
        Text(
          data.subtitle?.rightSpace??"",
          style: TextStyle(
            fontSize: 68.wMin * quizPlayStyle.fontSizeMultiple,
            color: textColor,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
      ],
    );
  }

  Widget _buildBodyStemWidget() {
    if (_shouldShowStemVideo) {
      return _buildBodyStemVideoWidget();
    } else if (quizModelConfig.isImageText) {
      return _buildBodyStenImageWidget();
    } else if (quizModelConfig.stemIsImage) {
      return _buildBodyStenImageWidget();
    } else if (quizModelConfig.stemIsText) {
      return const SizedBox();
    }
    return _buildBodyStenImageWidget();
  }

  Widget _buildBodyStenImageWidget() {
    return TipsImageWidget(
      width: 430.wMin,
      height: 430.wMin,
      path: image ?? "",
      filePath: imageFile,
      showTrumpet: false,
      playing: stemPlaying,
      glossList: gloss,
      testId: '${widget.data?.type ?? 'unknown'}_word_chip',
      testLabel: stemContentText ?? "",
      onTap: () {
        if (!_showStemMediaControls) return;
        playStemAudio();
      },
    );
  }

  Widget _buildBodyStemVideoWidget() {
    final posterPath = (image?.trim().isNotEmpty ?? false) ? image!.trim() : "";
    return IgnorePointer(
      ignoring: !_showStemMediaControls,
      child: TipsVideoWidget(
        autoPlayMuted: video?.isMute??false,
        width: 430.wMin,
        height: 430.wMin,
        posterPath: posterPath,
        videoPath: video?.videoFileUrl ?? video?.videoUrl ?? "",
        glossList: gloss,
        controller: videoController,
        startSeconds: video?.startSeconds,
        endSeconds: video?.endSeconds,
        lines: video?.lines,
        ass: video?.ass,
        translateAss: video?.chineseTranslateAss,
        enableInternalTapToPlay: _showStemMediaControls,
        showExpandButton: _showStemMediaControls,
        showCenterPlayButton: _showStemMediaControls,
        onWillPlay: () async {
          await audioPlayerEx.stop();
        },
        onPlayingChanged: (playing) {
          stemPlaying = playing;
          if (mounted) setState(() {});
        },
      ),
    );
  }

  Widget _buildStemPlayIconWidget() {
    if (!quizModelConfig.isStemAudioPermitted) return Container();
    return PlayIconButton(
      playing: stemPlaying,
      testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
      testLabel: stemContentText ?? "",
      onTap: () {
        if (!_showStemMediaControls) return;
        playStemAudio();
      },
    );
  }
}

class SentenceEvaluationWordModel {
  String word;

  /// [PronunciationBreakdownResultEnum]
  String? type;

  /// 字幕
  AssSubtitle? subtitle;

  /// 有没有评分
  bool isScored = false;

  /// 分数
  int? score;

  ShengTongResponseModelResultWords? wordData;

  EvalWordsResultModelList? standardData;

  SentenceEvaluationWordModel({
    required this.word,
    this.type,
    this.subtitle,
  });
}
