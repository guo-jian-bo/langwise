import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/custom_painter/gradient_border_painter.dart';
import '../component/errShakeWidget.dart';
import '../component/light_bulb_widget.dart';
import '../component/play_text_widget.dart';
import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/input_filter_utils.dart';
import '../utils/keyboard_utils.dart';
import '../utils/singleton_play_file_or_net.dart';

class VFillWords extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 根据语音 填写单词
  /// ```
  ///             Vudio
  /// a b c d e           m   _
  /// f g h i j       j u _ _ e
  /// k l m n o           _   _
  /// p q r s t           k
  /// u v w x y
  /// z
  /// ```
  const VFillWords({super.key, this.data, this.listener});

  @override
  State<VFillWords> createState() => _VFillWordsState();
}

class _VFillWordsState extends State<VFillWords> with TickerProviderStateMixin{

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;
  
  List<_VFillWordsData> dataList = [
    // _VFillWordsData(startPosition: Offset(2, 0), text: "milk", direction: "down"),
    // _VFillWordsData(startPosition: Offset(4, 0), text: "tea", direction: "down"),
    // _VFillWordsData(startPosition: Offset(0, 1), text: "juice", direction: "across"),
  ];

  List<_VFillWordsOptionData> dataOptionList = [
    // _VFillWordsOptionData(position: Offset(1, 1), letter: "u"),
    // _VFillWordsOptionData(position: Offset(2, 1), letter: "i"),
    // _VFillWordsOptionData(position: Offset(3, 1), letter: "c"),
    // _VFillWordsOptionData(position: Offset(4, 1), letter: "e"),
    // _VFillWordsOptionData(position: Offset(4, 0), letter: "t"),
  ];

  List<_VFillWordsSelectOptionData> selectOptionList = [];
  
  final int letterRowSize = 15;
  final int letterColumnSize = 8;
  QuizModelConfig quizModelConfig = QuizModelConfig();
  List<_VFillWordsBoxData> gridViewData = [];
  List<_VFillWordsBoxData> currentWord = [];
  bool _isPlaying = false;
  bool isAllComplete = false;
  bool isRead = false;
  double letterSize = 100.wMin;
  double letterInterval = 10.wMin;
  final GlobalKey mainGlobalKey = GlobalKey();
  final GlobalKey pageGlobalKey = GlobalKey();
  final GlobalKey titleGlobalKey = GlobalKey();
  Size fillMainBoxSize = Size.zero;
  /// 当前选中单词的框
  Rect currentWordBoxRect = Rect.zero;
  /// 0=正确 1=错误
  int isCorrectError = -1;
  int currentIndex = 0;
  int oldIndex = 0;
  String currentShowText = "";
  String inputLastText = "";
  ///start=0停止 start=1时间过后闪烁 start=2立即闪烁
  int tipsFlag = 1;

  bool animationFlag = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  StreamSubscription<QuizStateType>? stateController;

