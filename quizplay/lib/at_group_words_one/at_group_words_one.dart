import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:common_utils/common_utils.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/audio_utils.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/light_bulb_widget.dart';
import '../component/success_border_widget.dart';
import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/words_search.dart';
import '../utils/words_utils.dart';
import 'line_paint.dart';

Map<String, dynamic> test = {
  "uid": 149249,
  "type": "WORD_SEARCH",
  "purpose": "LEARN",
  "stems": [
    {
      "text": "a",
      "audioUrl": "https://track.timelywise.cn/img/a1TAFy5H87vcRwHRsrHoLWM2DUZiTAfZG17WwlGcgrKr22wk.mp3?auth_key=1760598906-twt8s6mfxxhm-0-35d2a244a5e134e175e08c5f35bc8aea",
      "imageUrl": "https://img.timelywise.cn/knowledge/semantic/D45E19FB56073A96417E9CB32B15B2E9.webp?auth_key=1760598906-5a8uxy8pzuy8-0-1567c3fea9f25442be6fa18d92f5f215",
      "imageKey": "knowledge/semantic/D45E19FB56073A96417E9CB32B15B2E9.webp"
    },
    {
      "text": "ah",
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/441DF6CCE4CB52717AA677C1DDEFC217.mp3?auth_key=1760598906-jjhtrus1zadt-0-c529d45b6da5f1327cd453ea9e3cf6e1",
      "imageUrl": "https://img.timelywise.cn/knowledge/semantic/35094DFD9FBF931D46200D8728A5E00E.webp?auth_key=1760598906-fdw3t8a1wd7x-0-98ab2076e6d05019a4d379e03dc8f7ae",
      "imageKey": "knowledge/semantic/35094DFD9FBF931D46200D8728A5E00E.webp"
    },
    {
      "text": "am",
      "audioUrl": "https://track.timelywise.cn/knowledge/speech/D4B8855DD94E38111E038EF3AB4A6E34.mp3?auth_key=1760598906-fzjuudq7yqlb-0-4f2aeddba2e6cb978a8b65119d7a7dc7",
      "imageUrl": "https://img.timelywise.cn/knowledge/semantic/A99034413A38AB95BB89C2F9835A6B66.webp?auth_key=1760598906-ex2x048lfrvp-0-3418c5f4f4ef01f55699d91abb086466",
      "imageKey": "knowledge/semantic/A99034413A38AB95BB89C2F9835A6B66.webp"
    },
    {
      "text": "I"
    }
  ],
  "config": {
    "uid": 1333,
    "stemDisplay": "TEXT",
    "optionDisplay": "TEXT",
    "preTeaching": null,
    "stemAudio": true,
    "optionAudio": true,
    "questionAudio": null,
    "inputMode": null,
    "highlight": null,
    "followSentence": null,
    "breakdownLevel": null,
    "optionCount": null,
    "errorCount": null
  }
};

class ATGroupWordsOne extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 根据语音或文字拼词1
  /// ```
  /// a b d c d     boy
  /// b i a p a     girl
  /// a t b o y     dog
  /// u r w e v
  /// p q w e b
  /// ```
  const ATGroupWordsOne({super.key, this.listener, this.data});

  @override
  State<ATGroupWordsOne> createState() => _ATGroupWordsOneState();
}

class _ATGroupWordsOneState extends State<ATGroupWordsOne> with TickerProviderStateMixin{

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  List<QuizModelStems> stemsAllData = [];
  /// 0=基础 1=隐藏文本
  int stemType = 0;
  QuizModelConfig quizModelConfig = QuizModelConfig();
  List<_ATGroupWordsOneAnswer> answersList = [];

  Set<int> selectedIndexes = <int>{};
  Map<int, String> alphabet = {};
  List<List<String>> currentGirdList = [];
  int indexQuestion = 0;

  double charWidth = 50.wMin;

  /// 字母表中每行/列的个数
  int puzzleSizeH = 0;
  int puzzleSizeW = 0;

  final GlobalKey globalKey = GlobalKey();
  _ATGroupWordsOneAnswer? curAnswer;
  String curText = '';
  Offset firstPoint = Offset.zero;
  Offset lastPoint = Offset.zero;
  Color color = const Color(0xffA6A6A6);
  bool isChoosing = false;
  int startCol = 0;
  int startRow = 0;
  int endCol = 0;
  int endRow = 0;

  bool isRead = false;

