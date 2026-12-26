import 'dart:async';
import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';
import '../component/custom_painter/custom_image_painter.dart';
import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/input_filter_utils.dart';
import '../utils/keyboard_utils.dart';
import 'vt_spell_random_words_data.dart';
import 'vt_spell_random_words_widget.dart';

Map<String, dynamic> test = {
  "uid": 1091766,
  "type": "WORD_SPELLING",
  "purpose": "LEARN",
  "contentList": [
    {
      "uid": 133575,
      "type": "EN_PHRASE",
      "semanticId": 1117245
    }
  ],
  "stems": [
    {
      "text": "water the flowers sdasdad sdas",
      "gloss": [
        {
          "lang": "en",
          "text": "to pour liquid onto plants for growth"
        },
        {
          "lang": "zh",
          "text": "为植物提供水分以助生长"
        }
      ],
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/276EB9A9AE107508056958718CDF1923.mp3?auth_key=1793350040-jq4a76atmkq0-0-2b27a3db40b8e660690964f46f70d529",
      "styleId": 9,
      "imageUrl": "https://img.timelywise.cn/knowledge/semantic/C20D24EB065CA1925CB3EF7F3B145CD7.webp?auth_key=1793350040-pn4wc20chgcm-0-298b2f652c7802f4cf315640d3ea9cfa",
      "imageKey": "knowledge/semantic/C20D24EB065CA1925CB3EF7F3B145CD7.webp",
      "imageMd5": "C20D24EB065CA1925CB3EF7F3B145CD7",
      "video": {
        "styleId": 9,
        "videoId": 2305714,
        "videoUrl": "https://video.timelywise.cn/video/generated/D8389B3ED971F1DA8F6810BAACEB8BA3.mp4?auth_key=1793350040-766kj2vlgmb5-0-5c65274e0ddc64fd66910ea400580e63",
        "videoKey": "video/generated/D8389B3ED971F1DA8F6810BAACEB8BA3.mp4",
        "duration": 4.8,
        "startSeconds": 0.91,
        "endSeconds": 3.33,
        "md5": "D8389B3ED971F1DA8F6810BAACEB8BA3",
        "isMute": false,
        "firstFrameUrl": "https://img.timelywise.cn/knowledge/semantic/C20D24EB065CA1925CB3EF7F3B145CD7.webp?auth_key=1793350040-pn4wc20chgcm-0-298b2f652c7802f4cf315640d3ea9cfa",
        "firstFrameKey": "knowledge/semantic/C20D24EB065CA1925CB3EF7F3B145CD7.webp",
        "firstFrameMd5": "C20D24EB065CA1925CB3EF7F3B145CD7",
        "ass": "Dialogue: 0,0:00:01.39,0:00:03.27,Default,,0,0,0,,{\\k55}Ah, {\\k39}nice {\\k12}and {\\k31}dewy {\\k45}now.",
        "translateAss": [
          {
            "lang": "zh",
            "text": "Dialogue: 0,0:00:01.39,0:00:03.27,Default,,0,0,0,,啊，水灵灵的，真漂亮。"
          }
        ]
      }
    }
  ],
  "options": [],
  "config": {
    "uid": 1665,
    "stemDisplay": "TEXT",
    "optionDisplay": "TEXT",
    "preTeaching": null,
    "stemAudio": true,
    "optionAudio": false,
    "questionAudio": null,
    "inputMode": "TYPING",
    "autoAlign": null,
    "highlight": null,
    "followSentence": null,
    "breakdownLevel": null,
    "optionCount": null,
    "errorCount": null
  },
  "guide": [
    {
      "lang": "en",
      "text": "Listen to the word, look at the picture, then choose the correct letters to spell the word."
    },
    {
      "lang": "zh",
      "text": "听单词发音，观察图片，然后选择正确的字母拼出单词。"
    }
  ],
  "estimatedTime": 29.812,
  "access": "NORMAL"
};


