

import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/button_widgets.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:video_player/video_player.dart' as vp hide PlayerState;

import '../component/answer_analysis_widget.dart';
import '../component/play_icon_button.dart';
import '../component/player_page_type_button.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../utils/audio_utils.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/singleton_play_file_or_net.dart';


Map<String, dynamic> test = {
          "uid": 964600,
          "type": "CONTEXT_CHOICE",
          "purpose": "LEARN",
          "stems": [
            {
              "text": "The festival is bright and colorful. {{1}} People dance and sing happy songs. {{2}} We eat sweet mooncakes and watch colorful fireworks in the sky. {{3}} The air smells like delicious food.\n\nChildren laugh and play games. Families sit together under big trees. {{4}} It is a joyful day for everyone.",
              "textAss": "Dialogue: 0,0:00:00.00,0:00:01.64,Default,,0,0,0,,{\\k7}The {\\k51}festival {\\k13}is {\\k36}bright {\\k12}and {\\k45}colorful.\nDialogue: 0,0:00:01.74,0:00:03.85,Default,,0,0,0,,{\\k28}People {\\k47}dance {\\k14}and {\\k28}sing {\\k31}happy {\\k62}songs.\nDialogue: 0,0:00:04.07,0:00:07.77,Default,,0,0,0,,{\\k20}We {\\k19}eat {\\k42}sweet {\\k67}mooncakes {\\k9}and {\\k34}watch {\\k44}colorful {\\k67}fireworks {\\k7}in {\\k7}the {\\k54}sky.\nDialogue: 0,0:00:08.19,0:00:10.21,Default,,0,0,0,,{\\k15}The {\\k28}air {\\k41}smells {\\k20}like {\\k49}delicious {\\k48}food.\nDialogue: 0,0:00:10.41,0:00:12.16,Default,,0,0,0,,{\\k47}Children {\\k39}laugh {\\k12}and {\\k19}play {\\k57}games.\nDialogue: 0,0:00:12.30,0:00:14.56,Default,,0,0,0,,{\\k59}Families {\\k19}sit {\\k41}together {\\k19}under {\\k25}big {\\k60}trees.\nDialogue: 0,0:00:14.97,0:00:16.70,Default,,0,0,0,,{\\k14}It {\\k13}is {\\k6}a {\\k50}joyful {\\k22}day {\\k16}for {\\k52}everyone.",
              "gloss": [
                {
                  "lang": "en",
                  "text": "The festival is bright and colorful. People dance and sing happy songs. We eat sweet mooncakes and watch colorful fireworks in the sky. The air smells like delicious food.\n\nChildren laugh and play games. Families sit together under big trees. It is a joyful day for everyone."
                }
              ],
              "audioUrl": "https://track.timelywise.cn/knowledge/tts/EF576DDB86A19303D2AFF33EE34C3CF2.mp3?auth_key=1785933768-5vjc5ea084ht-0-4b39cceaa80162ab2ecd444df5f62a81",
              "styleId": 10,
              "imageUrl": "https://img.timelywise.cn/knowledge/semantic/8E341EE3E6AA3DEF09BCCDD76C535744.webp?auth_key=1785933768-yz66xyrspvhz-0-3943b6badf07727bea5c04df4b6d022c",
              "imageKey": "knowledge/semantic/8E341EE3E6AA3DEF09BCCDD76C535744.webp",
              "imageMd5": "8E341EE3E6AA3DEF09BCCDD76C535744"
            }
          ],
          "questions": [
            {
              "question": "Where do families sit?",
              "options": [
                {
                  "text": "Under big trees.",
                  "isAnswer": true
                },
                {
                  "text": "On the roof.",
                  "isAnswer": false
                },
                {
                  "text": "In the water.",
                  "isAnswer": false
                },
                {
                  "text": "Inside the house.",
                  "isAnswer": false
                }
              ],
              "position": 4,
              "explanation": [
                {
                  "text": "The sentence says 'Families sit together under big trees.'",
                  "lang": "en"
                },
                {
                  "text": "句子说“家人们一起坐在大树下”。",
                  "lang": "zh"
                }
              ]
            },
            {
              "question": "What do people do at the festival?",
              "options": [
                {
                  "text": "They dance and sing happy songs.",
                  "isAnswer": true
                },
                {
                  "text": "They sleep and rest.",
                  "isAnswer": false
                },
                {
                  "text": "They cry and shout.",
                  "isAnswer": false
                },
                {
                  "text": "They run and hide.",
                  "isAnswer": false
                }
              ],
              "position": 2,
              "explanation": [
                {
                  "text": "The second sentence says 'People dance and sing happy songs.'",
                  "lang": "en"
                },
                {
                  "text": "第二句话说“人们跳舞并唱快乐的歌”。",
                  "lang": "zh"
                }
              ]
            },
            {
              "question": "What is the festival like?",
              "options": [
                {
                  "text": "It is bright and colorful.",
                  "isAnswer": true
                },
                {
                  "text": "It is dark and quiet.",
                  "isAnswer": false
                },
                {
                  "text": "It is noisy and messy.",
                  "isAnswer": false
                },
                {
                  "text": "It is small and boring.",
                  "isAnswer": false
                }
              ],
              "position": 1,
              "explanation": [
                {
                  "text": "The first sentence describes the festival as 'bright and colorful.'",
                  "lang": "en"
                },
                {
                  "text": "第一句话描述节日“明亮多彩”。",
                  "lang": "zh"
                }
              ]
            },
            {
              "question": "What do we eat and watch?",
              "options": [
                {
                  "text": "We eat sweet mooncakes and watch colorful fireworks.",
                  "isAnswer": true
                },
                {
                  "text": "We eat pizza and watch TV.",
                  "isAnswer": false
                },
                {
                  "text": "We eat bread and watch birds.",
                  "isAnswer": false
                },
                {
                  "text": "We eat candy and watch movies.",
                  "isAnswer": false
                }
              ],
              "position": 3,
              "explanation": [
                {
                  "text": "The third sentence says 'We eat sweet mooncakes and watch colorful fireworks in the sky.'",
                  "lang": "en"
                },
                {
                  "text": "第三句话说“我们吃甜月饼，看天空中五彩缤纷的烟花”。",
                  "lang": "zh"
                }
              ]
            }
          ],
          "config": {
            "uid": 1244,
            "stemDisplay": "TEXT",
            "optionDisplay": "TEXT",
            "preTeaching": null,
            "stemAudio": true,
            "optionAudio": false,
            "questionAudio": false,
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
              "text": "Listen to the audio carefully, then choose the correct answer based on what you heard."
            },
            {
              "lang": "zh",
              "text": "仔细听音频，然后根据听到的内容选择正确的答案。"
            }
          ],
          "inLessonCount": 1,
          "editable": true,
          "regenerable": true,
          "access": "NORMAL",
          "difficulty": {
            "max": 0,
            "min": 0
          },
          "created": "2026-08-05T04:06:20.916+00:00",
          "updated": "2026-08-05T06:12:47.888+00:00"
        };