  bool isPad = false;

  double wordListH = 200.wMin;

  /// 0=正确 1=错误
  int isCorrectError = -1;

  /// start=0停止 start=1时间过后闪烁 start=2立即闪烁
  int tipsFlag = 1;

  /// 需要提示的下标
  int tipsIndex = -1;

  bool isAllComplete = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  StreamSubscription<QuizStateType>? stateController;

  @override
  void initState() {
    super.initState();
    // widget.data = QuizModel.fromJson(test);
    WidgetsBinding.instance.addPostFrameCallback((_) async{
      stateListener();
      if(widget.data != null){
        logModel.exerciseId = widget.data?.uid;
        setParamData();
        await initData();
        initSize();
      }
    });
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.stop();
        await _stopAllStemVideos();
        isCorrectError = -1;
        firstPoint = lastPoint;
        selectedIndexes.clear();
        curText = '';
        for(int i = 0; i < answersList.length; i++){
          answersList[i].isPlaying = false;
        }
        if (mounted) setState(() {});
      } 
    });
  }

  @override
  void dispose() {
    for (final item in answersList) {
      unawaited(item.videoController?.release());
    }
    audioPlayerEx.dispose();
    stateController?.cancel();
    super.dispose();
  }

  void setParamData(){
    if(widget.data == null) return;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if(stems == null) return;
    quizModelConfig = widget.data?.config??QuizModelConfig();
    if(quizModelConfig.stemIsText){
      stemType = 0;
    }else if(quizModelConfig.stemIsAudio){
      stemType = 1;
    }else if(quizModelConfig.stemIsVideo){
      stemType = 1;
    }
    stemsAllData.clear();
    for(int i = 0 ; i < stems.length; i++){
      if(stems[i] == null) continue;
      stemsAllData.add(stems[i]!);
    }
  }



  void initSize(){
    isRead = false;
    if(mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) async{
      isPad = MediaQuery.of(context).size.shortestSide >= 600;

      isRead = true;

      logModel.startTime = DateTime.now();
      if(mounted) widget.listener?.onStep?.call(logModel);

      if(mounted) setState(() {});
    });
  }

  Future<void> initData() async{
    answersList.clear();
    
    for(int i = 0; i < stemsAllData.length; i++){
      String? str = stemsAllData[i].text;
      if(ObjectUtil.isEmptyString(stemsAllData[i].text)) continue;
      // str = str!.toLowerCase();

      answersList.add(_ATGroupWordsOneAnswer(
        index: i,
        txt: "",
        txtBefore: str!,
        originTxt: stemsAllData[i].text!,
        audio: stemsAllData[i].audioUrl,
        audioFile: stemsAllData[i].audioFileUrl,
        image: stemsAllData[i].imageUrl,
        video: stemsAllData[i].video,
        videoController: (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText)
            ? TipsVideoWidgetController()
            : null,
        isRight: false,
        isPlaying: false,
        hideText: stemType == 1,
      ));
    }
    curAnswer = answersList.first;

    logStep = QuizLogStepModel(
      startTime: DateTime.now(),
      trigger: QuizLogTrigger.swipe,
      details: QuizLogStepDetails(
        target: curAnswer?.originTxt,
      ),
    );

    initPuzzle();
    
    Future.delayed(const Duration(seconds: 1), (){
      playItemText(curAnswer!);
    });

  }

  bool get isLandscape => MediaQuery.of(context).orientation == Orientation.landscape;

  void initPuzzle() {
    puzzleSizeH = curAnswer!.txtBefore.length + 1;
    puzzleSizeW = curAnswer!.txtBefore.length + 1;
    final List<String> wl = [curAnswer!.txtBefore];
    final WSSettingsOwn ws = WSSettingsOwn(
      width: puzzleSizeW,
      height: puzzleSizeH,
      allowExtraBlanks: false,
      orientations: List.from([
        WSOrientationOwn.horizontal,
        WSOrientationOwn.vertical,
        WSOrientationOwn.diagonal,
      ]),
    );
    final WordSearchOwn wordSearch = WordSearchOwn();

    final WSNewPuzzleOwn newPuzzle = wordSearch.newPuzzle(wl, ws);
    currentGirdList = newPuzzle.puzzle;

    alphabet.clear();
    selectedIndexes.clear();

    int j = 0;
    for (var p in newPuzzle.puzzle) {
      for (var w in p) {
        alphabet.addAll({
          j: w,
        });
        j += 1;
      }
    }

    if(mounted) setState(() {});
  }

  down(PointerEvent event) {
    if(isCorrectError != -1) return;
    if (isChoosing || answersList[indexQuestion].isRight) return;
    reset();
    final RenderBox box = globalKey.currentContext!.findRenderObject() as RenderBox;

    Offset local = box.globalToLocal(event.position);
    endCol = startCol = adjustW(local.dx ~/ charWidth);
    endRow = startRow = adjustH(local.dy ~/ charWidth);
    isChoosing = true;
    lastPoint = firstPoint;
    selectedIndexes.clear();
    setState(() {});
  }

  _detectTapedItem(PointerEvent event) {
    if(isCorrectError != -1) return;
    if (curAnswer?.isRight??true) return;
    final RenderBox box = globalKey.currentContext!.findRenderObject() as RenderBox;
    Offset local = box.globalToLocal(event.position);
    endCol = adjustW(local.dx ~/ charWidth);
    endRow = adjustH(local.dy ~/ charWidth);
    int temp;
    int cols = endCol - startCol;
    int rows = endRow - startRow;
    if (cols != 0 && rows != 0) {
      double ratio = (cols / rows).abs();
      if (ratio > 1) {
        if (ratio > 2) {
          endRow = startRow;
        } else {
          endRow = startRow + ((cols * rows) > 0 ? cols : -cols);
          if (endRow < 0) {}
        }
      } else if (ratio < 1) {
        if ((rows / cols).abs() > 2) {
          endCol = startCol;
        } else {
          endCol = startCol + ((cols * rows) > 0 ? rows : -rows);
        }
      }
    }
    curText = '';
    selectedIndexes.clear();
    int startIndex, endIndex;
    if (startRow == endRow) {
      startIndex = getIndex(startCol, startRow);
      endIndex = getIndex(endCol, startRow);
      if (startIndex > endIndex) {
        temp = endIndex;
        endIndex = startIndex;
        startIndex = temp;
      }
      for (var i = startIndex; i <= endIndex; ++i) {
        selectedIndexes.add(i);
        curText += alphabet[i]!;
      }
    } else if (startCol == endCol) {
      if (rows > 0) {
        startIndex = startRow;
        endIndex = endRow;
      } else {
        startIndex = endRow;
        endIndex = startRow;
      }
      for (var i = startIndex; i <= endIndex; ++i) {
        int j = getIndex(startCol, i);
        selectedIndexes.add(j);
        curText += alphabet[j]!;
      }
    } else {
      int diffx = cols > 0 ? 1 : -1;
      int diffy = rows > 0 ? 1 : -1;
      for (var i = 0; i < (cols.abs()) + 1; ++i) {
        int x = startCol + diffx * i;
        int y = startRow + diffy * i;
        if (x < 0 || y < 0 || x >= puzzleSizeW || y >= puzzleSizeH) {
          break;
        }
        endCol = x;
        endRow = y;
        int j = getIndex(x, y);
        selectedIndexes.add(j);
        if (diffx > 0) {
          curText += alphabet[j]!;
        } else {
          curText = alphabet[j]! + curText;
        }
      }
    }
    firstPoint = Offset(startCol * charWidth + charWidth / 2, startRow * charWidth + charWidth / 2); //+yy(7));
    lastPoint = Offset(endCol * charWidth + charWidth / 2, endRow * charWidth + charWidth / 2); //+yy(7));
    curAnswer?.txt = curText;
    setState(() {});
  }

  Future<void> _clearSelection(PointerUpEvent event) async {
    if(curAnswer == null) return;
    if(isCorrectError != -1) return;
    if (curAnswer?.isRight??true) return;
    if(curText == "") return;
    String s = curAnswer?.txtBefore??"";
    curAnswer?.isRight = s == curText;
    isChoosing = false;
    curAnswer?.isPlaying = false;
    if(mounted) setState(() {});

    logStep.endTime = DateTime.now();
    logStep.details?.match = curText;
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);

    if (curAnswer!.isRight) {

      errorCount = 0;
      tipsFlag = 0;
      isCorrectError = 0;
      color = Colors.green;
      if(mounted) setState(() {});

      if(checkRight()){// 全部完成
        await Future.delayed(const Duration(milliseconds: 1000));
        isAllComplete = true;
        if(mounted) setState(() {});
        await AssetAudioUtils.playBingo();
        logModel.endTime = DateTime.now();
        if(mounted) widget.listener?.onFinish?.call(logModel);
      }else{
        await AssetAudioUtils.playBingo();
        curAnswer = answersList.firstWhere((element) => !element.isRight, orElse: () => answersList.last);
        indexQuestion = curAnswer!.index;

        logStep = QuizLogStepModel(
          startTime: DateTime.now(),
          trigger: QuizLogTrigger.swipe,
          details: QuizLogStepDetails(
            target: curAnswer?.originTxt,
          ),
        );
        errorCount = 0;

        initPuzzle();
        await Future.delayed(const Duration(milliseconds: 800));
        playItemText(curAnswer!);
        tipsFlag = 1;
        isCorrectError = -1;

        firstPoint = lastPoint;
        selectedIndexes.clear();
        curText = '';
        if(mounted) setState(() {});
      }
     
    } else {

      color = Colors.red;
      isCorrectError = 1;
      if(mounted) setState(() {});
      await AssetAudioUtils.playErr();

      await Future.delayed(const Duration(milliseconds: 500));
      isCorrectError = -1;
      errorCount ++;

      if(mounted){
        bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
        if(isContinue == false) return;
      }
      
      if(mounted) setState(() {});
      if (curAnswer?.isRight??true) return;

      curAnswer?.txt = "";
      firstPoint = lastPoint;
      selectedIndexes.clear();

      playItemText(curAnswer!);
      
    }
  }


  bool checkRight() {
    for (var i = 0; i < answersList.length; ++i) {
      if (!answersList[i].isRight) {
        return false;
      }
    }
    return true;
  }

  int getIndex(int col, int row) {
    return (row * puzzleSizeW + col);
  }

  int adjustW(int c) {
    if (c < 0) return 0;
    if (c >= puzzleSizeW) return puzzleSizeW - 1;
    return c;
  }

  int adjustH(int c) {
    if (c < 0) return 0;
    if (c >= puzzleSizeH) return puzzleSizeH - 1;
    return c;
  }

  void reset() {
    answersList.firstWhere((element) => element.index == indexQuestion).txt = "";
    if (answersList.firstWhere((element) => element.index == indexQuestion).isPlaying) {
      answersList.firstWhere((element) => element.index == indexQuestion).isPlaying = false;
    }
    color = const Color(0xffA6A6A6);
    setState(() {});
  }

  Future<void> onTapRightItem(_ATGroupWordsOneAnswer data) async{
    errorCount = 0;
    tipsFlag = 0;
    tipsIndex = -1;
    isCorrectError = -1;
    setState(() {});
    if(data.isRight) return;

    /// txt不为空说明正在滑动答题 这时候不允许点击
    for(var item in answersList){
      if(item.txt.isNotEmpty){
        return;
      }
    }

    // if (await isAudioPlaying()) {
      stopAll();
    // }
    curAnswer = data;
    initPuzzle();

    if(quizModelConfig.optionIsAudio){
      data.audioDuration = await PlayAudioUtils.getAudioDuration(
        initSpeed: QuizPlayConfig.of(context).playSpeed,
        audioUrl: data.audio,
        audioFileUrl: data.audioFile,
      );
    }

    logStep = QuizLogStepModel(
      startTime: DateTime.now(),
      trigger: QuizLogTrigger.swipe,
      details: QuizLogStepDetails(
        target: data.originTxt,
      ),
    );

    _ATGroupWordsOneAnswer? answer = firstWhereOrNull(answersList, (element) => !element.isRight);
    if (answer != null) {
      answersList.firstWhere((element) => !element.isRight).txt = "";
    }
    indexQuestion = data.index;
    playItemText(data);
    setState(() {});
    Future.delayed(const Duration(milliseconds: 200), (){
      tipsFlag = 1;
      if(mounted) setState(() {});

    });
  }

  _ATGroupWordsOneAnswer? firstWhereOrNull(List<_ATGroupWordsOneAnswer> list, bool Function(_ATGroupWordsOneAnswer) test) {
    for (var element in list) {
      if (test(element)) {
        return element;
      }
    }
    return null;
  }

  String getShowText(_ATGroupWordsOneAnswer data){
    if (data.isRight) {
      return data.originTxt;
    }
    if (data.txt.isNotEmpty) {
      return data.txt.toLowerCase();
    }
    if (data.hideText == true) {
      return ".....";
    }
    return data.originTxt;
  }

  /// 停止播放 所有图标状态
  void stopAll() {
    for (var element in answersList) {
      if (element.isPlaying) {
        element.isPlaying = false;
      }
    }
  }

  Future<void> _stopAllStemVideos({_ATGroupWordsOneAnswer? except}) async{
    for (final item in answersList) {
      if (item != except) {
        await item.videoController?.stopAndReset();
      }
    }
  }

  Future<void> _prepareStemVideoPlay(_ATGroupWordsOneAnswer data) async{
    await audioPlayerEx.stop();
    await _stopAllStemVideos(except: data);
  }

  Future<void> playItemText(_ATGroupWordsOneAnswer data) async{
    stopAll();
    await _stopAllStemVideos(except: quizModelConfig.stemIsVideo ? data : null);

    if(!(quizModelConfig.stemAudio??true) && !quizModelConfig.stemIsVideo) return;
    if(!mounted) return;
    try {
      if(QuizPlayConfig.of(context).isDemo) return;
    } catch (e) {
      return;
    }

    data.isPlaying = true;
    if(mounted) setState(() {});

    if(quizModelConfig.stemIsVideo){
      try {
        await _prepareStemVideoPlay(data);
        await data.videoController?.playOnce();
      } finally {
        data.isPlaying = false;
        if(mounted) setState(() {});
      }
      return;
    }

    audioPlayerEx.playFileOrNetSync(
      url: data.audio,
      filePath: data.audioFile,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_){
      data.isPlaying = false;
      if(mounted) setState(() {});
    }).catchError((e){
      data.isPlaying = false;
      if(mounted) setState(() {});
    });
  }


  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;
    if(curAnswer == null) return Container();

    charWidth = (850.wMin) / (puzzleSizeW);

    Widget itemCardWidget(MapEntry<int, String> e){
      bool isSelected = selectedIndexes.contains(e.key);
      return ErrShakeWidget(
        shakeOffset: 5,
        scaleOneTime: false,
        shakeCount: 2,
        showAnimation: isCorrectError == 1 && isSelected,
        shakeDuration: const Duration(milliseconds: 300),
        shake: isCorrectError == 1 && isSelected,
        scale: false,
        child: _LetterItemWidget(
          charWidth: charWidth,
          isSelected: isSelected,
          isCorrectError: isCorrectError,
          zoom: tipsIndex == e.key,
          data: e,
        ),
      );
    }

    Widget wrapWidget = Container(
      key: globalKey,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        transitionBuilder: (child, animation) {
          final slideIn = Tween<Offset>(
            begin: const Offset(0, -1.1),
            end: Offset.zero,
          ).animate(animation);
    
          final slideOut = Tween<Offset>(
            begin: const Offset(0, 1.1),
            end: Offset.zero,
          ).animate(animation);
    
          final currentKey = ValueKey(currentGirdList.hashCode);
    
          if (child.key == currentKey) {
            return SlideTransition(position: slideIn, child: child);
          } else {
            return SlideTransition(position: slideOut, child: child);
          }
        },
        child: Container(
          key: ValueKey(currentGirdList.hashCode),
          width: 850.wMin,
          height: 850.wMin,
          alignment: Alignment.center,
          child: TestBoxWidget(
            id: '${widget.data?.type ?? 'unknown'}_word_option_${indexQuestion}',
            label: curAnswer?.originTxt ?? '',
            child: Listener(
              onPointerDown: down,
              onPointerMove: _detectTapedItem,
              behavior: HitTestBehavior.opaque,
              onPointerUp: _clearSelection,
              child: CustomPaint(
                painter: selectedIndexes.isNotEmpty ? LinePainter2(
                  strokeWidth: charWidth / 4,
                  isRight: curAnswer?.isRight??false,
                  lastP: lastPoint,
                  firstP: firstPoint,
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.3),
                ) : null,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  children: alphabet.entries.map((e){
                    return itemCardWidget(e);
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    Widget textListItemWidget(_ATGroupWordsOneAnswer data){
      QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

      return TapScaleWidget(
        onTap: data.isRight ? null : () {
          onTapRightItem(data);
        },
        testId: '${widget.data?.type ?? 'unknown'}_word_option_${data.index}',
        testLabel: getShowText(data),
        scale: 1.01,
        child: Opacity(
          opacity: indexQuestion == data.index || data.isRight ? 1 : 0.6,
          child: SuccessBorderWidget(
            width: 700.wMin,
            height: 137.wMin,
            showSuccessBorder: data.isRight,
            successBorderWidth: 6.wMin,
            borderRadius: 16.wMin,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 20.wMin),
              decoration: BoxDecoration(
                color: quizPlayStyle.cSurfaceQuinary,
                borderRadius: BorderRadius.circular(16.wMin),
              ),
              child: Row(
                children: [
                  Visibility(
                    visible: quizModelConfig.isStemAudioPermitted && !quizModelConfig.stemIsVideo,
                    child: Container(
                      margin: EdgeInsets.only(right: 10.wMin),
                      child: PlayIconButton(
                        playing: data.isPlaying,
                        size: 66.wMin,
                        testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${data.index}',
                        testLabel: getShowText(data),
                        onTap: () {
                          playItemText(data);
                        },
                      ),
                    ),
                  ),
                  Visibility(
                    visible: !quizModelConfig.stemIsAudio && !quizModelConfig.stemIsVideo,
                    child: Expanded(
                      child: AutoSizeText(
                        getShowText(data),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 80.wMin * quizPlayStyle.fontSizeMultiple,
                          color: quizPlayStyle.cTextPrimary,
                          fontWeight: FontWeight.w600,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                  Visibility(
                    visible: quizModelConfig.stemIsAudio,
                    child: Expanded(
                      child: Container(
                        alignment: Alignment.centerLeft,
                        child: data.txt.isEmpty ? PlayAudioWaveWidget(
                          key: ValueKey(data.isPlaying),
                          playing: data.isPlaying,
                          audioDuration: data.audioDuration,
                          height: 80.wMin,
                          width: 300.wMin,
                        ) : AutoSizeText(
                          getShowText(data),
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 80.wMin * quizPlayStyle.fontSizeMultiple,
                            color: quizPlayStyle.cTextPrimary,
                            fontWeight: FontWeight.w600,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Visibility(
                    visible: quizModelConfig.stemIsVideo,
                    child: Expanded(
                      child: Container(
                        alignment: Alignment.centerLeft,
                        child: data.txt.isEmpty
                            ? SizedBox(
                                width: 140.wMin,
                                height: 100.wMin,
                                child: TipsVideoWidget(
                                  posterPath: data.image ?? "",
                                  videoPath: data.video?.videoFileUrl ?? data.video?.videoUrl ?? "",
                                  autoPlayMuted: data.video?.isMute ?? false,
                                  width: 140.wMin,
                                  height: 100.wMin,
                                  showLight: false,
                                  controller: data.videoController,
                                  startSeconds: data.video?.startSeconds,
                                  endSeconds: data.video?.endSeconds,
                                  lines: data.video?.lines,
                                  ass: data.video?.ass,
                                  translateAss: data.video?.chineseTranslateAss,
                                  enableInternalTapToPlay: false,
                                  onWillPlay: () async{
                                    await _prepareStemVideoPlay(data);
                                  },
                                  onPlayingChanged: (playing) {
                                    data.isPlaying = playing;
                                    if(mounted) setState(() {});
                                  },
                                ),
                              )
                            : AutoSizeText(
                                getShowText(data),
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 80.wMin * quizPlayStyle.fontSizeMultiple,
                                  color: quizPlayStyle.cTextPrimary,
                                  fontWeight: FontWeight.w600,
                                  height: 1,
                                ),
                              ),
                      ),
                    ),
                  ),

              
              
              
                ],
              ),
            ),
          ),
        ),
      );
    }
    
    return Container(
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: isRead && !isAllComplete ? 1 : 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  alignment: Alignment.center,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(right: 50.wMin, left: 10.wMin),
                    child: Column(
                      spacing: 40.wMin,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: List.generate(answersList.length, (index){
                        return textListItemWidget(answersList[index]);
                      }),
                    ),
                  ),
                ),

                wrapWidget,
              ],
            ),
          ),
          Positioned(
            right: 20.wMin,
            top: 20.wMin,
            child: LightBulbWidget(
              start: tipsFlag,
              testId: '${widget.data?.type ?? 'unknown'}_light_bulb_button_${indexQuestion}',
              testLabel: '提示',
              onTap: () {
                setState(() {
                  tipsFlag = 0;
                });
                WSSolvedOwn res = WordSearchOwn().solvePuzzle(currentGirdList, [curAnswer?.originTxt??""]);
                WSLocationOwn first = res.found.first;
                tipsIndex = first.y * puzzleSizeW + first.x;
                Future.delayed(const Duration(milliseconds: 1000), (){
                  setState(() {
                    tipsFlag = 1;
                  });
                });
                Future.delayed(const Duration(milliseconds: 2000), (){
                  tipsIndex = -1;
                  if(mounted) setState(() {});
                });
              },
            ),
          ),
          Center(
            child: SuccessfulPairingWidget(
              width: 400.wMin,
              height: 400.wMin,
              scale: isAllComplete,
            ),
          ),
        ],
      ),
    );
  }
}

class _LetterItemWidget extends StatefulWidget {
  final double charWidth;
  final MapEntry<int, String> data;
  final bool isSelected;
  final int isCorrectError;
  final bool zoom;
  const _LetterItemWidget({
    required this.charWidth, 
    required this.data, 
    required this.isSelected, 
    required this.isCorrectError,
    this.zoom = false,
  });

  @override
  State<_LetterItemWidget> createState() => __LetterItemWidgetState();
}

class __LetterItemWidgetState extends State<_LetterItemWidget>  with TickerProviderStateMixin{

  late AnimationController _controller;

  late AnimationController zoomController;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _controller.repeat(reverse: false);

    zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

  }

  @override
  void dispose() {
    _controller.dispose();
    zoomController.dispose();
    super.dispose();
  }


  @override
  void didUpdateWidget(covariant _LetterItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(widget.zoom != oldWidget.zoom){
      if(widget.zoom){
        zoomController.repeat(reverse: true);
      }else{
        if(zoomController.status == AnimationStatus.completed) {
          zoomController.reverse();
        }else{
          zoomController.reset();
        }
      }
    }
  }

  

  @override
  Widget build(BuildContext context) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color textColor = quizPlayStyle.cTextPrimary;
    Color borderColor = quizPlayStyle.cBorderSecondary;
    if(widget.isCorrectError == -1 && widget.isSelected){
      borderColor = quizPlayStyle.cBorderBrand;
    } else if(widget.isCorrectError == 0 && widget.isSelected){//正确
      borderColor = quizPlayStyle.cSurfaceSuccess;
      textColor = quizPlayStyle.cSurfaceSuccess;
    }else if(widget.isCorrectError == 1 && widget.isSelected){//错误
      borderColor = quizPlayStyle.cSurfaceError;
      textColor = quizPlayStyle.cSurfaceError;
    }

    if(widget.zoom){
      borderColor = quizPlayStyle.cBorderBrand;
    }

    double margin = widget.charWidth / 25;

    return Container(
      width: widget.charWidth == 0 ? 100.wMin : widget.charWidth - margin * 2,
      height: widget.charWidth == 0 ? 100.wMin : widget.charWidth - margin * 2,
      margin: EdgeInsets.all(margin),
      
      child: AnimatedBuilder(
        animation: zoomController,
        builder: (context, child) {
          double scale = 1 + zoomController.value * 0.2;
          return Transform.scale(
            scale: scale,
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                Visibility(
                  visible: widget.isSelected || widget.zoom,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10.wMin),
                      color: quizPlayStyle.cBgTertiary,
                      border: Border.all(
                        color: quizPlayStyle.cBorderBrand,
                        width: 2.wMin,
                      ),
                    ),
                  ),
                ),
                
                Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: quizPlayStyle.cBgTertiary,
                    borderRadius: BorderRadius.circular(10.wMin),
                    border: Border.all(
                      color: borderColor,
                      width: 2.wMin,
                    ),
                  ),
                  child: AutoSizeText(
                    widget.data.value,
                    maxLines: 1,
                    minFontSize: 4,
                    style: TextStyle(
                      fontSize: 60.wMin * quizPlayStyle.fontSizeMultiple,
                      color: textColor,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
      ),
    );
  }
}


class _ATGroupWordsOneAnswer {
  int index;
  String txtBefore;
  String txt;
  String? audio;
  String? audioFile;
  String? image;
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;
  Duration? audioDuration;
  bool isRight;
  bool isPlaying;
  bool? hideText;
  String originTxt;

  _ATGroupWordsOneAnswer(
      {required this.index,
      required this.txt,
      required this.txtBefore,
      required this.audio,
      required this.audioFile,
      this.image,
      this.video,
      this.videoController,
      required this.isRight,
      required this.isPlaying,
      required this.originTxt,
      this.hideText = true});
}
