import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'package:video_player/video_player.dart' as vp hide PlayerState;

import '../component/answer_analysis_widget.dart';
import '../component/button_widgets.dart';
import '../component/play_icon_button.dart';
import '../component/player_page_type_button.dart';
import '../component/tap_scale_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/audio_utils.dart';
import '../utils/config.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/singleton_play_file_or_net.dart';


Map<String, dynamic> test = {
        "uid": 948308,
        "type": "CONTEXT_CHOICE_B",
        "purpose": "LEARN",
        "stems": [
          {
            "text": "It was a sunny morning before the festival.\nLily: Look! Hanfu!\nGrandma: Yes, this is Hanfu.\n\nGrandma looked at the Hanfu carefully.\nGrandma: Oh no! A tear.\nLily: Can we fix it?\n\nThey went to the study to find thread.\nLily: Here! Pink thread.\nGrandma: Good. Pink and white.\n\nGrandma started to sew the tear.\nLily: Slow and careful.\nGrandma: Yes, slow and careful.\n\nThe Hanfu was fixed. Grandma held it up.\nLily: Yay! No tear!\nGrandma: Now, wear it.\n\nAt the festival, Lily wore her Hanfu happily.\nLily: My Hanfu is pink and white.\nGrandma: Beautiful Hanfu.",
            "textAss": "Dialogue:0,0:00:0.00,0:00:2.35,Default,,0,0,0,,{\\k12}It{\\k18}was{\\k7}a{\\k41}sunny{\\k46}morning{\\k37}before{\\k9}the{\\k65}festival.\nDialogue:0,0:00:2.89,0:00:4.08,Default,,0,0,0,,{\\k43}Look!{\\k15}{\\k61}Hanfu!\nDialogue:0,0:00:4.18,0:00:6.49,Default,,0,0,0,,{\\k62}Yes,{\\k44}this{\\k17}is{\\k80}Hanfu.\nDialogue:0,0:00:7.59,0:00:9.66,Default,,0,0,0,,{\\k46}Grandma{\\k28}looked{\\k8}at{\\k12}the{\\k46}Hanfu{\\k67}carefully.\nDialogue:0,0:00:10.53,0:00:13.09,Default,,0,0,0,,{\\k8}Oh{\\k60}no!{\\k47}{\\k14}A{\\k62}tear.\nDialogue:0,0:00:13.22,0:00:14.98,Default,,0,0,0,,{\\k31}Can{\\k51}we{\\k46}fix{\\k45}it?\nDialogue:0,0:00:16.03,0:00:17.95,Default,,0,0,0,,{\\k12}They{\\k27}went{\\k9}to{\\k10}the{\\k38}study{\\k15}to{\\k31}find{\\k50}thread.\nDialogue:0,0:00:18.52,0:00:20.10,Default,,0,0,0,,{\\k55}Here!{\\k17}{\\k31}Pink{\\k55}thread.\nDialogue:0,0:00:20.20,0:00:22.15,Default,,0,0,0,,{\\k49}Good.{\\k42}{\\k31}Pink{\\k13}and{\\k60}white.\nDialogue:0,0:00:23.17,0:00:25.17,Default,,0,0,0,,{\\k52}Grandma{\\k42}started{\\k9}to{\\k35}sew{\\k10}the{\\k52}tear.\nDialogue:0,0:00:26.06,0:00:27.71,Default,,0,0,0,,{\\k65}Slow{\\k16}and{\\k65}careful.\nDialogue:0,0:00:27.81,0:00:30.63,Default,,0,0,0,,{\\k59}Yes,{\\k70}slow{\\k23}and{\\k68}careful.\nDialogue:0,0:00:31.65,0:00:33.12,Default,,0,0,0,,{\\k12}The{\\k47}Hanfu{\\k25}was{\\k63}fixed.\nDialogue:0,0:00:33.39,0:00:34.55,Default,,0,0,0,,{\\k55}Grandma{\\k23}held{\\k11}it{\\k27}up.\nDialogue:0,0:00:35.11,0:00:36.39,Default,,0,0,0,,{\\k44}Yay!{\\k18}{\\k26}No{\\k40}tear!\nDialogue:0,0:00:36.49,0:00:38.28,Default,,0,0,0,,{\\k63}Now,{\\k40}wear{\\k36}it.\nDialogue:0,0:00:39.40,0:00:42.65,Default,,0,0,0,,{\\k15}At{\\k10}the{\\k81}festival,{\\k42}Lily{\\k33}wore{\\k18}her{\\k52}Hanfu{\\k60}happily.\nDialogue:0,0:00:43.16,0:00:45.50,Default,,0,0,0,,{\\k24}My{\\k60}Hanfu{\\k30}is{\\k38}pink{\\k21}and{\\k40}white.\nDialogue:0,0:00:45.60,0:00:47.16,Default,,0,0,0,,{\\k63}Beautiful{\\k90}Hanfu.",
            "audioUrl": "https://track.timelywise.cn/audio/project/F83A0A8C96856BD914B8F203FC784600.mp3?auth_key=1778776225-cq88xn00pq90-0-274a860457e92d1f704e52541bf652d5",
            "styleId": 10,
            "imageUrl": "https://img.timelywise.cn/script/storyboard_sheet_frames/FC3F9B5745616522E111C831FBB6F4A8.webp?auth_key=1778776225-7vs0vbcky0mb-0-0513990d6f02374b021a6e7bf4d7ea0e",
            "imageKey": "script/storyboard_sheet_frames/FC3F9B5745616522E111C831FBB6F4A8.webp",
            "video": {
              "styleId": 10,
              "videoId": 2023962,
              "videoUrl": "https://video.timelywise.cn/visual_project/5/composed/5431EB0CC089FC01844001874C1FF28C.mp4?auth_key=1778776225-2hd3rbepwfrp-0-572cfdb9f1b3492c5434fbf93c7bfac8",
              "videoKey": "visual_project/5/composed/5431EB0CC089FC01844001874C1FF28C.mp4",
              "duration": 35.37,
              "md5": "5431EB0CC089FC01844001874C1FF28C",
              "isMute": false,
              "ass": "Dialogue: 0,0:00:00.52,0:00:01.23,Default,,0,0,0,,{\\k71}Look!\nDialogue: 0,0:00:01.39,0:00:02.42,Default,,0,0,0,,{\\k103}Hanfu!\nDialogue: 0,0:00:02.82,0:00:05.46,Default,,0,0,0,,{\\k82}Yes,{\\k40}this{\\k16}is{\\k98}Hanfu.\nDialogue: 0,0:00:06.54,0:00:07.51,Default,,0,0,0,,{\\k17}Oh{\\k80}no!\nDialogue: 0,0:00:07.61,0:00:09.11,Default,,0,0,0,,{\\k21}A{\\k129}tear.\nDialogue: 0,0:00:09.21,0:00:10.28,Default,,0,0,0,,{\\k15}Can{\\k14}we{\\k35}fix{\\k43}it?\nDialogue: 0,0:00:13.93,0:00:14.61,Default,,0,0,0,,{\\k68}Here!\nDialogue: 0,0:00:15.06,0:00:15.98,Default,,0,0,0,,{\\k28}Pink{\\k63}thread.\nDialogue: 0,0:00:16.69,0:00:17.63,Default,,0,0,0,,{\\k94}Good.\nDialogue: 0,0:00:17.83,0:00:19.42,Default,,0,0,0,,{\\k55}Pink{\\k25}and{\\k76}white.\nDialogue: 0,0:00:19.67,0:00:21.13,Default,,0,0,0,,{\\k49}Slow{\\k21}and{\\k76}careful.\nDialogue: 0,0:00:21.23,0:00:23.67,Default,,0,0,0,,{\\k5}Yes,{\\k106}slow{\\k48}and{\\k78}careful.\nDialogue: 0,0:00:25.13,0:00:25.38,Default,,0,0,0,,{\\k25}Yay!\nDialogue: 0,0:00:25.48,0:00:27.03,Default,,0,0,0,,{\\k21}No{\\k122}tear!\nDialogue: 0,0:00:27.16,0:00:28.36,Default,,0,0,0,,{\\k38}Now,{\\k43}wear{\\k39}it.\nDialogue: 0,0:00:31.52,0:00:33.27,Default,,0,0,0,,{\\k23}My{\\k49}Hanfu{\\k20}is{\\k33}pink{\\k16}and{\\k34}white.\nDialogue: 0,0:00:33.59,0:00:35.16,Default,,0,0,0,,{\\k79}Beautiful{\\k78}Hanfu.",
              "translateAss": [
                {
                  "lang": "zh",
                  "text": "Dialogue: 0,0:00:00.52,0:00:01.23,Default,,0,0,0,,看！\nDialogue: 0,0:00:01.39,0:00:02.42,Default,,0,0,0,,汉服！\nDialogue: 0,0:00:02.82,0:00:05.46,Default,,0,0,0,,没错，这就是汉服。\nDialogue: 0,0:00:06.54,0:00:07.51,Default,,0,0,0,,哦不好！\nDialogue: 0,0:00:07.61,0:00:09.11,Default,,0,0,0,,破了个口子。\nDialogue: 0,0:00:09.21,0:00:10.28,Default,,0,0,0,,我们还能修好吗？\nDialogue: 0,0:00:13.93,0:00:14.61,Default,,0,0,0,,这里！\nDialogue: 0,0:00:15.06,0:00:15.98,Default,,0,0,0,,粉色的线。\nDialogue: 0,0:00:16.69,0:00:17.63,Default,,0,0,0,,很好。\nDialogue: 0,0:00:17.83,0:00:19.42,Default,,0,0,0,,粉白相间。\nDialogue: 0,0:00:19.67,0:00:21.13,Default,,0,0,0,,慢慢来，仔细点。\nDialogue: 0,0:00:21.23,0:00:23.67,Default,,0,0,0,,对，慢慢来，仔细点。\nDialogue: 0,0:00:25.13,0:00:25.38,Default,,0,0,0,,耶！\nDialogue: 0,0:00:25.48,0:00:27.03,Default,,0,0,0,,没破洞了！\nDialogue: 0,0:00:27.16,0:00:28.36,Default,,0,0,0,,现在穿上它吧。\nDialogue: 0,0:00:31.52,0:00:33.27,Default,,0,0,0,,我的汉服是粉白相间的。\nDialogue: 0,0:00:33.59,0:00:35.16,Default,,0,0,0,,好美的汉服啊。"
                }
              ]
            }
          }
        ],
        "questions": [
          {
            "question": "What is the main idea of this story?",
            "options": [
              {
                "text": "Lily and Grandma fix a tear in the Hanfu and Lily wears it to the festival.",
                "isAnswer": true
              },
              {
                "text": "Lily finds a pink thread in the study.",
                "isAnswer": false
              },
              {
                "text": "Grandma shows Lily how to sew.",
                "isAnswer": false
              },
              {
                "text": "The festival is sunny and beautiful.",
                "isAnswer": false
              }
            ],
            "explanation": [
              {
                "text": "The story focuses on the Hanfu tear, the fixing process, and Lily wearing it happily at the festival. The option 'Lily and Grandma fix a tear in the Hanfu and Lily wears it to the festival.' captures this main sequence.",
                "lang": "en"
              },
              {
                "text": "故事主要围绕汉服上的破洞、缝补过程以及Lily开心地穿着它参加节日。选项'Lily and Grandma fix a tear in the Hanfu and Lily wears it to the festival.'概括了这一主要情节。",
                "lang": "zh"
              }
            ]
          },
          {
            "question": "Where did Lily and Grandma go to find thread?",
            "options": [
              {
                "text": "To the garden",
                "isAnswer": false
              },
              {
                "text": "To the kitchen",
                "isAnswer": false
              },
              {
                "text": "To the study",
                "isAnswer": true
              },
              {
                "text": "To the festival",
                "isAnswer": false
              }
            ],
            "explanation": [
              {
                "text": "The text says 'They went to the study to find thread.' This clearly indicates the location.",
                "lang": "en"
              },
              {
                "text": "文中提到'They went to the study to find thread.'这明确指出了地点。",
                "lang": "zh"
              }
            ]
          },
          {
            "question": "How does Lily feel when she wears the Hanfu at the festival?",
            "options": [
              {
                "text": "She feels happy.",
                "isAnswer": true
              },
              {
                "text": "She feels scared.",
                "isAnswer": false
              },
              {
                "text": "She feels sad.",
                "isAnswer": false
              },
              {
                "text": "She feels angry.",
                "isAnswer": false
              }
            ],
            "explanation": [
              {
                "text": "The text says 'Lily wore her Hanfu happily.' This shows she feels happy.",
                "lang": "en"
              },
              {
                "text": "文中说'Lily wore her Hanfu happily.'这表明她感到开心。",
                "lang": "zh"
              }
            ]
          }
        ],
        "config": {
          "uid": 1492,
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
            "text": "Read the passage carefully, then answer the questions that follow. You can tap to listen to the passage."
          },
          {
            "lang": "zh",
            "text": "仔细阅读文章，然后回答相关问题。可点击听文章朗读。"
          }
        ],
        "inLessonCount": 0,
        "editable": true,
        "access": "INTERNAL",
        "difficulty": {
          "max": 0,
          "min": 0
        },
        "created": "2026-05-14T09:17:00.922+00:00",
        "updated": "2026-05-14T09:17:00.922+00:00"
      };