class ContextChoiceA extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 情景选择A
  const ContextChoiceA({super.key, this.data, this.listener});

  @override
  State<ContextChoiceA> createState() => _ContextChoiceAState();
}

class _ContextChoiceAState extends State<ContextChoiceA> {

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  /// 每道题可以错误的次数
  int maxErrorCount = 2;
  
  QuizModelConfig quizModelConfig = QuizModelConfig();
  QuizModelStems quizModelStems = QuizModelStems();
  TipsVideoWidgetController? stemVideoController;

  List<_ParagraphModel> paragraphList = [];

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  Duration _stemAudioDuration = Duration.zero;
  Duration _stemAudioPosition = Duration.zero;
  bool _stemAudioIsPlaying = false;
  double _stemAudioSpeed = 1.0;
  StreamSubscription<PlayerState>? _stemAudioStateSub;

  bool isDemo = true;

  StreamSubscription<QuizStateType>? stateController;

  List<ContextChoiceOptionGroupModel> allOptions = [];
  /// 当前显示的选项
  ContextChoiceOptionGroupModel? currentShowOptionGroup;

  /// 是否显示答案解析
  bool isShowAnswerAnalysis = false;

  ///当前选项组句子的开始时间
  Duration? currentOptionGroupStartTime = Duration.zero;
  /// 当前选项组句子的结束时间
  Duration? currentOptionGroupEndTime = Duration.zero;

  /// 按钮的防重复点击
  bool buttonEnabledFlag = true;
  
  /// 最近一次滚动的段落/句子下标（节流）
  int? _lastScrollParIndex;
  int? _lastScrollSenIndex;
  /// 是否有ass
  bool isHasAss = true;

  /// 是否允许播放题干音频 完成题目后必须为true
  bool stemAudioAllow = true;

  bool get _hasStemPlayableAudio {
    return (quizModelStems.audioUrl?.trim().isNotEmpty ?? false) ||
        (quizModelStems.audioFileUrl?.trim().isNotEmpty ?? false);
  }