class VtSpellRandomWords extends StatefulWidget {
  /*
  拼写单词,随机值组件

  功能特点：
  1. 支持两种模式：输入模式和展示模式
  2. 输入模式使用Pinput实现，提供清晰的输入体验
  3. 自定义光标，解决了高度跟随文本的问题
  4. 提交后的输入字符支持自定义样式
  5. 输入错误时有清晰的视觉和音频反馈
  6. 使用模块化和职责单一的代码结构，易于维护
  7. 支持音频播放，增强交互体验
  8. 针对焦点问题进行了优化，确保良好的用户体验
  9. 完善的错误处理和日志记录
  10. 优化的内存管理，确保资源及时释放
   */
  final QuizModel? data;
  final QuizPlayListener? listener;

  const VtSpellRandomWords({super.key, this.listener, this.data});

  @override
  State<VtSpellRandomWords> createState() => _VtSpellRandomWordsState();
}

class _VtSpellRandomWordsState extends State<VtSpellRandomWords> with TickerProviderStateMixin {
  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();

  /// 错误次数
  int errorCount = 0;

  String _resultWord = '';
  final List<VtSpellRandomWordsData> _resultWordList = [];

  List<VtSpellRandomWordsData> _targetOptions = [];

  final Map<int, List<VtSpellRandomWordsData>> _newGroupOptionMap = <int, List<VtSpellRandomWordsData>>{};

  bool _allFinished = false;

  int _steamIndex = 0;

  QuizModel? _quizPlayModel;

  QuizModelStems? _stems;

  QuizModelConfig? _config;

  bool showSuccessAnimation = false;

  bool inputError = false;

  final TextEditingController inputController = TextEditingController();

  final FocusNode focusNode = FocusNode();
  Future<DecorationImage>? _typingLineDecorationFuture;
  Color? _typingLineColor;
  late final AnimationController _typingCursorBlinkController;

  bool stemIsPlaying = false;
  bool _videoLocked = false;

  bool backFlag = false;
  QuizModelVideo? stemVideo;
  TipsVideoWidgetController? stemVideoController;

  StreamSubscription<QuizStateType>? stateController;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    _typingCursorBlinkController = AnimationController(vsync: this, duration: const Duration(milliseconds: 450))..repeat(reverse: true);
    focusNode.addListener(() {
      if (mounted) setState(() {});
    });