class ContextChoiceB extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 情景选择B
  const ContextChoiceB({super.key, this.data, this.listener});

  @override
  State<ContextChoiceB> createState() => _ContextChoiceBState();
}

class _ContextChoiceBState extends State<ContextChoiceB> {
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

  /// 段落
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

  /// 是否显示答案分析
  bool isShowAnswerAnalysis = false;
  
  /// 最近一次滚动的段落/句子下标（节流）
  int? _lastScrollParIndex;
  int? _lastScrollSenIndex;

  /// 是否有ass
  bool isHasAss = true;

  /// 是否允许播放题干音频 完成题目后必须为true
  bool stemAudioAllow = true;
  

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
        } catch (_) {
          
        }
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
    stemAudioAllow = quizModelConfig.isStemAudioPermitted && !quizModelConfig.stemIsVideo;
    // quizModelConfig.stemDisplay = "AUDIO";
    List<QuizModelStems?> stems = widget.data?.stems ?? [];
    if(stems.isEmpty) return;
    quizModelStems = stems.first??QuizModelStems();
    stemVideoController = quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null;
    String? assText = quizModelStems.textAss;
    isHasAss = assText?.isNotEmpty??false;

    List<SubtitlesParagraphModel> parseAssParagraph = KaraokeSubtitlesUtils.parseAssParagraph(
      quizModelStems.text, 
      assText,
      splitSymbol: false,
    );


    for(int i = 0; i < parseAssParagraph.length; i++){
      List<SubtitlesSentenceModel> sentences = parseAssParagraph[i].sentences;

      List<_SentenceModel> dataSentences = [];
      for(int j = 0; j < sentences.length; j++){
        List<AssSubtitle> words = sentences[j].words;
        dataSentences.add(_SentenceModel(
          words: words,
          startTime: sentences[j].sentenceStartTime,
          endTime: sentences[j].sentenceEndTime,
        ));
      }

      paragraphList.add(_ParagraphModel(sentences: dataSentences));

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
          image: quizModelStems.imageUrl,
          videoController: quizModelConfig.optionIsVideo ? TipsVideoWidgetController() : null,
          isAnswer: optionItem.isAnswer??false,
        ));
      }

      allOptions.add(ContextChoiceOptionGroupModel(
        index: a,
        question: item.question,
        options: optionList,
        correctAnswer: optionList.firstWhere((element) => element.isAnswer == true).text??"",
        answerAnalysis: item.explanation,
      ));
    }
    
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

  Future<void> _prepareStemVideoPlay() async{
    await audioPlayerEx.pause();
    clearRead();
    await _stopAllOptionVideos();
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
      if(position.inMilliseconds == 0) return;
      if(audioPlayerEx.state != PlayerState.playing) return;
      int mill = position.inMilliseconds;

      for(int i = 0; i < paragraphList.length; i++){
        List<_SentenceModel> sentenceList = paragraphList[i].sentences;

        for(int j = 0; j < sentenceList.length; j++){
          List<AssSubtitle> words = sentenceList[j].words;

          for (int t = 0; t < words.length; t++) {
            if (mill > words[t].startTime && mill <= words[t].endTime) {
              words[t].isRead = true;
            } else {
              words[t].isRead = false;
            }
          }
          
          if(mill >= (sentenceList[j].startTime??0) && mill <= (sentenceList[j].endTime??0)){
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
      
      if(mounted) setState(() {});
      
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
      if(stemAudioAllow){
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
      break;
    }
    if(mounted) setState(() {});

    logStep.startTime = DateTime.now();
    logStep.mode = QuizLogMode.match;
    logStep.trigger = QuizLogTrigger.click;
    logStep.details = QuizLogStepDetails(
      target: currentShowOptionGroup?.correctAnswer,
    );

    if(isAllComplete){
      // 所有选项组都完成了
    }
  }

  /// 清空着色
  void clearRead(){
    for(int i = 0; i < paragraphList.length; i++){
      List<_SentenceModel> sentenceList = paragraphList[i].sentences;

      for(int j = 0; j < sentenceList.length; j++){
        sentenceList[j].isReadSelect = false;
        List<AssSubtitle> words = sentenceList[j].words;
        for (int t = 0; t < words.length; t++) {
          words[t].isRead = false;
        }
      }
    }
    if(mounted) setState(() {});
  }


  /// 验证答案
  Future<void> verifyAnswer() async{
    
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
     
      await AssetAudioUtils.playBingo();
    }else{
      // 答案错误
      
      currentShowOptionGroup?.optionSelect?.isShake = true;
      currentShowOptionGroup?.optionErrorCount++;
      if(mounted) setState(() {});

      await AssetAudioUtils.playErr();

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
        ///正确答案显示绿色
        correctOption?.isShowGreen = true;
      }
      if(mounted) setState(() {});
    }

    if(!stemAudioAllow){
      // 判断是否完成所有题目
      bool isAllComplete = true;
      for(int i = 0; i < allOptions.length; i++){
        if(!allOptions[i].isComplete){
          isAllComplete = false;
          break;
        }
      }
      if(isAllComplete){

        stemAudioAllow = quizModelConfig.isStemAudioPermitted && !quizModelConfig.stemIsVideo;
        if(mounted) setState(() {});
        if(stemAudioAllow){
          audioPlayerEx.resume();
        }
      }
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

  /// 下一题
  Future<void> nextOptionGroup() async{
    await stemVideoController?.stopAndReset();
    await _stopAllOptionVideos();
    getNextOptionGroup();
  }

  /// 下一个练习
  Future<void> nextExercise() async{
    await stemVideoController?.stopAndReset();
    await _stopAllOptionVideos();
    logModel.endTime = DateTime.now();
    if(mounted) widget.listener?.onFinish?.call(logModel);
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
              Visibility(
                visible: quizModelConfig.stemIsVideo,
                child: Center(
                  child: Container(
                    margin: EdgeInsets.only(bottom: 24.wMin),
                    child: TipsVideoWidget(
                      posterPath: (quizModelStems.imageUrl?.trim().isNotEmpty ?? false)
                          ? quizModelStems.imageUrl!.trim()
                          : "",
                      videoPath: quizModelStems.video?.videoFileUrl ?? quizModelStems.video?.videoUrl ?? "",
                      autoPlayMuted: quizModelStems.video?.isMute ?? false,
                      width: 280.wMin,
                      height: 280.wMin,
                      glossList: quizModelStems.gloss,
                      startSeconds: quizModelStems.video?.startSeconds,
                      endSeconds: quizModelStems.video?.endSeconds,
                      lines: quizModelStems.video?.lines,
                      ass: quizModelStems.video?.ass,
                      translateAss: quizModelStems.video?.chineseTranslateAss,
                      controller: stemVideoController,
                      onWillPlay: _prepareStemVideoPlay,
                    ),
                  ),
                ),
              ),
              ...List.generate(paragraphList.length, (index){
                return _buildStemSentenceWidget(paragraphList[index]);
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
            onPlayPause: (playing) async {
              if (playing) {
                if (_shouldReplayStemFromStart()) {
                  await audioPlayerEx.seek(Duration.zero);
                }
                await audioPlayerEx.resume();
              } else {
                await audioPlayerEx.pause();
              }
              if (mounted) setState(() {});
            },
            onSeek: (position) async {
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

  Widget _buildStemSentenceWidget(_ParagraphModel paragrap){
    return Wrap(
      runSpacing: 10.wMin,
      children: _buildGetStemSentenceWidgets(paragrap),
    );
  }

  bool _shouldReplayStemFromStart() {
    if (_stemAudioIsPlaying) return false;
    if (_stemAudioDuration == Duration.zero) return false;
    return _stemAudioPosition >= _stemAudioDuration;
  }

  List<Widget> _buildGetStemSentenceWidgets(_ParagraphModel paragrap){
    List<_SentenceModel> sentences = paragrap.sentences;
    List<Widget> widgets = [];
    for(int i = 0; i < sentences.length; i++){
      List<AssSubtitle> words = sentences[i].words;

      for(int j = 0; j < words.length; j++){
        if(j == 0) {
          // 句子锚点 + 间距
          widgets.add(Container(width: 10.wMin, key: sentences[i].key));
        }
        widgets.add(_buildStemTextItemWidget(sentences[i], words[j]));
      }
    }

    return widgets;
  }

  Widget _buildStemTextItemWidget(_SentenceModel data, AssSubtitle word){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    TextStyle textStyle = TextStyle(
      fontSize: 48.wMin * quizPlayStyle.fontSizeMultiple,
      color: quizPlayStyle.cTextPrimary,
      fontWeight: FontWeight.w500,
    );

    return TapScaleWidget(
      scale: 1,
      testId: '${widget.data?.type ?? 'unknown'}_option',
      testLabel: word.text,
      onTap: () async{
        clearRead();
        if(!stemAudioAllow) return;
        data.isReadSelect = true;
        if(mounted) setState(() {});
        await audioPlayerEx.seek(Duration(milliseconds: data.startTime??0));
        audioPlayerEx.resume();
      },
      child: Container(
        decoration: BoxDecoration(
          color: data.isReadSelect ? quizPlayStyle.cFeedbackInfoBackground : (quizModelConfig.stemIsAudio ? quizPlayStyle.cSurfaceTertiary : null),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              word.leftSpace,
              style: textStyle,
            ),
            Container(
              decoration: BoxDecoration(
                color: word.isRead && !quizModelConfig.stemIsAudio ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : null,
              ),
              child: Opacity(
                opacity: !quizModelConfig.stemIsAudio ? 1 : 0,
                child: Text(
                  word.text,
                  style: textStyle,
                ),
              ),
            ),
            Text(
              word.rightSpace,
              style: textStyle,
            ),
          ],
        ),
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
        buttonText = "完成练习";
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
        buttonText = "完成练习";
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
                
                        if(buttonType == 0){
                          verifyAnswer();
                        }else if(buttonType == 1){
                          nextOptionGroup();
                        }else if(buttonType == 2){
                          nextExercise();
                        }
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
  List<AssSubtitle> words;
  /// 阅读是否选中
  bool isReadSelect = false;
  /// 键用于滚动定位
  final GlobalKey key = GlobalKey();

    /// 句子开始时间
  int? startTime;

  /// 句子结束时间
  int? endTime;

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
    this.question,
    this.isComplete = false,
  });
}

class ContextChoiceOptionModel{
  String? text;
  String? audio;
  String? audioFile;
  String? image;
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
    this.image,
    this.video,
    this.videoController,
    this.isAnswer = false,
    this.audioDuration,
  });
}