  bool get _canReplayStemSentence {
    return stemAudioAllow && isHasAss;
  }

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);

    if(widget.data != null){
      logModel.exerciseId = widget.data?.uid;
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) async{
        isDemo = QuizPlayConfig.of(context).isDemo;
        stateListener();
        await setParamData();
        try {
          await initAudio();
        } catch (_) {}
        logModel.startTime = DateTime.now();
        if(mounted) widget.listener?.onStep?.call(logModel);
        getNextOptionGroup();
      });
    }
    
  }

  @override
  void dispose() {
    unawaited(stemVideoController?.release());
    for (final group in allOptions) {
      for (final option in group.options) {
        unawaited(option.videoController?.release());
      }
    }
    super.dispose();
    audioPlayerEx.dispose();
    stateController?.cancel();
    _stemAudioStateSub?.cancel();
  }

  Future<void> setParamData() async{
    quizModelConfig = widget.data?.config ?? QuizModelConfig();
    List<QuizModelStems?> stems = widget.data?.stems ?? [];
    if(stems.isEmpty) return;
    quizModelStems = stems.first??QuizModelStems();
    stemVideoController = quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null;
    String? assText = quizModelStems.textAss;
    isHasAss = assText?.isNotEmpty??false;
    stemAudioAllow = quizModelConfig.isStemAudioPermitted &&
        !quizModelConfig.stemIsVideo &&
        _hasStemPlayableAudio;
    
    List<TextOptionModel> textOptionModels = [];
    for(QuizModelQuestions? item in widget.data?.questions??[]){
      if(item == null) continue;
      item.options?.forEach((element) {
        if(element?.isAnswer??false){
          textOptionModels.add(TextOptionModel(
            item.position??0,
            "",
          ));
        }
      });
    }

    List<SubtitlesParagraphModel> parseAssParagraph = KaraokeSubtitlesUtils.parseAssParagraph(
      quizModelStems.text, 
      assText, 
      options: textOptionModels,
      endBlank: true,
    );
    paragraphList.clear();

    for(int i = 0; i < parseAssParagraph.length; i++){

      List<SubtitlesSentenceModel> assSentences = parseAssParagraph[i].sentences;

      List<_SentenceModel> sentences = [];

      for(int j = 0; j < assSentences.length; j++){
        List<AssBlankSubtitle> blankWords = assSentences[j].blankWords;
        
        sentences.add(_SentenceModel(
          words: blankWords,
          startTime: assSentences[j].sentenceStartTime,
          endTime: assSentences[j].sentenceEndTime,
        ));

      }

      paragraphList.add(_ParagraphModel(sentences: sentences));

    }


    List<QuizModelQuestions?> questions = widget.data?.questions ?? [];
    if(questions.isEmpty) return;
    for(int a = 0; a < questions.length; a++){
      QuizModelQuestions? item = questions[a];
      if(item == null) continue;

      List<ContextChoiceOptionModel> optionList = [];
      for(QuizModelQuestionsOptions? optionItem in item.options ?? []){
        if(optionItem == null) continue;
        
        optionList.add(ContextChoiceOptionModel(
          text: optionItem.text,
          audio: optionItem.audioUrl,
          audioFile: optionItem.audioFileUrl,
          video: optionItem.video,
          videoController: quizModelConfig.optionIsVideo ? TipsVideoWidgetController() : null,
          isAnswer: optionItem.isAnswer??false,
        ));
      }

      // optionList.shuffle();

      allOptions.add(ContextChoiceOptionGroupModel(
        index: a,
        question: item.question,
        options: optionList,
        position: item.position,
        correctAnswer: optionList.firstWhere((element) => element.isAnswer == true).text??"",
        answerAnalysis: item.explanation,
      ));
    }

    allOptions.sort((a, b) => (a.position??0).compareTo(b.position??0));

    if(mounted) setState(() {});
    
  }

  Future<void> _stopAllOptionVideos({ContextChoiceOptionModel? except}) async{
    for (final group in allOptions) {
      for (final option in group.options) {
        if (option != except) {
          await option.videoController?.stopAndReset();
        }
        option.isPlaying = false;
      }
    }
    if(mounted) setState(() {});
  }

  Future<void> _prepareOptionVideoPlay(ContextChoiceOptionModel option) async{
    await audioPlayerEx.pause();
    clearRead();
    await stemVideoController?.stopAndReset();
    await _stopAllOptionVideos(except: option);
  }

  Future<void> _playOptionVideo(ContextChoiceOptionModel option) async{
    await _prepareOptionVideoPlay(option);
    option.isPlaying = true;
    if(mounted) setState(() {});
    try {
      await option.videoController?.playOnce();
    } finally {
      option.isPlaying = false;
      if(mounted) setState(() {});
    }
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state)async{
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.pause();
        await stemVideoController?.stopAndReset();
        await _stopAllOptionVideos();
      } 
    });
  }

  Future<void> initAudio() async{
    if(isDemo) return;
    if(quizModelConfig.stemIsVideo) return;
    if(quizModelStems.audioFileUrl == null && quizModelStems.audioUrl == null) return;
    
    double playSpeed = QuizPlayConfig.of(context).playSpeed;
    _stemAudioSpeed = playSpeed;
    await audioPlayerEx.setReleaseMode(ReleaseMode.stop);

    audioPlayerEx.onPositionChanged.listen((position) async{
      _stemAudioPosition = position;
      if (_stemAudioDuration == Duration.zero) {
        final d = await audioPlayerEx.getDuration();
        _stemAudioDuration = d ?? Duration.zero;
      }
      if (mounted) setState(() {});
      if(position.inMilliseconds == 0) return;
      if(audioPlayerEx.state != PlayerState.playing) return;
      int mill = position.inMilliseconds;

      if(currentOptionGroupEndTime != null){
        if(mill >= currentOptionGroupEndTime!.inMilliseconds){
          await audioPlayerEx.pause();
          clearRead();
          return;
        }
      }
      
      for(int i = 0; i < paragraphList.length; i++){
        List<_SentenceModel> sentenceList = paragraphList[i].sentences;

        for(int j = 0; j < sentenceList.length; j++){
          List<AssBlankSubtitle> words = sentenceList[j].words;

          for (int t = 0; t < words.length; t++) {
            if (mill > words[t].startTime && mill <= words[t].endTime) {
              words[t].isRead = true;
            } else {
              words[t].isRead = false;
            }
          }
          
          if(_canReplayStemSentence &&
              mill >= (sentenceList[j].startTime??0) &&
              mill <= (sentenceList[j].endTime??0)){
            sentenceList[j].isReadSelect = true;
            // 进入新句子时滚动到该句子（节流）
            if (_lastScrollParIndex != i || _lastScrollSenIndex != j) {
              scrollToSentence(i, j);
            }
          }else{
            sentenceList[j].isReadSelect = false;
          }

        }

      }
      
    });

    _stemAudioStateSub?.cancel();
    _stemAudioStateSub = audioPlayerEx.onPlayerStateChanged.listen((state) {
      _stemAudioIsPlaying = state == PlayerState.playing;
      if (mounted) setState(() {});
    });
    try {
      if(quizModelStems.audioFileUrl != null){
        await audioPlayerEx.setSource(DeviceFileSource(quizModelStems.audioFileUrl!));
      }else if(quizModelStems.audioUrl != null){
        await audioPlayerEx.setSource(UrlSource(quizModelStems.audioUrl!));
      }

      await audioPlayerEx.setPlaybackRate(playSpeed);
      final d = await audioPlayerEx.getDuration();
      _stemAudioDuration = d ?? Duration.zero;
      if(stemAudioAllow) {
        audioPlayerEx.resume();
      }
    } catch (_) {}
    
    if(mounted) setState(() {});
  }

  /// 滚动到指定句子
  Future<void> scrollToSentence(int parIndex, int senIndex) async{
    if(!mounted) return;
    if(QuizPlayConfig.of(context).isDemo) return;
    if(!isHasAss) return;
    if(parIndex < 0 || parIndex >= paragraphList.length) return;
    if(senIndex < 0 || senIndex >= paragraphList[parIndex].sentences.length) return;

    final BuildContext? ctx = paragraphList[parIndex].sentences[senIndex].key.currentContext;
    if (ctx != null) {
      try {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          alignment: 0.5,
        );
      } catch (_) {}
    }
    _lastScrollParIndex = parIndex;
    _lastScrollSenIndex = senIndex;
  }

  /// 获取下一个选项组
  Future<void> getNextOptionGroup() async{
    double playSpeed = QuizPlayConfig.of(context).playSpeed;
    
    bool isAllComplete = true;

    for(int i = 0; i < allOptions.length; i++){
      if(allOptions[i].isComplete) continue;
      isAllComplete = false;

      List<ContextChoiceOptionModel> options = allOptions[i].options;

      if(quizModelConfig.optionIsAudio && !isDemo){
        for(int j = 0; j < options.length; j++){
          Duration? audioDuration = await PlayAudioUtils.getAudioDuration(
            initSpeed: playSpeed,
            audioUrl: options[j].audio,
            audioFileUrl: options[j].audioFile,
          );
          options[j].audioDuration = audioDuration;
        }
      }
      currentShowOptionGroup = allOptions[i];
      currentShowOptionGroup?.index = i;
      break;
    }
    currentShowOptionGroup?.options.shuffle();
    if(mounted) setState(() {});

    logStep.startTime = DateTime.now();
    logStep.mode = QuizLogMode.match;
    logStep.trigger = QuizLogTrigger.click;
    logStep.details = QuizLogStepDetails(
      target: currentShowOptionGroup?.correctAnswer,
    );

    if(isAllComplete){
      // 所有选项组都完成了
      currentOptionGroupStartTime = null;
      currentOptionGroupEndTime = null;
      if(mounted) setState(() {});
    }else{
      getCurrentOptionGroupStartTime();
    }
  }

  /// 清空着色
  void clearRead(){

    for(int i = 0; i < paragraphList.length; i++){
      List<_SentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        sentenceList[j].isReadSelect = false;
        List<AssBlankSubtitle> words = sentenceList[j].words;
        for (int t = 0; t < words.length; t++) {
          words[t].isRead = false;
        }
      }
    }

    if(mounted) setState(() {});
  }


  /// 验证答案
  Future<void> verifyAnswer() async{
    
    try {
      if(currentShowOptionGroup?.optionSelect?.isSelect == true) return;
    
      // 选出正确答案
      List<ContextChoiceOptionModel> options = currentShowOptionGroup?.options ?? [];
      ContextChoiceOptionModel? correctOption;
      for(int i = 0; i < options.length; i++){
        if(options[i].isAnswer){
          correctOption = options[i];
          break;
        }
      }

      currentShowOptionGroup?.optionSelect?.isSelect = true;
      if(mounted) setState(() {});

      logStep.endTime = DateTime.now();
      logStep.details?.match = currentShowOptionGroup?.optionSelect?.text;
      logModel.steps.add(logStep.copyWith());
      if(mounted) widget.listener?.onStep?.call(logModel);

      if(correctOption?.text == currentShowOptionGroup?.optionSelect?.text){
        // 答案正确
        
        currentShowOptionGroup?.isComplete = true;
        currentShowOptionGroup?.isAnswerCorrect = true;
        currentShowOptionGroup?.optionSelect = null;
        correctOption?.isShowGreen = true;
        if(mounted) setState(() {});
        
        AssetAudioUtils.playBingo();
        completedBlank();
        checkBehindSentence();
      }else{
        // 答案错误
        
        currentShowOptionGroup?.optionSelect?.isShake = true;
        currentShowOptionGroup?.optionErrorCount++;
        if(mounted) setState(() {});

        AssetAudioUtils.playErr();

        currentShowOptionGroup?.optionSelect?.isShake = false;
        if(mounted) setState(() {});

        errorCount ++;
        if(mounted){
          bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
          if(isContinue == false) return;
        }

        currentShowOptionGroup?.optionSelect = null;
        if(currentShowOptionGroup?.optionErrorCount == maxErrorCount){
          currentShowOptionGroup?.isComplete = true;
          showAnswerAnalysis();
          completedBlank();
          checkBehindSentence();

          ///正确答案显示绿色
          correctOption?.isShowGreen = true;

        }
        if(mounted) setState(() {});
      }
    } finally{
    }


  }

  /// 弹出答案解析
  void showAnswerAnalysis(){
    isShowAnswerAnalysis = true;
    unawaited(stemVideoController?.stopAndReset());
    unawaited(_stopAllOptionVideos());
    if(mounted) setState(() {});
    
  }

  void _closeBottomSheet() {
    isShowAnswerAnalysis = false;
    if(mounted) setState(() {});
  }

  /// 判断后面的句子是否有暂停表示 如果没有就播放
  Future<void> checkBehindSentence() async{
    int position = currentShowOptionGroup?.position??0;
    bool isFind = false;

    for(int i = 0; i < paragraphList.length; i++){
      List<_SentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        List<AssBlankSubtitle> words = sentenceList[j].words;
        for(int t = 0; t < words.length; t++){
          if(!words[t].isCloze) continue;
          if(words[t].isComplete) continue;
          if(KaraokeSubtitlesUtils.publicRegexBlank.hasMatch(words[t].text)){
            Match? match = KaraokeSubtitlesUtils.publicRegexBlank.firstMatch(words[t].text);
            if(match == null) continue;
            String posStr = words[t].text.replaceAll("{{", "").replaceAll("}}", "");
            int? pos = int.tryParse(posStr);
            if(pos == null) continue;
            if(position > pos) continue;
            isFind = true;
            break;
          }
        }
        if(isFind) break;
      }
      if(isFind) break;

    }
    
    if(!isFind) {
      currentOptionGroupStartTime = null;
      currentOptionGroupEndTime = null;
      stemAudioAllow = quizModelConfig.isStemAudioPermitted &&
          !quizModelConfig.stemIsVideo &&
          _hasStemPlayableAudio;
      if(mounted) setState(() {});
      if(stemAudioAllow){
        audioPlayerEx.resume();
      }
      
    }

  }

  /// 完成播放空格
  Future<void> completedBlank() async{
    int? position = currentShowOptionGroup?.position;

    for(int i = 0; i < paragraphList.length; i++){
      List<_SentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        List<AssBlankSubtitle> words = sentenceList[j].words;
        for (int t = 0; t < words.length; t++) {
          
          if(!words[t].isCloze) continue;
          if(words[t].isComplete) continue;
          if(KaraokeSubtitlesUtils.publicRegexBlank.hasMatch(words[t].text)){
            Match? match = KaraokeSubtitlesUtils.publicRegexBlank.firstMatch(words[t].text);
            if(match == null) continue;
            String posStr = words[t].text.replaceAll("{{", "").replaceAll("}}", "");
            int? pos = int.tryParse(posStr);
            if(pos == position){
              words[t].isComplete = true;
              if(mounted) setState(() {});
              return;
            }
          }

        }
      }
    }
    
  }

  /// 是否做到该位置
  bool isCurrentPosition(int paragraphIndex, int sentenceIndex, int wordIndex){
    int? currentPos = currentShowOptionGroup?.position;
    if(currentPos == null) return false;
    int pIndex = -1;
    int sIndex = -1;
    int wIndex = -1;

    for(int i = 0; i < paragraphList.length; i++){
      List<_SentenceModel> sentences = paragraphList[i].sentences;
      for(int j = 0; j < sentences.length; j++){
        List<AssBlankSubtitle> words = sentences[j].words;
        for(int t = 0; t < words.length; t++){
          if(!words[t].isCloze) continue;

          Match? match = KaraokeSubtitlesUtils.publicRegexBlank.firstMatch(words[t].text);
          if(match == null) continue;
          String posStr = words[t].text.replaceAll("{{", "").replaceAll("}}", "");
          int? pos = int.tryParse(posStr);
          if(pos == currentPos){
            pIndex = i;
            sIndex = j;
            wIndex = t;
            break;
          }
        }
        if(wIndex != -1) break;
      }
      if(wIndex != -1) break;
    }

    /// 判断：如果 int paragraphIndex, int sentenceIndex, int wordIndex 是否在 pIndex sIndex wIndex后面
    if (paragraphIndex < pIndex) {
      return true;
    }
    if (paragraphIndex == pIndex && sentenceIndex < sIndex) {
      return true;
    }
    if (paragraphIndex == pIndex && sentenceIndex == sIndex && wordIndex <= wIndex) {
      return true;
    }

    return false;


  }

  /// 下一题
  Future<void> nextOptionGroup() async{
    try {
      await stemVideoController?.stopAndReset();
      await _stopAllOptionVideos();
      getNextOptionGroup();

      // 设置播放起始位置 为 当前显示的选项(currentShowOptionGroup?.position)位置 匹配题干文本前一个填空

      _SentenceModel? sentence = getCurrentNextSentence();
      if(stemAudioAllow){
        if(sentence != null){
          audioPlayerEx.seek(Duration(milliseconds: sentence.startTime??0));
        }
        
        audioPlayerEx.resume();
      }
      
    } finally{
    }
     
  }

  /// 下一个练习
  Future<void> nextExercise() async{
    await stemVideoController?.stopAndReset();
    await _stopAllOptionVideos();
    logModel.endTime = DateTime.now();
    if(mounted) widget.listener?.onFinish?.call(logModel);
  }

   /// 是否全部完成
  bool isAllCompleteQuiz(){

    int clozeSize = 0;
    int completeSize = 0;

    for(int i = 0; i < paragraphList.length; i++){
      List<_SentenceModel> sentences = paragraphList[i].sentences;
      for(int j = 0; j < sentences.length; j++){
        List<AssBlankSubtitle> words = sentences[j].words;
        for(int t = 0; t < words.length; t++){
          if(words[t].isCloze){
            clozeSize ++;
            if(words[t].isComplete){
              completeSize++;
            }
          }
        }
      }
    }

    return clozeSize == completeSize;
  }


  /// 获取当前选项组的句子开始结束时间
  void getCurrentOptionGroupStartTime(){
     currentOptionGroupStartTime = Duration.zero;
    currentOptionGroupEndTime = null;
    _SentenceModel? sentence = getCurrentNextSentence();
    
    if(sentence != null){
      currentOptionGroupStartTime = Duration(milliseconds: sentence.startTime??0);
    }
    // 获取当前选项组句子的结束时间
    for(int i = 0; i < paragraphList.length; i++){
      List<_SentenceModel> sentences = paragraphList[i].sentences;
      for(int j = 0; j < sentences.length; j++){
        List<AssBlankSubtitle> words = sentences[j].words;
        for(int t = 0; t < words.length; t++){
          if(words[t].isCloze && !words[t].isComplete){
            currentOptionGroupEndTime = Duration(milliseconds: sentences[j].endTime??0);
            if(mounted) setState(() {});
            return;
          }
        }
      }
    }

  }
  

  /// 获取当前句子
  _SentenceModel? getCurrentNextSentence(){

    int pIndex = -1;
    int sIndex = -1;
    int wIndex = -1;

    bool isCurrent = false;
    int? currentPos = currentShowOptionGroup?.position;
    if(currentPos == null) return null;
    for(int i = 0; i < paragraphList.length; i++){
      List<_SentenceModel> sentences = paragraphList[i].sentences;
      for(int j = 0; j < sentences.length; j++){
        List<AssBlankSubtitle> words = sentences[j].words;
        for(int t = 0; t < words.length; t++){
          if(!words[t].isCloze) continue;

          Match? match = KaraokeSubtitlesUtils.publicRegexBlank.firstMatch(words[t].text);
          if(match == null) continue;
          String posStr = words[t].text.replaceAll("{{", "").replaceAll("}}", "");
          int? pos = int.tryParse(posStr);
          if(pos == currentPos){
            isCurrent = true;
            break;
          }

          pIndex = i;
          sIndex = j;
          wIndex = t;
        }
        if(isCurrent) break;
      }
      if(isCurrent) break;
    }

    if(isCurrent && pIndex != -1 && sIndex != -1 && wIndex != -1){
      // 从当前单词位置开始，查找下一个单词
      for(int i = pIndex; i < paragraphList.length; i++){
        List<_SentenceModel> sentences = paragraphList[i].sentences;
        int startJ = (i == pIndex) ? sIndex : 0;
        for(int j = startJ; j < sentences.length; j++){
          List<AssBlankSubtitle> words = sentences[j].words;
          int startT = (i == pIndex && j == sIndex) ? wIndex + 1 : 0;
          if(startT < words.length){
            return sentences[j];
          }
        }
      }
    }
    return null;
  }


  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(24.wMin),
      margin: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom,
        left: MediaQuery.of(context).padding.left,
        right: MediaQuery.of(context).padding.right,
      ),
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                _buildStemWidget(),
                Container(width: 2.wMin, color: QuizPlayConfig.of(context).quizPlayStyle.cBorderSecondary),
                _buildOptionsWidget(),
              ],
            ),
          ),
          _buildBottomPlayerController(),
        ],
      ),
    );
  }



  Widget _buildStemWidget(){
    return Expanded(
      flex: 60,
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(32.wMin),
          child: Column(
            spacing: 16.wMin,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Visibility(
              //   visible: quizModelConfig.stemIsVideo,
              //   child: Center(
              //     child: Container(
              //       margin: EdgeInsets.only(bottom: 24.wMin),
              //       child: TipsVideoWidget(
              //         posterPath: (quizModelStems.imageUrl?.trim().isNotEmpty ?? false)
              //             ? quizModelStems.imageUrl!.trim()
              //             : "",
              //         videoPath: quizModelStems.video?.videoUrl ?? "",
              //         autoPlayMuted: quizModelStems.video?.isMute ?? false,
              //         width: 280.wMin,
              //         height: 280.wMin,
              //         glossList: quizModelStems.gloss,
              //         startSeconds: quizModelStems.video?.startSeconds,
              //         endSeconds: quizModelStems.video?.endSeconds,
              //         lines: quizModelStems.video?.lines,
              //         ass: quizModelStems.video?.ass,
              //         translateAss: quizModelStems.video?.chineseTranslateAss,
              //         controller: stemVideoController,
              //         onWillPlay: _prepareStemVideoPlay,
              //       ),
              //     ),
              //   ),
              // ),
             
              ...List.generate(paragraphList.length, (index){
                return _buildStemSentenceWidget(paragraphList[index], index);
              }),
            ],
          ),
        ),
      ),
    );

  }

  Widget _buildBottomPlayerController() {
    final style = QuizPlayConfig.of(context).quizPlayStyle;
    final showPageTypeButton =
        QuizPlayConfig.of(context).listener?.onPageTypeTap != null;
    final abStart = currentOptionGroupStartTime;
    final abEnd = currentOptionGroupEndTime;
    final enableABRepeat =
        abStart != null &&
        abEnd != null &&
        abEnd > abStart;
    return Visibility(
      visible: stemAudioAllow,
      child: Container(
        padding: EdgeInsets.all(24.wMin),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: style.cBorderSecondary,
              width: 2.wMin,
            ),
          ),
        ),
        child: vp.PlayerControllerWidget(
          style: vp.PlayerControllerStyle(
            cSurfaceLayerElevated: style.cSurfaceLayerElevated,
            cBorderDark: style.cBorderDark,
            cBorderDefault: style.cBorderDefault,
            cBorderPrimary: style.cBorderPrimary,
            cFeedbackInfoBackground: style.cFeedbackInfoBackground,
            cSurfaceBrand: style.cSurfaceBrand,
            cSurfacePlayerBackground: style.cSurfacePlayerBackground,
            cSurfacePlayerOverlay: style.cSurfacePlayerOverlay,
            cTextBrand: style.cTextBrand,
            cTextPrimary: style.cTextPrimary,
            cTextSecondary: style.cTextSecondary,
            cTextTertiary: style.cTextTertiary,
          ),
          playerConfig: vp.PlayerControllerConfig(

            isPlaying: _stemAudioIsPlaying,
            duration: _stemAudioDuration,
            position: _stemAudioPosition,
            isShowPreviousNext: false,
            isShowPreviousNextSentence: false,
            isABRepeat: enableABRepeat,
            abRepeatStartPosition: abStart ?? Duration.zero,
            abRepeatEndPosition: abEnd ?? Duration.zero,
            onPlayPause: (playing) async {
              if (playing) {
                if (_shouldReplayCurrentSegment()) {
                  if (abStart != null && abEnd != null && abEnd > abStart) {
                    await audioPlayerEx.seek(abStart);
                  }
                }
                await audioPlayerEx.resume();
              } else {
                await audioPlayerEx.pause();
              }
              if (mounted) setState(() {});
            },
            onSeek: (position) async {
              if (abStart != null && abEnd != null && abEnd > abStart) {
                final int nextMs = position.inMilliseconds.clamp(
                  abStart.inMilliseconds,
                  abEnd.inMilliseconds,
                );
                await audioPlayerEx.seek(Duration(milliseconds: nextMs));
                return;
              }
              await audioPlayerEx.seek(position);
            },
          ),
          speedMultiplierConfig: vp.PlayerControllerSpeedMultiplierConfig(
            isShowSpeedMultiplier: true,
            speedMultiplier: _stemAudioSpeed,
            speedList: QuizPlayConfig.of(context).playSpeedList,
            onSpeedMultiplierChange: (value) async {
              _stemAudioSpeed = value;
              await audioPlayerEx.setPlaybackRate(value);
              if (mounted) setState(() {});
            },
          ),
          customCenterWidget:
              showPageTypeButton ? const PlayerPageTypeButton() : null,
        ),
      ),
    );
  }

  bool _isStemAudioLockedAtSentenceEnd() {
    final end = currentOptionGroupEndTime;
    if (end == null) return false;
    if (_stemAudioIsPlaying) return false;
    return _stemAudioPosition >= end;
  }

  bool _shouldReplayCurrentSegment() {
    final Duration? start = currentOptionGroupStartTime;
    final Duration? end = currentOptionGroupEndTime;
    if (start == null || end == null || end <= start) return false;
    return _isStemAudioLockedAtSentenceEnd();
  }

  Widget _buildStemSentenceWidget(_ParagraphModel paragrap, int paragrapIndex){
  
    return Wrap(
      runSpacing: 10.wMin,
      spacing: quizModelConfig.stemIsAudio ? 0 : 0,
      children: _buildGetStemSentenceWidgets(paragrap, paragrapIndex),
    );
  }

  List<Widget> _buildGetStemSentenceWidgets(_ParagraphModel paragrap, int paragrapIndex){
    List<_SentenceModel> sentences = paragrap.sentences;
    List<Widget> widgets = [];
    for(int i = 0; i < sentences.length; i++){
      List<AssBlankSubtitle> words = sentences[i].words;

      for(int j = 0; j < words.length; j++){
        if(j == 0) {
          // 句子锚点 + 间距
          widgets.add(Container(width: 10.wMin, key: sentences[i].key));
        }
        if(words[j].isCloze && !quizModelConfig.stemIsAudio) continue;
        widgets.add(_buildStemTextItemWidget(sentences[i], words[j], paragrapIndex, i, j));
      }
    }

    return widgets;
  }

  Widget _buildStemTextItemWidget(_SentenceModel data, AssBlankSubtitle word, int paragrapIndex, int sentenceIndex, int wordIndex){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    bool isCurrent = false;
    if(currentShowOptionGroup != null){
      // 如果没有到这一句 也就是当前选项 其他灰色
      isCurrent = isCurrentPosition(paragrapIndex, sentenceIndex, wordIndex);
    }

    if(isAllCompleteQuiz()) isCurrent = true;

    TextStyle textStyle = TextStyle(
      fontSize: 48.wMin * quizPlayStyle.fontSizeMultiple,
      color: quizPlayStyle.cTextPrimary.withValues(alpha: isCurrent ? 1 : 0.6),
      fontWeight: FontWeight.w500,
    );

    return TapScaleWidget(
      scale: 1,
      testId: '${widget.data?.type ?? 'unknown'}_option_${wordIndex}',
      testLabel: word.text,
      onTap: _canReplayStemSentence ? () async{
        if(!isCurrent) return;

        clearRead();
        data.isReadSelect = true;
        if(mounted) setState(() {});
        await audioPlayerEx.seek(Duration(milliseconds: data.startTime??0));
        audioPlayerEx.resume();

      } : null,
      child: Container(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: _canReplayStemSentence && data.isReadSelect
              ? quizPlayStyle.cFeedbackInfoBackground
              : (quizModelConfig.stemIsAudio
                    ? quizPlayStyle.cSurfaceTertiary
                    : null),
        ),
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                word.leftSpace,
                style: textStyle,
              ),
              Visibility(
                visible: !word.isCloze,
                child: Container(
                  margin: EdgeInsets.zero,
                  padding: EdgeInsets.zero,
                  decoration: BoxDecoration(
                    color: word.isRead && !quizModelConfig.stemIsAudio ? quizPlayStyle.cTextBrand : null,
                  ),
                  child: Opacity(
                    opacity: quizModelConfig.stemIsAudio ? 0 : 1,
                    child: Text(
                      word.text,
                      style: textStyle,
                    ),
                  ),
                ),
              ),
              Visibility(
                visible: word.isCloze,
                child: _buildProgressFlagWidget(word, isCurrent),
              ),
              Text(
                word.rightSpace,
                style: textStyle,
              ),
            ],
          ),
        ),
      ),
    );

  }

  Widget _buildProgressFlagWidget(AssBlankSubtitle word, bool isComplete){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    int currentOptionGroupIndex = currentShowOptionGroup?.index ?? 0;

    int groupNumber = int.tryParse(word.text.replaceAll("{{", "").replaceAll("}}", "")) ?? 0;

    bool isAllComplete = isAllCompleteQuiz();

    return Opacity(
      opacity: isComplete ? 1 : 0.6,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 2.wMin,
        children: [
          Container(
            padding: EdgeInsets.symmetric(vertical: 2.wMin),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Image.asset(
                  "assets/images/icon_progress_flag.png",
                  package: "quiz_play",
                  height: 28.wMin,
                ),
                Text(
                  "$groupNumber",
                  style: TextStyle(
                    fontSize: 24.wMin,
                    color: currentOptionGroupIndex + 1 == groupNumber && !isAllComplete ? quizPlayStyle.cTextBrand : quizPlayStyle.cTextPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 6.wMin,
            // height: 69.wMin,
            height: double.infinity,
            decoration: BoxDecoration(
              color: quizPlayStyle.cBorderQuaternary,
              borderRadius: BorderRadius.horizontal(right: Radius.circular(2.wMin)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsWidget(){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    /// 帮我完成下面的逻辑 
    /// 每个选项组有两次机会 两次机会后或者回答正确后按钮变为下一题 如果是最后一题 按钮变为下一个练习 在[currentShowOptionGroup]有字段满足这些逻辑
    /// 确认按钮点击后，判断是否回答正确
    /// 回答正确：下一题或下一个练习
    /// 第一次回答错误：再试一次 第二次回答错误：下一题或下一个练习 currentOptionAnswerText分别为不对哦，再想想看？/很遗憾，还是错了/回答正确
    /// 请把buttonType赋值

    Color currentOptionAnswerTextColor = Colors.transparent;
    String currentOptionAnswerText = "";
    String buttonText = "确认";
    bool buttonEnabled = currentShowOptionGroup?.optionSelect != null;
    // 0：确认 1:下一题 2:下一个练习
    int buttonType = 0;
    
    // 根据是否选择选项来设置按钮颜色
    Color buttonColor = buttonEnabled ? quizPlayStyle.cBgBrand : quizPlayStyle.cInverseGray;
    
    if (currentShowOptionGroup?.isAnswerCorrect == true) {
      // 回答正确的情况
      buttonEnabled = true;
      currentOptionAnswerText = "回答正确";
      currentOptionAnswerTextColor = quizPlayStyle.cFeedbackSuccessText;
      buttonColor = quizPlayStyle.cSurfaceSuccess;
      
      if (currentShowOptionGroup?.index == allOptions.length - 1) {
        // 如果是最后一题，按钮变为"下一个练习"
        buttonText = "下一个练习";
        buttonType = 2;
      } else {
        // 否则按钮变为"下一题"
        buttonText = "下一题";
        buttonType = 1;
      }
    } else if (currentShowOptionGroup?.optionErrorCount == 1) {
      // 第一次回答错误的情况
      buttonEnabled = currentShowOptionGroup?.optionSelect != null;
      currentOptionAnswerText = "不对哦，再想想看？";
      currentOptionAnswerTextColor = quizPlayStyle.cFeedbackWarningText;
      buttonText = "再试一次";
      buttonColor = buttonEnabled ? quizPlayStyle.cBgBrand : quizPlayStyle.cInverseGray;
      buttonType = 0;
    } else if ((currentShowOptionGroup?.optionErrorCount??0) == maxErrorCount) {
      // 第二次回答错误的情况
      buttonEnabled = true;
      currentOptionAnswerText = "很遗憾，还是错了";
      currentOptionAnswerTextColor = quizPlayStyle.cFeedbackErrorText;
      buttonColor = quizPlayStyle.cSurfaceError;
      
      if (currentShowOptionGroup?.index == allOptions.length - 1) {
        // 如果是最后一题，按钮变为"下一个练习"
        buttonText = "下一个练习";
        buttonType = 2;
      } else {
        // 否则按钮变为"下一题"
        buttonText = "下一题";
        buttonType = 1;
      }
    } else {
      // 初始状态或其他情况
      buttonText = "确认";
      buttonType = 0;
      buttonColor = buttonEnabled ? quizPlayStyle.cBgBrand : quizPlayStyle.cInverseGray;
    }
    
    return Expanded(
      flex: 40,
      child: LayoutBuilder(
        builder: (context, constraints) {
          double maxHeight = constraints.maxHeight;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: double.infinity,
                margin: EdgeInsets.all(24.wMin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "第 ${(currentShowOptionGroup?.index??0)+1}/${allOptions.length} 小题",
                      style: TextStyle(
                        fontSize: 38.wMin,
                        color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 10.wMin),
                    Visibility(
                      visible: currentShowOptionGroup?.question != null,
                      child: Container(
                        margin: EdgeInsets.only(bottom: 16.wMin),
                        child: Text(
                          currentShowOptionGroup?.question??"",
                          style: TextStyle(
                            fontSize: 40.wMin * quizPlayStyle.fontSizeMultiple,
                            fontWeight: FontWeight.w500,
                            color: quizPlayStyle.cTextPrimary,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            Column(
                              spacing: 24.wMin,
                              children: List.generate(currentShowOptionGroup?.options.length??0, (index){
                                ContextChoiceOptionModel? option = currentShowOptionGroup?.options[index];
                                if(option == null) return Container();
                                return _buildOptionsItemWidget(option, index);
                              }),
                            ),
                            
                          ],
                        ),
                      ),
                    ),
                    
                    Container(
                      width: double.infinity,
                      alignment: Alignment.center,
                      margin: EdgeInsets.only(bottom: 10.wMin),
                      child: Text(
                        currentOptionAnswerText,
                        style: TextStyle(
                          fontSize: 28.wMin,
                          color: currentOptionAnswerTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                
                    ButtonWidget(
                      width: double.infinity,
                      height: 80.wMin,
                      borderRadius: 8.wMin,
                      text: buttonText,
                      color: buttonColor,
                      fontColor: quizPlayStyle.cInverseTextLight,
                      fontSize: 32.wMin,
                      fontWeight: FontWeight.w500,
                      sclae: 1.01,
                      testId: '${widget.data?.type ?? 'unknown'}_option',
                      testLabel: buttonText,
                      onTap: !buttonEnabled ? null : () {
                        if(!buttonEnabledFlag) return;
                        buttonEnabledFlag = false;
                
                        if(buttonType == 0){
                          verifyAnswer();
                        }else if(buttonType == 1){
                          nextOptionGroup();
                        }else if(buttonType == 2){
                          nextExercise();
                        }

                        Future.delayed(const Duration(milliseconds: 300), () {
                          buttonEnabledFlag = true;
                        });

                      },
                    ),
                    
                  ],
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 200),
                left: 0,
                right: 0,
                bottom: isShowAnswerAnalysis ? 0 : -maxHeight - 300.wMin,
                child: TapScaleWidget(
                  scale: 1,
                  testId: '${widget.data?.type ?? 'unknown'}_overlay_mask',
                  testLabel: '遮罩',
                  onTap: () {
                    _closeBottomSheet();
                  },
                  child: AnswerAnalysisWidget(
                    boxMaxHeight: maxHeight,
                    correctAnswer: currentShowOptionGroup?.correctAnswer,
                    answerAnalysis: currentShowOptionGroup?.answerAnalysis,
                    overlayTestId: '${widget.data?.type ?? 'unknown'}_overlay_mask',
                    overlayTestLabel: '遮罩',
                    closeTestId: '${widget.data?.type ?? 'unknown'}_close_button',
                    closeTestLabel: '关闭',
                    onClose: () {
                      _closeBottomSheet();
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  
  Widget _buildOptionsItemWidget(ContextChoiceOptionModel option, int index){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    /// 是否显示文字删除线
    bool isShowDeleteLine = false;

    Color bgColor = quizPlayStyle.cSurfaceQuaternary.withValues(alpha: (quizModelConfig.optionIsAudio) ? 0.9 :0.6);
    Color borderColor = quizPlayStyle.cBorderPrimary;
    if((option.isSelect && option.isAnswer) || option.isShowGreen){
      borderColor = quizPlayStyle.cFeedbackSuccessBorder;
    }else if(option.isSelect && !option.isAnswer){
      borderColor = quizPlayStyle.cBorderSecondary;
      bgColor = Colors.transparent;
      isShowDeleteLine = true;
    }else if(currentShowOptionGroup?.optionSelect?.text == option.text){
      borderColor = quizPlayStyle.cBorderBrand;
    }
    
    return TapScaleWidget(
      testId: '${widget.data?.type ?? 'unknown'}_option_${index}',
      testLabel: option.text,
      onTap: currentShowOptionGroup?.isComplete == true && !option.isShowGreen ? null : () async{
        if(option.isShowGreen){
          showAnswerAnalysis();
          return;
        }
        currentShowOptionGroup?.optionSelect = option;
        if(mounted) setState(() {});
        if(quizModelConfig.optionIsVideo){
          await _playOptionVideo(option);
        }
      },
      scale: 1.01,
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 16.wMin, vertical: 10.wMin),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.wMin),
              color: bgColor,
              border: Border.all(
                color: borderColor,
                width: 2.wMin,
              ),
            ),
            child: Row(
              children: [
                Visibility(
                  visible: quizModelConfig.optionIsAudio,
                  child: Container(
                    margin: EdgeInsets.only(right: 10.wMin),
                    child: PlayIconButton(
                      playing: option.isPlaying,
                      size: 56.wMin,
                      testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${index}',
                      testLabel: option.text,
                      onTap: () async{
                        if(!quizModelConfig.isOptionAudioPermitted) return;
                        if(option.audio == null) return;
                        option.isPlaying = true;
                        if(mounted) setState(() {});
                        await SingletonPlayFileOrNet.playFileOrNet(
                          url: option.audio,
                          filePath: option.audioFile,
                          playbackRate: QuizPlayConfig.of(context).playSpeed,
                        );
                        option.isPlaying = false;
                        if(mounted) setState(() {});
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: Opacity(
                    opacity: option.isSelect && !option.isAnswer ? 0.6 : 1,
                    child: quizModelConfig.optionIsVideo
                        ? SizedBox(
                            width: 220.wMin,
                            height: 220.wMin,
                            child: TipsVideoWidget(
                              posterPath: (quizModelStems.imageUrl?.trim().isNotEmpty ?? false)
                                  ? quizModelStems.imageUrl!.trim()
                                  : "",
                              videoPath: option.video?.videoFileUrl ?? option.video?.videoUrl ?? "",
                              autoPlayMuted: option.video?.isMute ?? false,
                              width: 220.wMin,
                              height: 220.wMin,
                              showLight: false,
                              controller: option.videoController,
                              startSeconds: option.video?.startSeconds,
                              endSeconds: option.video?.endSeconds,
                              lines: option.video?.lines,
                              ass: option.video?.ass,
                              translateAss: option.video?.chineseTranslateAss,
                              enableInternalTapToPlay: false,
                              onWillPlay: () async{
                                await _prepareOptionVideoPlay(option);
                              },
                              onPlayingChanged: (playing) {
                                option.isPlaying = playing;
                                if(mounted) setState(() {});
                              },
                            ),
                          )
                        : Row(
                            children: [
                              Visibility(
                                visible: !quizModelConfig.optionIsAudio,
                                child: Expanded(
                                  child: Text(
                                    option.text??"",
                                    style: TextStyle(
                                      fontSize: 40.wMin * quizPlayStyle.fontSizeMultiple,
                                      fontWeight: FontWeight.w500,
                                      color: quizPlayStyle.cTextPrimary,
                                      decoration: isShowDeleteLine ? TextDecoration.lineThrough : null,
                                      decorationColor: quizPlayStyle.cTextQuaternary,
                                      decorationThickness: 1.wMin,
                                    ),
                                  ),
                                ),
                              ),
                              Visibility(
                                visible: quizModelConfig.optionIsAudio,
                                child: PlayAudioWaveWidget(
                                  key: ValueKey(option.isPlaying),
                                  playing: option.isPlaying,
                                  audioDuration: option.audioDuration,
                                  height: 40.wMin,
                                ),
                              ),
                                
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          Visibility(
            visible: option.isShowGreen,
            child: Positioned(
              right: 2.wMin,
              top: 2.wMin,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 4.wMin),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(2.wMin),
                    bottomRight: Radius.circular(2.wMin),
                    topRight: Radius.circular(10.wMin),
                    bottomLeft: Radius.circular(6.wMin),
                  ),
                  color: quizPlayStyle.cSurfaceQuaternary,
                ),
                child: Text(
                  "解析",
                  style: TextStyle(
                    fontSize: 18.wMin,
                    color: quizPlayStyle.cTextSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

}

/// 段落
class _ParagraphModel{
  List<_SentenceModel> sentences;

  _ParagraphModel({
    required this.sentences,
  });
}

class _SentenceModel{
  List<AssBlankSubtitle> words;

  /// 句子开始时间
  int? startTime;

  /// 句子结束时间
  int? endTime;

  /// 阅读是否选中
  bool isReadSelect = false;

  /// 键用于滚动定位
  final GlobalKey key = GlobalKey();

  _SentenceModel({
    required this.words,
    this.startTime,
    this.endTime,
  });
}

class ContextChoiceOptionGroupModel{
  int index;
  /// 答案解析
  List<QuizModelOptionsExplanation?>? answerAnalysis;
  String? question;

  int? position;
  List<ContextChoiceOptionModel> options;
  /// 当前选项组是否完成
  bool isComplete;
  /// 正确答案
  String correctAnswer;

  /// 是否回答正确
  bool isAnswerCorrect = false;

  /// 选项选择的文本
  ContextChoiceOptionModel? optionSelect;

  /// 选项选择错误的次数
  int optionErrorCount = 0;

  ContextChoiceOptionGroupModel({
    required this.index,
    required this.options,
    required this.correctAnswer,
    this.answerAnalysis,
    this.position,
    this.question,
    this.isComplete = false,
  });
}

class ContextChoiceOptionModel{
  String? text;
  String? audio;
  String? audioFile;
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;
  bool isPlaying = false;
  bool isAnswer;
  bool isSelect = false;
  bool isShake = false;
  Duration? audioDuration;

  /// 显示绿色
  bool isShowGreen = false;

  ContextChoiceOptionModel({
    this.text,
    this.audio,
    this.audioFile,
    this.video,
    this.videoController,
    this.isAnswer = false,
    this.audioDuration,
  });
}