    logModel.exerciseId = widget.data?.uid;
    _handleInitialData();
    _generateRandomPositions();
    _randomOption();
    WidgetsBinding.instance.addPostFrameCallback((t) {
      KeyboardUtils.showKeyboard();
      stateListener();
      logModel.startTime = DateTime.now();
      if (mounted) widget.listener?.onStep?.call(logModel);
      logStep.startTime = DateTime.now();
      // 最后一帧渲染完成后播放音频
      () async {
        
        if (_config?.stemIsVideo ?? false) {
          // 先 preload 视频，确保 controller 目标 widget 已经绑定
          await _preloadStemVideo();
        }
        await Future.delayed(const Duration(milliseconds: 200));
        await _handlePlayAudio(
            isPlayable: (_config?.isStemAudioPermitted ?? false),
            playStateListener: () {
              if (_config?.isTyping ?? false) {
                _resetFocus();
              }
            });
      }();
    });
  }

  void stateListener() {
    stateController?.cancel();
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        await _stopStemMedia();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool showStemTextArea = (_stems?.text?.trim().isNotEmpty ?? false) &&
        ((_config?.isImageText ?? false) || (_config?.stemIsText ?? false) || (_config?.stemIsVideoText ?? false) || (_config?.stemIsVideoText ?? false));
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: EdgeInsets.only(
        left: MediaQuery.of(context).padding.left + 16.wMin,
        right: MediaQuery.of(context).padding.right + 16.wMin,
      ),
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 100),
            opacity: showSuccessAnimation ? 0 : 1,
            child: Container(
              alignment: Alignment.center,
              color: Colors.transparent,
              child: SingleChildScrollView(
                clipBehavior: Clip.none,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Visibility(
                            visible: (_config?.isImageText ?? true) || (_config?.stemIsImage ?? true) || (_config?.stemIsVideo ?? false) || (_config?.stemIsVideoText ?? false),
                            child: Column(
                              children: [
                                (_config?.stemIsVideo ?? false) || (_config?.stemIsVideoText ?? false)
                                    ? SizedBox(
                                        width: 600.wMin,
                                        height: 600.wMin,
                                        child: TipsVideoWidget(
                                          posterPath: (_stems?.imageUrl?.trim().isNotEmpty ?? false) ? _stems!.imageUrl!.trim() : '',
                                          videoPath: _stems?.video?.videoFileUrl ?? _stems?.video?.videoUrl ?? '',
                                          autoPlayMuted: _stems?.video?.isMute ?? false,
                                          glossList: _stems?.gloss,
                                          width: 600.wMin,
                                          height: 600.wMin,
                                          controller: stemVideoController,
                                          // 文本考核题型中视频改为纯手动播放，保留中间播放按钮。
                                          hideCenterPlayButtonUntilFirstPlay: false,
                                          enableInternalTapToPlay: !_videoLocked,
                                          showCenterPlayButton: !_videoLocked,
                                          showExpandButton: !_videoLocked,
                                          startSeconds: _stems?.video?.startSeconds,
                                          endSeconds: _stems?.video?.endSeconds,
                                          lines: _stems?.video?.lines,
                                          ass: _stems?.video?.ass,
                                          translateAss: _stems?.video?.chineseTranslateAss,
                                          onWillPlay: () async {
                                            await audioPlayerEx.stop();
                                          },
                                          onPlayingChanged: (playing) {
                                            stemIsPlaying = playing;
                                            if (mounted) setState(() {});
                                          },
                                        ),
                                      )
                                    : TipsImageWidget(
                                        path: _stems?.imageUrl ?? '',
                                        filePath: _stems?.imageFileUrl ?? '',
                                        glossList: _stems?.gloss,
                                        width: 600.wMin,
                                        height: 600.wMin,
                                        showTrumpet: _config?.isStemAudioPermitted ?? false,
                                        playing: stemIsPlaying,
                                        testId: '${widget.data?.type ?? 'unknown'}_option_${_steamIndex}',
                                        testLabel: _stems?.text ?? '',
                                        playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${_steamIndex}',
                                        playTestLabel: _stems?.text ?? '',
                                        onTap: (_config?.isStemAudioPermitted ?? false)
                                            ? () {
                                                _handlePlayAudio(
                                                    isPlayable: (_config?.isStemAudioPermitted ?? false),
                                                    playStateListener: () {
                                                      if (_config?.isTyping ?? false) {
                                                        _resetFocus();
                                                      }
                                                    });
                                              }
                                            : null,
                                        onPlay: () {
                                          _handlePlayAudio(
                                              isPlayable: (_config?.isStemAudioPermitted ?? false),
                                              playStateListener: () {
                                                if (_config?.isTyping ?? false) {
                                                  _resetFocus();
                                                }
                                              });
                                        },
                                      ),
                                if ((_config?.stemIsVideo ?? false) && (_config?.isStemAudioPermitted ?? false))
                                  SizedBox(
                                    height: 32.wMin,
                                  ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if(showStemTextArea)
                                    Container(
                                      constraints: BoxConstraints(maxWidth: 650.wMin),
                                      alignment: Alignment.center,
                                      child: AutoSizeText(
                                        _stems?.text ?? "",
                                        textAlign: TextAlign.center,
                                        minFontSize: 6,
                                        maxLines: 3,
                                        style: TextStyle(
                                          fontSize: 74.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                                          color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 32.wMin,
                                    ),
                                    Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Visibility(
                                            visible: (_config?.stemIsVideo ?? false) && (_config?.isStemAudioPermitted ?? false),
                                            child: PlayIconButton(
                                              playing: stemIsPlaying,
                                              testId: '${widget.data?.type ?? 'unknown'}_option_${_steamIndex}',
                                              testLabel: _stems?.text ?? '',
                                              onTap: () {
                                                _handlePlayAudio(
                                                    isPlayable: (_config?.isStemAudioPermitted ?? false),
                                                    playStateListener: () {
                                                      if (_config?.isTyping ?? false) {
                                                        _resetFocus();
                                                      }
                                                    });
                                              },
                                            )),
                                        SizedBox(
                                          height: 16.wMin,
                                        ),
                                      ],
                                    )
                                  ],
                                ),
                          
                              ],
                            ),
                          ),
                          Visibility(
                            visible: _config?.stemIsText ?? false,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Visibility(
                                  visible: (_config?.isStemAudioPermitted ?? false),
                                  child: PlayIconButton(
                                    playing: stemIsPlaying,
                                    testId: '${widget.data?.type ?? 'unknown'}_option_${_steamIndex}',
                                    testLabel: _stems?.text ?? '',
                                    onTap: () {
                                      _handlePlayAudio(
                                          isPlayable: (_config?.isStemAudioPermitted ?? false),
                                          playStateListener: () {
                                            if (_config?.isTyping ?? false) {
                                              _resetFocus();
                                            }
                                          });
                                    },
                                  ),
                                ),
                                AutoSizeText(
                                  _stems?.text ?? "",
                                  minFontSize: 6,
                                  maxLines: 3,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 100.wMin,
                                    color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Visibility(
                            visible: _config?.stemIsAudio ?? false,
                            child: TestBoxWidget(
                              id: '${widget.data?.type ?? 'unknown'}_option_${_steamIndex}',
                              label: _stems?.text ?? '',
                              child: TrumpetWidget(
                                width: 600.wMin,
                                height: 600.wMin,
                                onTap: () {
                                  _handlePlayAudio(
                                      isPlayable: (_config?.isStemAudioPermitted ?? false),
                                      playStateListener: () {
                                        if (_config?.isTyping ?? false) {
                                          _resetFocus();
                                        }
                                      });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildWordWidget(),
                          if (_config?.isChoice ?? true) Gaps.getHeight(141.wh),
                          if (_config?.isChoice ?? true) _buildOptionWidget(),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
          SuccessfulPairingWidget(
            width: 400.wMin,
            height: 400.wMin,
            scale: showSuccessAnimation,
          ),
        ],
      ),
    );
  }

  /// 构建单词拼写界面，根据配置决定显示输入模式或展示模式
  Widget _buildWordWidget() {
    // 使用输入模式
    if (_config?.isTyping ?? false) {
      return _buildPinputWidget();
    }
    // 使用展示模式
    return _buildWordDisplayWidget();
  }

  /// 构建Pinput输入小部件
  Widget _buildPinputWidget() {
    final Color currentTextColor = QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary;
    if (_typingLineDecorationFuture == null || _typingLineColor != currentTextColor) {
      _typingLineColor = currentTextColor;
      _typingLineDecorationFuture = CustomImagePainter.getRoundedLineDecorationImage(currentTextColor, 70.wMin, 8.wMin, 8.wMin);
    }
    return TextScaleWidget(
      isScale: _allFinished,
      child: ErrShakeWidget(
        shakeOffset: 5,
        scaleOneTime: false,
        shakeCount: 2,
        showAnimation: inputError,
        shakeDuration: const Duration(milliseconds: 300),
        shake: inputError,
        scale: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 1000),
          child: inputController.text == _stems?.text
                ? Center(
                  key: ValueKey(inputController.text == _stems?.text),
                  child: Text(
                    inputController.text,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: TextStyle(
                      fontSize: 86.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                      color: inputError ? Colors.red : QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                )
              : FutureBuilder<DecorationImage>(
                  key: ValueKey(inputController.text != _stems?.text),
                  future: _typingLineDecorationFuture,
                  builder: (context, snapshot) {
                    return TestBoxWidget(
                      id: '${widget.data?.type ?? 'unknown'}_answer_pinput',
                      label: _resultWord,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          if (QuizPlayConfig.of(context).isDemo) return;
                          focusNode.requestFocus();
                        },
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            _buildHiddenTypingInput(),
                            _buildTypingAnswerWidget(snapshot.data),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  /// 构建隐藏的真实输入框，仅负责承接系统键盘输入。
  Widget _buildHiddenTypingInput() {
    return IgnorePointer(
      child: Opacity(
        opacity: 0,
        child: SizedBox(
          width: 1,
          height: 1,
          child: TextField(
            controller: inputController,
            focusNode: focusNode,
            enabled: !QuizPlayConfig.of(context).isDemo,
            textInputAction: TextInputAction.done,
            keyboardAppearance: Brightness.dark,
            keyboardType: TextInputType.text,
            enableIMEPersonalizedLearning: false,
            textCapitalization: TextCapitalization.none,
            inputFormatters: [
              InputFilterUtils.getEnglishNumberAndSymbol(),
              LengthLimitingTextInputFormatter(_resultWord.length),
            ],
            style: const TextStyle(color: Colors.transparent, fontSize: 1),
            cursorColor: Colors.transparent,
            decoration: const InputDecoration(
              isCollapsed: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              counterText: '',
            ),
            onChanged: _handleTypingInputChange,
            onTapOutside: (event) {
              if (QuizPlayConfig.of(context).isDemo) return;
              focusNode.unfocus();
            },
          ),
        ),
      ),
    );
  }

  /// 构建可换行的输入格子视图。
  Widget _buildTypingAnswerWidget(DecorationImage? decorationImage) {
    return Wrap(
      spacing: 8.wMin,
      runSpacing: 16.wMin,
      alignment: WrapAlignment.center,
      children: _resultWord.split('').mapIndexed((int index, String targetChar) {
        return _buildTypingAnswerItem(index, targetChar, decorationImage);
      }).toList(),
    );
  }

  /// 构建单个输入格子。
  Widget _buildTypingAnswerItem(int index, String targetChar, DecorationImage? decorationImage) {
    final bool isFilled = index < inputController.text.length;
    final bool isCurrent = index == inputController.text.length;
    final bool showCursor = isCurrent && focusNode.hasFocus && !inputError;
    final String currentChar = isFilled ? inputController.text[index] : '';
    final double itemWidth = 80.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple;
    final double lineWidth = 70.wMin;

    return SizedBox(
      width: itemWidth,
      height: 140.wMin,
      child: isFilled
          ? Center(
              child: currentChar == ' '
                  ? const SizedBox()
                  : Text(
                      currentChar,
                      style: TextStyle(
                        fontSize: 80.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                        color: inputError ? Colors.red : QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                      ),
                    ),
            )
          : Align(
              alignment: Alignment.bottomCenter,
              child: Stack(
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: lineWidth,
                    height: 8.wMin,
                    decoration: isCurrent
                        ? BoxDecoration(
                            color: const Color(0xff2FB2FF),
                            borderRadius: BorderRadius.circular(8.wMin),
                          )
                        : BoxDecoration(image: decorationImage),
                  ),
                  if (showCursor)
                    Positioned(
                      bottom: 18.wMin,
                      child: FadeTransition(
                        opacity: _typingCursorBlinkController,
                        child: Container(
                          width: 8.wMin,
                          height: 70.wh,
                          decoration: BoxDecoration(
                            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                            borderRadius: BorderRadius.circular(8.wMin),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            )
    );
  }

  /// 处理隐藏输入框变化，并在达到目标长度时触发完成校验。
  void _handleTypingInputChange(String value) {
    _handlePinputChange(value);
    if (value.length != _resultWord.length) {
      return;
    }
    _handlePinputCompleted(value);
  }

  /// 处理Pinput输入变化
  void _handlePinputChange(String value) {
    // 仅刷新当前输入格子，避免整组下划线资源重复创建造成闪烁。
    if (mounted) setState(() {});
  }

  /// 处理Pinput输入完成
  Future<void> _handlePinputCompleted(String value) async {
    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.keyboard;
    logStep.details = QuizLogStepDetails(
      target: _resultWord,
      match: value,
    );
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    if (value == _resultWord) {
      _handleCorrectInput();
    } else {
      errorCount++;
      if (mounted) {
        bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
        if (isContinue == false) return;
      }

      _handleIncorrectInput();
    }
  }

  /// 处理正确输入
  void _handleCorrectInput() {
    Future.delayed(const Duration(milliseconds: 100), () {
      _handlePlayAudio(
          isPlayable: (_config?.isStemAudioPermitted ?? false),
          playStateListener: () async {
            _allFinished = true;
            _videoLocked = true;
            await stemVideoController?.stopAndReset();
            if (mounted) setState(() {});

            if (mounted) FocusScope.of(context).unfocus();
            await Future.delayed(const Duration(milliseconds: 500));

            showSuccessAnimation = true;
            if (mounted) setState(() {});
            await AssetAudioUtils.playBingo(
              isPlay: !QuizPlayConfig.of(context).isDemo,
            );

            await Future.delayed(const Duration(milliseconds: 1100));

            logModel.endTime = DateTime.now();
            widget.listener?.onFinish?.call(logModel);
          });
    });
  }

  /// 处理错误输入
  void _handleIncorrectInput() {
    inputError = true;
    if (mounted) setState(() {});

    AssetAudioUtils.playErr();

    Future.delayed(const Duration(seconds: 1), () {
      // 先清空输入控制器
      inputController.clear();
      // 确保清空输入后的状态更新
      inputError = false;
      if (mounted) setState(() {});

      _resetFocus();
    });
  }

  /// 构建单词展示小部件
  Widget _buildWordDisplayWidget() {
    final List<Widget> rows = _buildWordRows();

    return TextScaleWidget(
      isScale: _allFinished,
      child: Wrap(
        spacing: 20.wMin,
        runSpacing: 20.wMin,
        alignment: WrapAlignment.center,
        runAlignment: WrapAlignment.center,
        children: rows.toList(),
      ),
    );
  }

  /// 构建单词行
  List<Widget> _buildWordRows() {
    return _newGroupOptionMap.entries.mapIndexed((outsideIndex, entry) {
      return Container(
        margin: const EdgeInsets.only(right: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: entry.value.mapIndexed((insideIndex, item) {
            return _buildWordItem(item, entry.value, outsideIndex, insideIndex);
          }).toList(),
        ),
      );
    }).toList();
  }

  /// 构建单词项
  Widget _buildWordItem(VtSpellRandomWordsData item, List<VtSpellRandomWordsData> list, int outsideIndex, int index) {
    int currentIndex = -1;
    for (int i = 0; i < list.length; i++) {
      if (!list[i].isShow) {
        currentIndex = i;
        break;
      }
    }

    Widget targetChild = item.isShow
        ? Text(
            item.title ?? '',
            style: TextStyle(
              color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
              fontSize: 96.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          )
        : _buildEmptyWordItem(currentIndex == index && _steamIndex == outsideIndex);

    return Container(margin: const EdgeInsets.only(right: 5), color: Colors.transparent, child: targetChild);
  }

  /// 构建空白单词项（下划线）
  Widget _buildEmptyWordItem(bool isCurrent) {
    return Container(
      width: 80.wMin,
      height: 120.wMin,
      alignment: Alignment.bottomCenter,
      child: Container(
        decoration: BoxDecoration(
          color: isCurrent ? const Color(0xff2FB2FF) : QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
          borderRadius: BorderRadius.circular(5),
        ),
        height: 5.wMin,
      ),
    );
  }

  Widget _buildOptionWidget() {
    if (_targetOptions.isEmpty) {
      return const SizedBox();
    }
    List<Widget> items = _targetOptions.take(_targetOptions.length).toList().mapIndexed((int index, VtSpellRandomWordsData element) {
      return VtSpellRandomWordsWidget(
        index: index,
        spellRandomWordsData: element,
        testId: '${widget.data?.type ?? 'unknown'}_option_${element.index}',
        onTap: (int selectedIndex, VtSpellRandomWordsData option) {
          return _handleTapWidget(selectedIndex, option);
        },
      );
    }).toList();

    return AnimatedOpacity(
      opacity: _allFinished ? 0 : 1,
      duration: const Duration(milliseconds: 300),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: items,
      ),
    );
  }

  // 源数据处理
  void _handleInitialData({Function? fn}) {
    _quizPlayModel = widget.data;
    try {
      // 取出索引数据
      _stems = _quizPlayModel?.stems?[_steamIndex];
      _config = _quizPlayModel?.config;
      stemVideo = _stems?.video;
      unawaited(stemVideoController?.release());
      stemVideoController = _config?.stemIsVideo == true ? TipsVideoWidgetController() : null;

      debugPrint('目标单词:${_stems?.text ?? ''}');
      _resultWord = _stems?.text?.trim() ?? '';
      if (mounted) setState(() {});

      fn?.call();
    } on RangeError catch (_) {
      // _stems题全部答完,下一题
      logModel.endTime = DateTime.now();
      widget.listener?.onFinish?.call(logModel);
    }
  }

  void _generateRandomPositions() {
    // 单词拆分
    final List<String> resultStrings = _resultWord.split(' ');

    final List<VtSpellRandomWordsData> newOptions = [];

    final Map<int, List<VtSpellRandomWordsData>> newGroupOptionMap = <int, List<VtSpellRandomWordsData>>{};

    // 下标
    int currentIndex = 0;

    for (int i = 0; i < resultStrings.length; i++) {
      final String word = resultStrings[i];
      final List<String> tempWords = word.split('');
      final List<VtSpellRandomWordsData> tempOptions = <VtSpellRandomWordsData>[];
      for (int j = 0; j < tempWords.length; j++) {
        final VtSpellRandomWordsData currentItem =
            VtSpellRandomWordsData(id: currentIndex, index: currentIndex, title: tempWords[j], isShow: false, isTyping: _config?.isTyping ?? false);
        tempOptions.add(currentItem);
        newOptions.add(currentItem);
        currentIndex++;
      }
      newGroupOptionMap[i] = tempOptions;
    }

    _newGroupOptionMap.addAll(newGroupOptionMap);
    _resultWordList.addAll(newOptions);
    if (mounted) setState(() {});
  }

  // 随机默认值
  void _randomOption() {
    if (_resultWordList.isEmpty) {
      return;
    }
    final List<String> filteredList = CodeUnitUtil.lowercaseLetters().where((letter) => letter != (_resultWordList.first.title ?? '')).toList().getRandomElements(4);

    final List<VtSpellRandomWordsData> options = filteredList.mapIndexed((int index, String element) {
      return VtSpellRandomWordsData(id: index, index: index, title: element, isShow: false);
    }).toList();
    options.add(_resultWordList.first);
    options.shuffle();
    _targetOptions = options;
    if (mounted) setState(() {});
  }

  // 处理选项点击事件
  Future<bool> _handleTapWidget(int selectedIndex, VtSpellRandomWordsData option) async {
    if (backFlag) return true;
    await _stopStemMedia();
    // 始终只允许填写当前全局第一个未完成的字母，避免重复字母或多单词场景乱序。
    final VtSpellRandomWordsData? currentPendingItem = _resultWordList.firstWhereOrNull((element) => !element.isShow);
    if (currentPendingItem == null) {
      return true;
    }
    final int currentPendingIndex = _resultWordList.indexOf(currentPendingItem);
    if (currentPendingItem.title != option.title) {
      // todo 错误提示,答下一题
      /// 未找到匹配元素,继续答下一题

      AssetAudioUtils.playErr();

      // 📌为error
      option.isSucceed = false;
      if (mounted) setState(() {});
      logStep.endTime = DateTime.now();
      logStep.trigger = QuizLogTrigger.click;
      logStep.details = QuizLogStepDetails(
        target: currentPendingItem.title,
        match: option.title,
      );
      logModel.steps.add(logStep.copyWith());
      if (mounted) widget.listener?.onStep?.call(logModel);
      logStep.startTime = DateTime.now();

      errorCount++;
      if (mounted) widget.listener?.onErrorCount?.call(errorCount);

      return false;
    }

    currentPendingItem.isShow = true;
    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.click;
    logStep.details = QuizLogStepDetails(
      target: currentPendingItem.title,
      match: option.title,
    );
    logModel.steps.add(logStep.copyWith());
    if (mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();
    final int nextIndex = currentPendingIndex + 1;

    QuizLettersModel? audioData = QuizLettersUtils.getLetter(context, option.title);
    playNetAudio(
      audioData?.audioFileUrl,
      audioData?.audioUrl,
    );

    // 最后一个字母
    if (_resultWordList.length == nextIndex) {
      backFlag = true;
      /// 成功答对,继续答下一题
      if (mounted) setState(() {});
      await Future.delayed(const Duration(seconds: 1));
      // todo 成功答对, 播音频, 继续答下一题
      _allFinished = true;
      _videoLocked = true;
      if (mounted) setState(() {});
      _handlePlayAudio(
          isPlayable: true,
          playStateListener: () async {
            if (mounted) FocusScope.of(context).unfocus();
            await Future.delayed(const Duration(milliseconds: 500));

            showSuccessAnimation = true;
            if (mounted) setState(() {});
            await AssetAudioUtils.playBingo(
              isPlay: !QuizPlayConfig.of(context).isDemo,
            );
            await Future.delayed(const Duration(milliseconds: 1100));

            logModel.endTime = DateTime.now();
            widget.listener?.onFinish?.call(logModel);
          });

      return true;
    }

    // 随机取出
    final VtSpellRandomWordsData nextOption = _resultWordList[nextIndex];
    final List<String> filteredList =
        CodeUnitUtil.lowercaseLetters().where((letter) => letter != (option.title ?? '') && (letter != (nextOption.title ?? ''))).toList().getRandomElements(4);
    final List<VtSpellRandomWordsData> options = filteredList.mapIndexed((int index, String element) {
      return VtSpellRandomWordsData(id: index, title: element);
    }).toList();

    options.add(nextOption);
    options.shuffle();
    _targetOptions = options;

    if (mounted) setState(() {});

    return true;
  }

  void playNetAudio(String? fileAudio, String? audio, {void Function()? onRes}) async {
    if (QuizPlayConfig.of(context).isDemo) {
      onRes?.call();
      return;
    }
    await _stopStemMedia();
    audioPlayerEx.playFileOrNetSync(
      url: audio,
      filePath: fileAudio,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_) {
      onRes?.call();
    }).catchError((e){});
  }

  // 播放音频
  Future<void> _preloadStemVideo() async {
    if (QuizPlayConfig.of(context).isDemo) {
      return;
    }
    if (!(_config?.stemIsVideo ?? false)) return;
    await stemVideoController?.preload();
  }

  Future<void> _stopStemMedia() async {
    stemIsPlaying = false;
    if (mounted) setState(() {});
    try {
      await audioPlayerEx.stop();
    } catch (_) {}
    try {
      await stemVideoController?.stopAndReset();
    } catch (_) {}
  }

  Future<void> _handlePlayAudio({bool isPlayable = true, Function? playStateListener}) async {
    if (QuizPlayConfig.of(context).isDemo) {
      playStateListener?.call();
      return;
    }
    // 文本考核题型统一为：进入和点击按钮只播 TTS，不再用视频代替题干播放。
    await _stopStemMedia();
    if (isPlayable) {
      stemIsPlaying = true;
      if (mounted) setState(() {});
      try {
        await audioPlayerEx.playFileOrNetSync(
          url: _stems?.audioUrl,
          filePath: _stems?.audioFileUrl,
          playbackRate: QuizPlayConfig.of(context).playSpeed,
        );
      } finally {
        stemIsPlaying = false;
        if (mounted) setState(() {});
        playStateListener?.call();
      }
    } else {
      playStateListener?.call();
    }
  }

  void _resetFocus() {
    // 使用微延时确保状态已更新后再请求焦点
    Future.microtask(() {
      if (mounted) {
        FocusScope.of(context).unfocus();
        Future.delayed(const Duration(milliseconds: 50), () {
          if (mounted) focusNode.requestFocus();
        });
      }
    });
  }

  @override
  void dispose() {
    stateController?.cancel();
    inputController.dispose();
    focusNode.dispose();
    _typingCursorBlinkController.dispose();
    audioPlayerEx.dispose();
    unawaited(stemVideoController?.release());
    _newGroupOptionMap.entries.forEachIndexed((int index, entry) {
      for (final VtSpellRandomWordsData data in entry.value) {
        data.textEditingController.dispose();
      }
    });
    super.dispose();
  }
}