  @override
  void initState() {
    super.initState();
    if(widget.data != null){
      logModel.exerciseId = widget.data?.uid;
      initParamData();
      initLetterData();
      currentWord = getCurrentWord(currentIndex);
      getCurrentShowText();
      WidgetsBinding.instance.addPostFrameCallback((_) { 
        stateListener();
        getLetterSize();
        WidgetsBinding.instance.addPostFrameCallback((_) { 
          KeyboardUtils.showKeyboard();
          logModel.startTime = DateTime.now();
          if(mounted) widget.listener?.onStep?.call(logModel);
          logStep.startTime = DateTime.now();
          getWordRect();
          focusFistInput();
          isRead = true;
          if(mounted) setState(() {});
          Future.delayed(const Duration(seconds: 1), (){
            playCurrentNetAudio();
          });

          if(quizModelConfig.isChoice){
            for(int i = 0; i < selectOptionList.length; i++){

              QuizLettersModel? letterAudio = QuizLettersUtils.getLetter(context, selectOptionList[i].letter);
              selectOptionList[i].audio = letterAudio?.audioUrl;
              selectOptionList[i].audioFile = letterAudio?.audioFileUrl;

              Future.delayed(Duration(milliseconds: (i + 1) * 100), (){
                selectOptionList[i].initShow = true;
                if(mounted) setState(() {});
              });
            }
          }

        });
        
      });
    }
    
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.stop();
        await _stopAllStemVideos();
        isCorrectError = -1;
        _isPlaying = false;
        if (mounted) setState(() {});
      } 
    });
  }

  @override
  void dispose() {
    for (final item in dataList) {
      unawaited(item.videoController?.release());
    }
    audioPlayerEx.dispose();
    stateController?.cancel();
    super.dispose();
  }

  void initParamData(){
    dataList.clear();
    dataOptionList.clear();
    List<QuizModelStems?>? stems = widget.data!.stems;
    QuizModelConfig? config = widget.data!.config;
    quizModelConfig = config??QuizModelConfig();
    if(stems == null) {
      logModel.endTime = DateTime.now();
      widget.listener?.onFinish?.call(logModel);
      return;
    }
    for(QuizModelStems? item in stems){
      if(item == null) continue;
      List<int?> position = item.position??[];
      Offset offset = Offset.zero;
      if(position.isNotEmpty){
        offset = Offset((position.first??0).toDouble(), (position.last??0).toDouble());
      }
      dataList.add(_VFillWordsData(
        startPosition: offset,
        text: item.text??"",
        audio: item.audioUrl,
        audioFile: item.audioFileUrl,
        image: item.imageUrl,
        video: item.video,
        videoController: (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText)
            ? TipsVideoWidgetController()
            : null,
        direction: item.direction??"ACROSS",
      ));
    }

    List<QuizModelOptions?>? options = widget.data!.options;
    if(options == null) {
      logModel.endTime = DateTime.now();
      widget.listener?.onFinish?.call(logModel);
      return;
    }
    
    for(QuizModelOptions? item in options){
      if(item == null) continue;
      List<int?> positions = item.positions??[];
      Offset offset = Offset.zero;
      if(positions.isNotEmpty){
        offset = Offset((positions.first??0).toDouble(), (positions.last??0).toDouble());
      }
      dataOptionList.add(_VFillWordsOptionData(
        letter: item.text??"",
        position: offset,
      ));

      selectOptionList.add(_VFillWordsSelectOptionData(
        letter: item.text??"",
        key: GlobalKey(),
        width: letterSize,
        height: letterSize,
      ));
    }

  }

  void getLetterSize(){
    RenderBox? pageRender = pageGlobalKey.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? titleRender = titleGlobalKey.currentContext?.findRenderObject() as RenderBox?;
    if(pageRender == null || titleRender == null) return;
    EdgeInsets mainPadding = MediaQuery.of(context).padding;
    Size pageSize = pageRender.size;
    Size titleSize = titleRender.size;
    double pageWidth = pageSize.width - mainPadding.left - mainPadding.right;
    double pageHeight = pageRender.size.height - titleSize.height - 16.wMin - mainPadding.bottom - mainPadding.top;
    if(quizModelConfig.isChoice){
      pageHeight -= 120.wMin;
    }
    pageHeight -= 100.wMin;
    double letterH = (pageHeight - (letterInterval * letterColumnSize)) / letterColumnSize;
    double letterW = (pageWidth - (letterInterval * letterRowSize)) / letterRowSize;

    letterSize = min(letterW, letterH);
    if(letterSize > 100.wMin) letterSize = 100.wMin;

    fillMainBoxSize = Size(
      letterSize * letterRowSize + letterInterval * letterRowSize - letterInterval + 140.wMin, 
      letterSize * letterColumnSize + letterInterval * letterRowSize - letterInterval, 
    );

    for(int i = 0; i < selectOptionList.length; i++){
      selectOptionList[i].width = letterSize;
      selectOptionList[i].height = letterSize;
    }

    if(mounted) setState(() {});
  }


  void initLetterData(){
    gridViewData.clear();
    for(int i = 0; i < letterRowSize * letterColumnSize; i++){
      int row = i ~/ letterRowSize; // 计算行数
      int column = i % letterRowSize; // 计算列数
      Offset itemOffset = Offset(column.toDouble(), row.toDouble());
      String? option = _getOptionLetter(itemOffset);
      List<Map<String, dynamic>>? letterList = _getLetterAtPosition(row, column);
      
      String? letter;
      List<int> indexs = [];

      if(letterList != null){
        letter = letterList.first['letter'];
        for(var item in letterList){
          indexs.add(item['index']);
        }
      }
      
      gridViewData.add(_VFillWordsBoxData(
        offset: itemOffset,
        input: letter == null ? null : TextEditingController(text: option != null ? "" : letter),
        key: GlobalKey(),
        focusNode: FocusNode(),
        show: letter != null,
        isFill: option != null,
        letter: letter,
        indexKey: indexs,
      ));
    }

  }

  /// 获取当前字母的坐标数据
  List<_VFillWordsBoxData> getCurrentWord(int index){
    List<_VFillWordsBoxData> list = [];
    int length = dataList[index].text.length;
    Offset start = dataList[index].startPosition;
    String direction = dataList[index].direction;

    // 遍历每个字母的位置
    for (int i = 0; i < length; i++) {
      double x, y;
      if (direction == 'DOWN') {
        // 横向，x 坐标不变，y 坐标加 i
        x = start.dx;
        y = start.dy + i;
      } else if (direction == 'ACROSS') {
        // 纵向，x 坐标加 i，y 坐标不变
        x = start.dx + i;
        y = start.dy;
      } else {
        continue; // 不支持其他方向
      }
      Offset offset = Offset(x, y);
      _VFillWordsBoxData? resp = getGridViewItem(offset);
      if(resp == null) continue;
      list.add(resp);
    }

    return list;
  }

  _VFillWordsBoxData? getGridViewItem(Offset offset){
    for(int i = 0; i < gridViewData.length; i++){
      if(gridViewData[i].offset == offset){
        return gridViewData[i];
      }
    }
    return null;
  }

  void getCurrentShowText(){
    currentShowText = "";
    for(int i = 0; i < currentWord.length; i++){
      if(currentWord[i].isFill){
        if(currentWord[i].input?.text != ""){
          currentShowText += currentWord[i].input?.text??"";
        }else{
          currentShowText += " _ ";
        }
      }else{
        currentShowText += currentWord[i].letter??"";
      }
    }
    if(mounted) setState(() {});
  }

  /// 获取需要填充的位置
  String? _getOptionLetter(Offset offset){
    for(var letter in dataOptionList){
      if(letter.position == offset){
        return letter.letter;
      }
    }
    return null;
  }

  /// 根据行列计算是否有字母
  List<Map<String, dynamic>>? _getLetterAtPosition(int row, int column) {
    List<Map<String, dynamic>> respList = [];
    for (int i = 0; i < dataList.length; i++) {
      int length = dataList[i].text.length;
      int dx = dataList[i].startPosition.dx.toInt();
      int dy = dataList[i].startPosition.dy.toInt();
      if (dataList[i].direction == 'DOWN') {
        // 判断是否在纵向方向上
        if (column == dx && row >= dy && row < dy + length) {
          respList.add({
            "letter": dataList[i].text[row - dy],
            "index": i,
          });
        }
      } else if (dataList[i].direction == 'ACROSS') {
        // 判断是否在横向方向上
        if (row == dy && column >= dx && column < dx + length) {
          respList.add({
            "letter": dataList[i].text[column - dx],
            "index": i,
          });
        }
      }
    }
    if(respList.isEmpty) return null;
    return respList; // 为空则没有字母
  }

  /// 获取单词真个框的位置大小
  void getWordRect() {
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;

    // 获取父容器的 RenderBox
    RenderBox? parentRenderBox = mainGlobalKey.currentContext?.findRenderObject() as RenderBox?;
    if(parentRenderBox == null) return;

    // 遍历 curWord 中的每个字符来获取其位置和大小
    for (int i = 0; i < currentWord.length; i++) {
      _VFillWordsBoxData char = currentWord[i];
      RenderBox? item = char.key?.currentContext?.findRenderObject() as RenderBox?;
      if (item == null) return;

      // 获取字符的全局坐标
      Offset position = item.localToGlobal(Offset.zero); // 获取字符的全局位置
      Size size = item.size; // 获取字符的大小

      // 将字符的全局坐标转换为父容器的局部坐标
      Offset localPosition = parentRenderBox.globalToLocal(position);

      // 更新 minX, minY, maxX, maxY
      minX = min(minX, localPosition.dx - letterInterval / 2);
      minY = min(minY, localPosition.dy - letterInterval / 2);
      maxX = max(maxX, localPosition.dx + size.width + letterInterval / 2);
      maxY = max(maxY, localPosition.dy + size.height + letterInterval / 2);
    }
    // 返回一个矩形
    currentWordBoxRect = Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  void _tapItemLetter(int index){
    if(isCorrectError != -1) return;
    if(gridViewData[index].isComplete) return;
    // if(quizModelConfig.isChoice) {
    //   if(!gridViewData[index].isFill) return;
    // }
    initTips();
    if(gridViewData[index].indexKey.length > 1){
      if(gridViewData[index].focusNode?.hasFocus??true){
        if(currentIndex == gridViewData[index].indexKey.first){
          currentIndex = gridViewData[index].indexKey.last;
        }else{
          currentIndex = gridViewData[index].indexKey.first;
        }
      }else{
        if(currentIndex == gridViewData[index].indexKey.first){
          currentIndex = gridViewData[index].indexKey.first;
        }else{
          currentIndex = gridViewData[index].indexKey.last;
        }
      }
    }else{
      currentIndex = gridViewData[index].indexKey.first;
    }
    if(oldIndex != currentIndex){
      playCurrentNetAudio();
    }
    oldIndex = currentIndex;
    currentWord = getCurrentWord(currentIndex);
    getWordRect();
    getCurrentShowText();

    for(int i = 0; i < gridViewData.length; i++){
      gridViewData[i].isSelect = false;
    }
    if(!gridViewData[index].isFill) return;
    gridViewData[index].isSelect = true;
    if(mounted) setState(() {});
  }

  void initTips(){
    tipsFlag = 0;
    if(mounted) setState(() {});
    Future.delayed(const Duration(milliseconds: 100), (){
      tipsFlag = 1;
      if(mounted) setState(() {});
    });
  }

  void _tapItemLetterEnabled(int index){
    if(isCorrectError != -1) return;
    if(gridViewData[index].isComplete) return;
    initTips();
    currentIndex = gridViewData[index].indexKey.first;
    if(oldIndex != currentIndex){
      playCurrentNetAudio();
    }
    oldIndex = currentIndex;
    currentWord = getCurrentWord(currentIndex);
    for(int i = 0; i < gridViewData.length; i++){
      gridViewData[i].isSelect = false;
    }
    for(int i = 0; i < currentWord.length; i++){
      if(currentWord[i].isFill && !currentWord[i].isComplete){
        currentWord[i].isSelect = true;
        currentWord[i].focusNode?.requestFocus();
        break;
      }
    }
    getWordRect();
    getCurrentShowText();
    if(mounted) setState(() {});
  }

  Future<void> _onChanged() async{
    focusFistInput();
    getCurrentShowText();
    checkOtherWord();
    bool currentWordAllFill = true;
    for (int i = 0; i < currentWord.length; i++) {
      if (currentWord[i].input?.text.isEmpty??true) {
        currentWordAllFill = false;
        break;
      }
    }
    if (!currentWordAllFill) {
      animationFlag = false;
      if(mounted) setState(() {});
      return;
    }
    
    bool isErr = false;
    for (int i = 0; i < currentWord.length; i++) {
      if(currentWord[i].letter != currentWord[i].input?.text){
        isErr = true;
        break;
      }
    }

    _VFillWordsBoxData? currentSelect;
    for(int i = 0; i < currentWord.length; i++){
      if(currentWord[i].focusNode?.hasFocus??false){
        currentSelect = currentWord[i];
        break;
      }
    }

    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.keyboard;
    logStep.details = QuizLogStepDetails(
      target: currentSelect?.letter,
      match: inputLastText,
    );
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    if(isErr){

      errorCount ++;
      bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
      if(isContinue == false) return;

      for (int i = 0; i < currentWord.length; i++) {
        currentWord[i].isErr = true;
      }
      isCorrectError = 1;
      if(mounted) setState(() {});
      await AssetAudioUtils.playErr();
      for (int i = 0; i < currentWord.length; i++) {
        currentWord[i].isErr = false;
        if(!currentWord[i].isFill) continue;
        if(currentWord[i].isComplete) continue;
        currentWord[i].input?.clear();
      }
      isCorrectError = -1;
      getCurrentShowText();
      focusFistInput();
      animationFlag = false;
      if(mounted) setState(() {});

    }else{

      errorCount = 0;
      for (int i = 0; i < currentWord.length; i++) {
        currentWord[i].isComplete = true;
      }
      dataList[currentIndex].isComplete = true;
      isCorrectError = 0;
      bool isAllBingo = checkAllWord();
      if(isAllBingo){
        Future.delayed(const Duration(milliseconds: 1000), () async{
          if(mounted) FocusScope.of(context).unfocus();
          isAllComplete = true;
          if(mounted) setState(() {});
          await AssetAudioUtils.playBingo();
          logModel.endTime = DateTime.now();
          widget.listener?.onFinish?.call(logModel);
        });
      }else{
        await AssetAudioUtils.playBingo();
        isCorrectError = -1;
        nextWord();
        getCurrentShowText();
        focusFistInput();
        animationFlag = false;
        if(mounted) setState(() {});
      }
    }
  }

  void nextWord(){
    int next = -1;
    for(int i = 0; i < dataList.length; i++){
      if(dataList[i].isComplete) continue;
      next = i;
      break;
    }
    if(next != -1){
      currentIndex = next;
      if(oldIndex != currentIndex){
        playCurrentNetAudio();
      }
      oldIndex = currentIndex;
      currentWord = getCurrentWord(currentIndex);
      getWordRect();
    }
  }

  bool checkAllWord(){
    for(int i = 0; i < dataList.length; i++){
      List<_VFillWordsBoxData> items = getCurrentWord(i);
      for (int j = 0; j < items.length; j++) {
        if(items[j].letter != items[j].input?.text){
          return false;
        }
      }
    }
    return true;
  }

  void checkOtherWord(){
    for(int i = 0; i < dataList.length; i++){
      if(currentIndex == i) continue;
      List<_VFillWordsBoxData> items = getCurrentWord(i);
      bool isErr = false;
      for (int j = 0; j < items.length; j++) {
        if(items[j].letter != items[j].input?.text){
          isErr = true;
          break;
        }
      }
      
      if(!isErr){
        dataList[i].isComplete = true;
        for (int j = 0; j < items.length; j++) {
          items[j].isComplete = true;
        }
      }

    }

    if(mounted) setState(() {});
  }

  /// 获取下一个焦点
  void focusFistInput(){
    
    for(int i = 0; i < gridViewData.length; i++){
      gridViewData[i].isSelect = false;
    }
    for(int i = 0; i < currentWord.length; i++){
      if(!currentWord[i].isFill) continue;
      if(currentWord[i].isComplete) continue;
      if(currentWord[i].input?.text.isEmpty??false){
        currentWord[i].focusNode?.requestFocus();
        currentWord[i].isSelect = true;
        break;
      }
    }
    if(mounted) setState(() {});
  }

  /// 回到上一个焦点
  void focusPreviousInput(){
    int currentFocusedIndex = -1;
    for (int i = 0; i < currentWord.length; i++) {
      if (currentWord[i].focusNode?.hasFocus ?? false) {
        currentFocusedIndex = i;
        break;
      }
    }
    if (currentFocusedIndex == -1) return; // 如果没有找到当前焦点，则退出
    for(int i = 0; i < gridViewData.length; i++){
      gridViewData[i].isSelect = false;
    }
    bool isFist = true;
    for (int i = currentFocusedIndex - 1; i >= 0; i--) {
      if (!currentWord[i].isFill) continue; // 如果没有填充，跳过
      if (currentWord[i].isComplete) continue; // 如果已经完成，跳过
      currentWord[i].focusNode?.requestFocus(); // 请求焦点
      currentWord[i].isSelect = true; // 选中该单词
      isFist = false;
      break; // 找到上一个有效焦点后退出循环
    }
    if(isFist){
      focusFistInput();
    }
    if(mounted) setState(() {});
  }

  void playCurrentNetAudio(){
    if(currentIndex < 0 || currentIndex >= dataList.length) return;
    if(!(quizModelConfig.stemAudio??true) && !quizModelConfig.stemIsVideo) return;
    try {
      if(QuizPlayConfig.of(context).isDemo) return;
    } catch (e) {
      return;
    }
    if(quizModelConfig.stemIsVideo){
      _prepareCurrentStemVideoPlay().then((_) async{
        _isPlaying = true;
        if(mounted) setState(() {});
        try {
          await dataList[currentIndex].videoController?.playOnce();
        } finally {
          _isPlaying = false;
          if(mounted) setState(() {});
        }
      });
      return;
    }
    _stopAllStemVideos().then((_) {
      _isPlaying = true;
      if(mounted) setState(() {});
      audioPlayerEx.playFileOrNetSync(
        playbackRate: QuizPlayConfig.of(context).playSpeed,
        url: dataList[currentIndex].audio,
        filePath: dataList[currentIndex].audioFile,
      ).then((_){
        _isPlaying = false;
        if(mounted) setState(() {});
      }).catchError((e){
        _isPlaying = false;
        if(mounted) setState(() {});
      });
    });
  }

  Future<void> _stopAllStemVideos({_VFillWordsData? except}) async{
    for (final item in dataList) {
      if (item != except) {
        await item.videoController?.stopAndReset();
      }
    }
  }

  Future<void> _prepareCurrentStemVideoPlay() async{
    if(currentIndex < 0 || currentIndex >= dataList.length) return;
    await audioPlayerEx.stop();
    await _stopAllStemVideos(except: dataList[currentIndex]);
  }


  void animationToCompleteItem({double begin = 0, double end = 1, void Function(double)? onUpdate, void Function()? onCompleted, int milliseconds = 800}){
    if(!mounted) return;
    final AnimationController matchController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: milliseconds),
    );

    final Animation<double> animation = Tween<double>(
      begin: begin,
      end: end,
    ).animate(CurvedAnimation(
      parent: matchController,
      curve: Curves.easeInOut, // 更平滑的曲线
    ));

    matchController.addListener(() {
      onUpdate?.call(animation.value);
    });

    matchController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        matchController.dispose();
        onCompleted?.call();
      }
    });
    // 开启动画
    matchController.forward();
  }

  _VFillWordsBoxData? getCurrentSelectBlankData(){
    for(int i = 0; i < currentWord.length; i++){
      if(currentWord[i].isSelect){
        return currentWord[i];
      }
    }
    return null;
  }

  void playNetAudio(String? fileAudio, String? audio, {void Function()? onRes}){
    unawaited(_stopAllStemVideos());
    audioPlayerEx.playFileOrNet(
      playbackRate: QuizPlayConfig.of(context).playSpeed,
      url: audio,
      filePath: fileAudio,
    ).then((_){
      onRes?.call();
    }).catchError((e){
      onRes?.call();
    });
  }


  Future<void> tapOptionItem(_VFillWordsSelectOptionData data, {bool isTap = false}) async{
    _isPlaying = false;
    if (mounted) setState(() {});
    _VFillWordsBoxData? resp = getCurrentSelectBlankData();
    if(resp == null) {
      animationFlag = false;
      if (mounted) setState(() {});
      return;
    }

    logStep.endTime = DateTime.now();
    logStep.trigger = isTap ? QuizLogTrigger.click : QuizLogTrigger.drag;
    logStep.details = QuizLogStepDetails(
      target: resp.letter,
      match: data.letter,
    );
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    if (resp.letter != data.letter) {
      // 错误
      errorCount ++;
      bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
      if(isContinue == false) return;
      data.isCorrectError = 1;
      if (mounted) setState(() {});
      await AssetAudioUtils.playErr();
      data.isOpacity = false;
      if (mounted) setState(() {});
      await Future.delayed(const Duration(milliseconds: 300));
      data.isHide = false;
      data.isCorrectError = -1;
      animationFlag = false;
      if (mounted) setState(() {});
      
      return;
    }

    errorCount = 0;

    RenderBox? wordRen = resp.key?.currentContext?.findRenderObject() as RenderBox?;
    if (wordRen == null) {
      animationFlag = false;
      if (mounted) setState(() {});
      return;
    }
    RenderBox? itemRen = data.key.currentContext?.findRenderObject() as RenderBox?;
    if (itemRen == null) {
      animationFlag = false;
      if (mounted) setState(() {});
      return;
    }

    // 获取全局偏移量
    Offset wordOffset = itemRen.globalToLocal(wordRen.localToGlobal(Offset.zero));
    wordOffset += data.offset;
    wordOffset -= Offset(-0.5.wMin, 0);
    if(!mounted) return;
    // 动画过程中的更新
    animationToCompleteItem(
      onUpdate: (t) {
        data.offset = (Offset.lerp(data.offset, wordOffset, t) ?? Offset.zero);
        if (mounted) setState(() {});
      },
      onCompleted: () async{
        if(!mounted) return;
        if(isCorrectError != -1) {
          resp.input?.text = inputLastText;
          animationFlag = false;
          if (mounted) setState(() {});
          return;
        }
        resp.input?.text = data.letter;
        inputLastText = resp.input?.text??"";
        data.isOpacity = true;
        await Future.delayed(const Duration(milliseconds: 300));
        data.isHide = true;
        
        _onChanged();
        
      },
    );
  }

  void _onPanStartOption(_VFillWordsSelectOptionData data){
    data.isMove = true;
    if(quizModelConfig.optionAudio??true){
      SingletonPlayFileOrNet.playFileOrNet(
        playbackRate: QuizPlayConfig.of(context).playSpeed,
        url: data.audio,
        filePath: data.audioFile,
      );
    }
  }

  void _onPanUpdateOption(DragUpdateDetails details, _VFillWordsSelectOptionData data){
    data.offset += details.delta;
    if (mounted) setState(() {});
  }

  Future<void> _onPanEndOption(_VFillWordsSelectOptionData data) async{
    _isPlaying = false;
    data.isMove = false;
    if (mounted) setState(() {});
    _VFillWordsBoxData? resp = getCurrentSelectBlankData();
    if(resp == null) {
      animationFlag = false;
      return;
    }

    RenderBox? wordRen = resp.key?.currentContext?.findRenderObject() as RenderBox?;
    if (wordRen == null) return;
    RenderBox? itemRen = data.key.currentContext?.findRenderObject() as RenderBox?;
    if (itemRen == null) return;
    bool contact = areRectsIntersecting(wordRen, itemRen);

    if(contact && resp.letter == data.letter){
      tapOptionItem(data);
      errorCount = 0;
    }else{
      errorCount ++;
      bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
      if(isContinue == false) return;

      animationToCompleteItem(
        milliseconds: 300,
        onUpdate: (t) {
          data.offset = (Offset.lerp(data.offset, Offset.zero, t) ?? Offset.zero);
          if (mounted) setState(() {});
        },
        onCompleted: () {
          if(contact) tapOptionItem(data);
          if (mounted) setState(() {});
        },
      );
    }
  }

  bool areRectsIntersecting(RenderBox? box1, RenderBox? box2) {
    if (box1 == null || box2 == null) return false;

    // 获取第一个 RenderBox 的边界矩形
    final Rect rect1 = box1.localToGlobal(Offset.zero) & box1.size;

    // 获取第二个 RenderBox 的边界矩形
    final Rect rect2 = box2.localToGlobal(Offset.zero) & box2.size;

    // 判断两个矩形是否相交
    return rect1.overlaps(rect2);
  }

  bool getOptionsMove(){
    for(int i = 0; i < selectOptionList.length; i++){
      if(selectOptionList[i].isMove || selectOptionList[i].isCorrectError != -1 || selectOptionList[i].isTap) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {

    Widget buildTitleWord() {
      _VFillWordsData? currentData = currentIndex >= 0 && currentIndex < dataList.length ? dataList[currentIndex] : null;
      return IgnorePointer(
        ignoring: animationFlag || isCorrectError != -1 || getOptionsMove(),
        child: Container(
          key: ValueKey(currentIndex),
          child: Column(
            key: titleGlobalKey,
            mainAxisSize: MainAxisSize.min,
            children: [
              Visibility(
                visible: quizModelConfig.stemIsVideo && currentData != null,
                child: Container(
                  margin: EdgeInsets.only(bottom: 16.wMin),
                  child: TipsVideoWidget(
                    posterPath: currentData?.image ?? "",
                    videoPath: currentData?.video?.videoFileUrl ?? currentData?.video?.videoUrl ?? "",
                    autoPlayMuted: currentData?.video?.isMute ?? false,
                    width: 260.wMin,
                    height: 260.wMin,
                    controller: currentData?.videoController,
                    startSeconds: currentData?.video?.startSeconds,
                    endSeconds: currentData?.video?.endSeconds,
                    lines: currentData?.video?.lines,
                    ass: currentData?.video?.ass,
                    translateAss: currentData?.video?.chineseTranslateAss,
                    enableInternalTapToPlay: true,
                    onWillPlay: _prepareCurrentStemVideoPlay,
                    onPlayingChanged: (playing) {
                      _isPlaying = playing;
                      if(mounted) setState(() {});
                    },
                  ),
                ),
              ),
              PlayTextWidget(
                text: currentShowText,
                isPlay: _isPlaying,
                iconSize: 60.wMin,
                fontColor: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                hideAudio: quizModelConfig.stemIsVideo || !quizModelConfig.isStemAudioPermitted,
                fontSize: 40.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                testId: '${widget.data?.type ?? 'unknown'}_word_chip',
                testLabel: currentShowText,
                playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
                playTestLabel: currentShowText,
                onTap: () {
                  playCurrentNetAudio();
                },
                onTapPlay: () {
                  playCurrentNetAudio();
                },
              ),
            ],
          ),
        ),
      );
    }

    Widget buildLetterItem(int index){
      if(!gridViewData[index].show) return Container();

      Color textColor = QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary;
      List<Color> borderColors = [
        const Color(0xffffffff).withValues(alpha: 0.4),
        const Color(0xffffffff).withValues(alpha: 0.13),
        const Color(0xff999999).withValues(alpha: 0.084),
      ];
      List<Color> backColor = [
        Colors.white.withValues(alpha: 0.13),
        Colors.white.withValues(alpha: 0.13),
      ];
      if(!gridViewData[index].isFill){
        borderColors = [
          Colors.transparent,
          Colors.transparent,
        ];
      }
      if(gridViewData[index].isSelect){
        backColor = [
          Colors.white.withValues(alpha: 0.25),
          Colors.white.withValues(alpha: 0.25),
        ];
        borderColors = [
          const Color(0xffffffff).withValues(alpha: 0.9),
          const Color(0xffffffff).withValues(alpha: 0.612),
          const Color(0xffffffff).withValues(alpha: 0.25),
        ];
      }
      if(gridViewData[index].isErr){
        textColor = const Color(0xffFF4B5A);
        backColor = [
          QuizPlayConfig.of(context).quizPlayStyle.cBgPrimary.withValues(alpha: 0.1),
          QuizPlayConfig.of(context).quizPlayStyle.cBgPrimary.withValues(alpha: 0.1),
        ];
        borderColors = [
          const Color(0xff3CE588).withValues(alpha: 0.4),
          const Color(0xffffffff).withValues(alpha: 0),
        ];
      }else if(gridViewData[index].isComplete){
        textColor = const Color(0xff38CE47);
        backColor = [
          QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary.withValues(alpha: 0.3),
          QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary.withValues(alpha: 0.2),
        ];
        borderColors = [
          const Color(0xff3CE588).withValues(alpha: 0.4),
          const Color(0xffffffff).withValues(alpha: 0),
        ];
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          double fontSize = constraints.maxWidth * 0.5 * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple;
          if(fontSize <= 0) fontSize = 10.wMin;
          return TestBoxWidget(
            id: '${widget.data?.type ?? 'unknown'}_word_chip_${index}',
            label: gridViewData[index].letter ?? gridViewData[index].input?.text ?? '',
            child: GestureDetector(
              onTap: () {
                _tapItemLetterEnabled(index);
              },
              child: CustomPaint(
              painter: GradientBorderPainter(
                strokeWidth: 1.wMin,
                radius: BorderRadius.circular(10.wMin),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: borderColors,
                )
              ),
              child: AnimatedContainer(
                key: gridViewData[index].key,
                alignment: Alignment.center,
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10.wMin),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: backColor,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      gridViewData[index].input?.text??'',
                      style: TextStyle(
                        fontSize: fontSize,
                        color: (quizModelConfig.highlight??false) && gridViewData[index].isComplete && gridViewData[index].isFill ? Colors.blue : textColor,
                        fontWeight: FontWeight.w600,
                        height: 1,
                      ),
                    ),
                    IgnorePointer(
                      ignoring: !gridViewData[index].isFill || gridViewData[index].isComplete || quizModelConfig.isChoice || QuizPlayConfig.of(context).isDemo,
                      child: Opacity(
                        opacity: 0,
                        child: TestBoxWidget(
                          id: '${widget.data?.type ?? 'unknown'}_blank_input_${index}',
                          label: gridViewData[index].letter ?? '',
                          child: TextField(
                            controller: gridViewData[index].input,
                            focusNode: gridViewData[index].focusNode,
                            textAlign: TextAlign.center,
                            textAlignVertical: TextAlignVertical.center,
                            textInputAction: TextInputAction.done,
                            keyboardAppearance: Brightness.dark,

                            keyboardType: TextInputType.text,
                            enableIMEPersonalizedLearning: false, // 是否启用IME更新个性化数据，如打字历史和用户词典数据。
                            autocorrect: false, // 禁用自动更正
                            // enableSuggestions: false, // 禁用预测文本/建议
                            textCapitalization: TextCapitalization.none, // 不自动大写
                            smartDashesType: SmartDashesType.disabled,
                            smartQuotesType: SmartQuotesType.disabled,


                            inputFormatters: [
                              InputFilterUtils.getEnglishNumberAndSymbol(),
                            ],
                            maxLines: 1,
                            enabled: gridViewData[index].isFill || gridViewData[index].isComplete || quizModelConfig.isChoice,
                            readOnly: gridViewData[index].isComplete || quizModelConfig.isChoice || QuizPlayConfig.of(context).isDemo,
                            cursorColor: Colors.transparent,
                            cursorWidth: 0,
                            style: TextStyle(
                              fontSize: fontSize,
                              color: textColor,
                              fontWeight: FontWeight.w700,
                              height: 1,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              counterText: "",
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              enabledBorder: InputBorder.none,
                            ),
                            onTap: () {
                              _tapItemLetter(index);
                            },
                            onChanged: (value) {
                              if(isCorrectError != -1) {
                                gridViewData[index].input?.text = inputLastText;
                                return;
                              }
                              if(value.trim() == ""){
                                gridViewData[index].input?.clear();
                                return;
                              }
                              if(value != ""){
                                gridViewData[index].input?.text = value[value.length - 1];
                                inputLastText = gridViewData[index].input?.text??"";
                                _onChanged();
                              }else{
                                focusPreviousInput();
                              }
                            },
                            onSubmitted: (value) {
                              for (int i = 0; i < currentWord.length; i++) {
                                currentWord[i].isSelect = false;
                              }
                              if(mounted) setState(() {});
                              focusFistInput();
                            },
                            onTapOutside: (event) {
                              if(Platform.isMacOS || Platform.isWindows){
                                if(gridViewData[index].focusNode?.hasFocus == true){
                                  gridViewData[index].focusNode?.requestFocus();
                                }
                              }
                            },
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
      );
    }

    Widget buildWordContent(){
      List<Color> boxColors = [
        const Color(0xff00131F).withValues(alpha: 0.41),
        const Color(0xff00131F).withValues(alpha: 0.41),
      ];
      Color boxBorderColor = const Color(0xff2FB2FF);
      if(isCorrectError == 0){
        boxBorderColor = const Color(0xff38CE47).withValues(alpha: 0.98);
        boxColors = [
          const Color(0xff114026).withValues(alpha: 0.2),
          const Color(0xff2CA663).withValues(alpha: 0.2),
        ];
      }else if(isCorrectError == 1){
        boxBorderColor = const Color(0xffFF4B5A).withValues(alpha: 0.98);
        boxColors = [
          const Color(0xffE3FFF4).withValues(alpha: 0.0),
          const Color(0xffB1B1B1).withValues(alpha: 0.072),
        ];
      }

      return Stack(
        key: mainGlobalKey,
        clipBehavior: Clip.none,
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            top: currentWordBoxRect.top,
            left: currentWordBoxRect.left,
            child: ErrShakeWidget(
              shakeOffset: 5,
              scaleOneTime: false,
              shakeCount: 2,
              showAnimation: isCorrectError == 1,
              shakeDuration: const Duration(milliseconds: 300),
              shake: isCorrectError == 1,
              scale: false,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: currentWordBoxRect.width,
                height: currentWordBoxRect.height,
                decoration: BoxDecoration(
                  border: Border.all(width: 1, color: boxBorderColor),
                  borderRadius: BorderRadius.circular(10.wMin),
                  gradient: RadialGradient(
                    colors: boxColors,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            child: GridView.builder(
              itemCount: gridViewData.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              clipBehavior: Clip.none,
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: letterRowSize,
                mainAxisSpacing: 16.wMin,
                crossAxisSpacing: 16.wMin,
                mainAxisExtent: letterSize,
              ),
              itemBuilder: (context, index) {
                return buildLetterItem(index);
              },
            ),
          ),
        ],
      );
    }

    Widget buildSelectOption(){
      return Container(
        height: 120.wMin,
        alignment: Alignment.center,
        child: Wrap(
          children: List.generate(selectOptionList.length, (index){
            return AnimatedScale(
              duration: const Duration(milliseconds: 200),
              scale: selectOptionList[index].initShow ? 1 : 0.5,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: selectOptionList[index].isOpacity ? 0 : (selectOptionList[index].initShow ? 1 : 0),
                child: IgnorePointer(
                  ignoring: animationFlag,
                  child: GestureDetector(
                    onTapDown: (details) {
                      if(!isRead) return;
                      if(selectOptionList[index].isCorrectError != -1) return;
                      if(selectOptionList[index].isTap) return;
                      if(selectOptionList[index].isMove) return;
                      setState(() {
                        selectOptionList[index].isTap = true;
                      });
                    },
                    onTapUp: (details) {
                      if(selectOptionList[index].isCorrectError != -1) return;
                      if(selectOptionList[index].isMove) return;
                      setState(() {
                        selectOptionList[index].isTap = false;
                      });
                      _isPlaying = false;
                      if(mounted) setState(() {});
                      if(animationFlag) return;
                      animationFlag = true;
                      playNetAudio(
                        selectOptionList[index].audioFile,
                        selectOptionList[index].audio,
                        onRes: () {
                          tapOptionItem(selectOptionList[index], isTap: true);
                        },
                      );

                      
                    },
                    onTapCancel: () {
                      if(!isRead) return;
                      if(selectOptionList[index].isCorrectError != -1) return;
                      if(selectOptionList[index].isMove) return;
                      setState(() {
                        _isPlaying = false;
                        selectOptionList[index].isTap = false;
                      });
                    },
                  
                    onPanStart: (details) {
                      if(!isRead) return;
                      if(selectOptionList[index].isCorrectError != -1) return;
                      if(selectOptionList[index].isTap) return;
                      if(selectOptionList[index].isMove) return;
                      _isPlaying = false;
                      if(mounted) setState(() {});
                      _onPanStartOption(selectOptionList[index]);
                    },
                    onPanUpdate: (details) {
                      if(!isRead) return;
                      if(selectOptionList[index].isCorrectError != -1) return;
                      _onPanUpdateOption(details, selectOptionList[index]);
                    },
                    onPanEnd: (details) {
                      if(!isRead) return;
                      if(selectOptionList[index].isCorrectError != -1) return;
                      _onPanEndOption(selectOptionList[index]);
                    },
                    child: TestBoxWidget(
                      id: '${widget.data?.type ?? 'unknown'}_option_drag_item_${index}',
                      label: selectOptionList[index].letter,
                      child: ErrShakeWidget(
                        shakeOffset: 3,
                        scaleOneTime: false,
                        shakeCount: 2,
                        showAnimation: true,
                        shakeDuration: const Duration(milliseconds: 200),
                        shake: selectOptionList[index].isCorrectError == 1,
                        scale: false,
                        child: Transform.translate(
                        offset: selectOptionList[index].offset,
                        child: AnimatedContainer(
                        duration: Duration(milliseconds: selectOptionList[index].isTap ? 0 : 200),
                        margin: EdgeInsets.symmetric(
                          horizontal: selectOptionList[index].isHide ? 0 : 16.wMin,
                          vertical: 3.wMin,
                        ),
                        child: CustomPaint(
                          key: selectOptionList[index].key,
                          painter: GradientBorderPainter(
                            strokeWidth: 1.wMin,
                            radius: BorderRadius.circular(10.wMin),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: selectOptionList[index].isTap || selectOptionList[index].isMove ? [
                                const Color(0xff5CFFD3).withValues(alpha: 0.9),
                                const Color(0xffB1FFEA).withValues(alpha: 0.594),
                              ] :  selectOptionList[index].isCorrectError == -1 ? [
                                Colors.white.withValues(alpha: 0.4),
                                Colors.white.withValues(alpha: 0.0001),
                                Colors.white.withValues(alpha: 0.0001),
                                Colors.white.withValues(alpha: 0.1),
                              ] : [
                                const Color(0xffFF5F61).withValues(alpha: 0.152),
                                const Color(0xffFF525D).withValues(alpha: 0.38),
                              ],
                            )
                          ),
                          child: AnimatedContainer(
                            alignment: Alignment.center,
                            width: selectOptionList[index].isHide ? 0 : (selectOptionList[index].width),
                            height: selectOptionList[index].height != null ? (selectOptionList[index].height!) : null,
                            duration: Duration(milliseconds: selectOptionList[index].isTap ? 0 : 200),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10.wMin),
                              gradient: RadialGradient(
                                colors: selectOptionList[index].isTap || selectOptionList[index].isMove ? [
                                  const Color(0xffE3FFF4).withValues(alpha: 0.279),
                                  const Color(0xffDFFFEF).withValues(alpha: 0.207),
                                ] : selectOptionList[index].isCorrectError == -1 ? [
                                  const Color(0xff808080).withValues(alpha: 0.3),
                                  const Color(0xff808080).withValues(alpha: 0.3),
                                ] : [
                                  const Color(0xffFF9394),
                                  const Color(0xffB95253),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: selectOptionList[index].isCorrectError == 1 ? 1 : 0),
                                  offset: const Offset(0, 3.5),
                                  blurRadius: 10.wMin,
                                ),
                              ],
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                double fontSize = constraints.maxWidth * 0.5 * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple;
                                if(fontSize <= 0) fontSize = 10.wMin;
                                return Text(
                                  selectOptionList[index].letter,
                                  style: TextStyle(
                                    fontSize: fontSize,
                                    color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      ),
                    ),
                        ),
                      ),
                ),
              ),
            );
          }),
        ),
      );
    }
  
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: Container(
        margin: EdgeInsets.symmetric(horizontal: 32.wMin, vertical: 16.wMin),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          key: pageGlobalKey,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: isRead && !isAllComplete ? 1 : 0,
                child: SingleChildScrollView(
                  clipBehavior: Clip.none,
                  child: Stack(
                    children: [
                      Container(
                        width: fillMainBoxSize.width,
                        padding: EdgeInsets.symmetric(horizontal: 20.wMin, vertical: 16.wMin),
                        decoration: BoxDecoration(
                          color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20.wMin),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            buildTitleWord(),
                            SizedBox(height: 16.wMin),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20.wMin),
                              child: Container(
                                padding: EdgeInsets.all(16.wMin),
                                decoration: BoxDecoration(
                                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(20.wMin),
                                  boxShadow: [
                                    BoxShadow(
                                      color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.01), 
                                      blurRadius: 0, 
                                      spreadRadius: 0,
                                    ),
                                    BoxShadow(
                                      color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.01), 
                                      blurRadius: 3,
                                      offset: Offset(0, 5.wMin)
                                    ),
                                  ],
                                ),
                                child: buildWordContent(),
                              ),
                            ),
                            Visibility(
                              visible: quizModelConfig.isChoice,
                              child: buildSelectOption(),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: GestureDetector(
                          child: LightBulbWidget(
                            key: ValueKey(tipsFlag),
                            start: tipsFlag,
                            testId: '${widget.data?.type ?? 'unknown'}_light_bulb_button',
                            testLabel: '提示',
                            onTap: () {
                              tipsFlag = 0;
                              errorCount = 0;
                              if(mounted) setState(() {});
                              for(int i = 0; i < currentWord.length; i++){
                                if(currentWord[i].isSelect){
                                  currentWord[i].input?.text = currentWord[i].letter??"";
                                  // tapOptionItem(selectOptionList[index]);
        
                                  _onChanged();
        
                                  if(quizModelConfig.isChoice){
                                    for(int j = 0; j < selectOptionList.length; j++){
                                      if(selectOptionList[j].letter == currentWord[i].letter){
                                        selectOptionList[j].isOpacity = true;
                                        if(mounted) setState(() {});
                                        Future.delayed(const Duration(milliseconds: 200), (){
                                          selectOptionList[j].isHide = true;
                                          if(mounted) setState(() {});
                                          Future.delayed(const Duration(milliseconds: 200), (){
                                            selectOptionList.removeAt(j);
                                            if(mounted) setState(() {});
                                          });
                                        });
                                        break;
                                      }
                                    }
                                  }
        
                                  break;
                                }
                              }
                              Future.delayed(const Duration(milliseconds: 1000), (){
                                tipsFlag = 1;
                                if(mounted) setState(() {});
                              });
                            },
                          ),
                        
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SuccessfulPairingWidget(
                width: 400.wMin,
                height: 400.wMin,
                scale: isAllComplete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VFillWordsData{
  Offset startPosition;
  String text;
  String direction;
  bool isComplete = false;
  String? audio;
  String? audioFile;
  String? image;
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;

  _VFillWordsData({
    required this.startPosition,
    required this.text,
    required this.direction,
    this.audio,
    this.audioFile,
    this.image,
    this.video,
    this.videoController,
  });
}

class _VFillWordsBoxData{
  Offset offset;
  String? letter;
  bool isFill;
  bool show;
  TextEditingController? input;
  FocusNode? focusNode;
  GlobalKey? key;
  bool isSelect = false;
  List<int> indexKey;
  bool isComplete = false;
  bool isErr = false;

  _VFillWordsBoxData({
    required this.offset,
    required this.indexKey,
    this.isFill = false,
    this.show = false,
    this.letter,
    this.input,
    this.focusNode,
    this.key,
  });
}

class _VFillWordsOptionData{
  Offset position;
  String letter;
  _VFillWordsOptionData({
    required this.position,
    required this.letter,
  });
}

class _VFillWordsSelectOptionData{
  String letter;
  /// -1没有状态 0=正确 1=错误
  int isCorrectError = -1;
  bool initShow = false;
  bool isOpacity = false;
  bool isTap = false;
  bool isMove = false;
  bool isHide = false;
  Offset offset = Offset.zero;
  GlobalKey key;
  double? width;
  double? height;
  String? audio;
  String? audioFile;
  _VFillWordsSelectOptionData({
    required this.letter,
    required this.key,
    this.width,
    this.height,
  });

}
