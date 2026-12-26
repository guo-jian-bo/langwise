import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/karaoke_subtitles_utils.dart';
import '../utils/singleton_play_file_or_net.dart';
import '../utils/utils.dart';

class AlphabetWords extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 连字母组词
  /// ```
  ///       Image
  /// 
  ///   a     b     c
  ///   g     o     y
  ///   c     p     e
  /// ```
  const AlphabetWords({super.key, this.listener, this.data});

  @override
  State<StatefulWidget> createState() => _AlphabetWordsState();
}

class _AlphabetWordsState extends State<AlphabetWords> {

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  String stemImagePath = "";
  String stemImageFilePath = "";
  String? stemAudio;
  String? stemFileAudio;
    QuizModelVideo? stemVideo;
  List<QuizModelGloss?>? gloss;

  bool isPlay = false;
  QuizModelConfig quizModelConfig = QuizModelConfig();
  
  // 初始化的单词
  String initWord = ""; 
  // final String initWord = "test"; 

  /// 其他地方填充的字符
  final String otherAlphabet = 'abcdefghijklmnopqrstuvwxyz';

  final List<QuizModelStems> stemsAllData = [];
  List<AssSubtitle> stemAssList = [];
  int currentIndex = -1;

  /// 内边距
  double paddingSize = 10.wMin;

  /// 字母表 容器大小
  double containerSize = 750.wMin;

  /// 屏幕可用区域大小
  Size mainSize = const Size(400, 400);

  /// 初始化 是否准备好
  bool isRead = false;

  /// 字母球大小
  double letterItemSize = 0;

  /// 每个球之间的距离 动态计算 containerSize / gridViewRowSize * 0.15;
  double letterSpacing = 0;

  /// 拼接成后的单词
  List<_AlphabetWordsData> wordList = [];

  /// 初始视图每行的最小数量 动态计算
  int gridViewRowSize = 3;

  /// 已经选中的路线
  List<Offset> selectOffsetList = [];

  /// 已经选中的wordList下标
  List<int> selectedIndexs = [];

  /// 当前选中的下标
  int selectedIndex = 0;

  /// 字母区域的key 用于位置计算
  final GlobalKey customPaintKey = GlobalKey();

  /// 选择后的单词 
  String showLineWord = "";

  /// 松手后校验的结果 -1还没完成，0=错误，1=正确
  int resultState = -1;

  /// 正在执行动画 还不能点击
  bool isAnimation = false;

  bool isPad = false;

  /// 正确的路线下标
  Set<String> correctRouteIndex = {};

  bool showSuccessAnimation = false;

  /// 初始化是否读完题干
  bool readStemCompleted = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
    TipsVideoWidgetController? stemVideoController;

  StreamSubscription<QuizStateType>? stateController;

  bool isDemo = true;

  @override
  void initState() {
    super.initState();
    if(widget.data != null){
      logModel.exerciseId = widget.data?.uid;
      setParamData();
      WidgetsBinding.instance.addPostFrameCallback((_) async{
        logModel.startTime = DateTime.now();
        if(mounted) widget.listener?.onStep?.call(logModel);
        isDemo = QuizPlayConfig.of(context).isDemo;
        stateListener();
        initAudio();
        setLocalData();
      });
    }
  }

  @override
  void dispose() {
      unawaited(stemVideoController?.release());
    audioPlayerEx.dispose();
    stateController?.cancel();
    super.dispose();
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      if (state == QuizStateType.pauseAllState) {
        await audioPlayerEx.stop();
          await stemVideoController?.stopAndReset();
          _setStemPlaying(false);
        readStemCompleted = true;
        // showLineWord = wordList[selectedIndex].text;
        if (mounted) setState(() {});
        
      } else{
        isAnimation = false;
        if (mounted) setState(() {});
        if(resultState == 1){
          setLocalData();
        }
      }
    });
  }

  void initAudio(){
    if(isDemo) return;
    audioPlayerEx.setAudioContext();
    audioPlayerEx.onPositionChanged.listen((position) {
      if(stemAssList.isNotEmpty && audioPlayerEx.isPlaying){
        int mill = position.inMilliseconds;
        for (int i = 0; i < stemAssList.length; i++) {
          if (mill >= stemAssList[i].startTime && mill <= stemAssList[i].endTime) {
            stemAssList[i].isRead = true;
          } else {
            stemAssList[i].isRead = false;
          }
        }
        if(mounted) setState(() {});
      }
    });
  }

  void setParamData(){
    if(widget.data == null) return;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if(stems == null) return;
    quizModelConfig = widget.data!.config??QuizModelConfig();
    for(int i = 0 ; i < stems.length; i++){
      if(stems[i] == null) continue;

      stemsAllData.add(stems[i]!);
    }
  }

  void setLocalData(){
    currentIndex ++;
    if(currentIndex >= stemsAllData.length) {
      Future.delayed(const Duration(seconds: 1), (){
        logModel.endTime = DateTime.now();
        if(mounted) widget.listener?.onFinish?.call(logModel);
      });
      return;
    }
    initWord = "";
    readStemCompleted = false;
    selectedIndexs.clear();
    selectOffsetList.clear();
    showLineWord = "";
    selectedIndex = 0;
    showSuccessAnimation = false;

    QuizModelStems current = stemsAllData[currentIndex];
    
      unawaited(stemVideoController?.release());
    stemImagePath = current.imageUrl??"";
    stemImageFilePath = current.imageFileUrl??"";
    stemAudio = current.audioUrl;
    stemFileAudio = current.audioFileUrl;
      stemVideo = current.video;
      stemVideoController = stemVideo?.hasPlayableSource == true ? TipsVideoWidgetController() : null;
    gloss = current.gloss;

    initWord = current.text??"";

    // initWord = "123456789";

    stemAssList.clear();
    List<AssSubtitle> subtitleList = KaraokeSubtitlesUtils.parseKaraokeSubtitles(current.textAss??"");
    stemAssList = subtitleList;
    if(mounted) setState(() {});

    init();
  }

  void init(){
    WidgetsBinding.instance.addPostFrameCallback((_) async{
      if(!mounted) return;
      isPad = MediaQuery.of(context).size.shortestSide >= 600;
      if(!isPad){
        paddingSize = 80.wMin;
      }

      final RenderBox box = context.findRenderObject() as RenderBox;
      final Size size = box.size;
      EdgeInsets padding = MediaQuery.of(context).padding;
      mainSize = Size(size.width - padding.left - padding.right, size.height - padding.bottom - padding.top);

      wordList = generateGridWithWord(initWord);
      // 路径中放入初始下标
      selectedIndexs.add(selectedIndex);
      

      _activationItem();
      
      if(mounted) setState(() {});
      await Future.delayed(const Duration(milliseconds: 500));
      isRead = true;
      resultState = -1;
      if(mounted) setState(() {});

      playStemAudio(
        isPlayFlag: quizModelConfig.stemAudio??true,
        onRes: (){
          readStemCompleted = true;
          showLineWord = wordList[selectedIndex].text;
          if(mounted) setState(() {});

          logStep.startTime = DateTime.now();
          logStep.details = QuizLogStepDetails(
            target: initWord,
          );

          if(quizModelConfig.isOptionAudioPermitted && !isDemo){
            SingletonPlayFileOrNet.playFileOrNet(
              filePath: wordList[selectedIndex].audioFile,
              url: wordList[selectedIndex].audio,
              playbackRate: QuizPlayConfig.of(context).playSpeed,
              isMain: false,
            );
          }
        },
      );
    });
  }

  Future<void> playStemAudio({bool isPlayFlag = true, void Function()? onRes}) async{
    if(isDemo) {
      onRes?.call();
      return;
    }
    if(!isPlayFlag) {
      onRes?.call();
      return;
    }
    try {
      await audioPlayerEx.stop();
      await stemVideoController?.stopAndReset();
      _setStemPlaying(true);
      if (!mounted) return;
      double playSpeed = QuizPlayConfig.of(context).playSpeed;
      await audioPlayerEx.playFileOrNetSync(
        filePath: stemFileAudio,
        url: stemAudio,
        playbackRate: playSpeed,
      );
      
    } finally{
      _setStemPlaying(false);
      if(mounted)onRes?.call();
    }
  }

    void _setStemPlaying(bool value) {
      if (isPlay == value) return;
      isPlay = value;
      if (mounted) setState(() {});
    }
  


  /// 获取字母表数组
  List<_AlphabetWordsData> generateGridWithWord(String word) {

    List<List<String>> puzzle = generateWordMatrix(initWord);

    gridViewRowSize = puzzle.length;
    letterSpacing = containerSize / gridViewRowSize * 0.16;
    letterItemSize = (containerSize - letterSpacing * (gridViewRowSize - 1)) / gridViewRowSize;


    int index = 0;
    List<_AlphabetWordsData> respList = [];
    for(int i = 0; i < puzzle.length; i++){
      for(int j = 0; j < puzzle[i].length; j++){
        QuizLettersModel? audioData = QuizLettersUtils.getLetter(context, puzzle[i][j]);
        respList.add(_AlphabetWordsData(
          text: puzzle[i][j],
          key: GlobalKey(),
          index: index,
          audio: audioData?.audioUrl,
          audioFile: audioData?.audioFileUrl,
        ));
        index ++;
      }
    }

    respList[selectedIndex].isActivation = true;
    respList[selectedIndex].isSelected = true;
    
    return respList;
    
  }

  /// 组合字母
  List<List<String>> generateWordMatrix(String word) {
    int wordLength = word.length;

    // 计算适合的矩阵大小
    // int size = (wordLength / gridViewRowSize).ceil(); // 初始gridViewRowSize=3
    int size = gridViewRowSize; // 初始gridViewRowSize=3
    while (size * size < wordLength) {
      size++;
    }
    if(size < gridViewRowSize) size = gridViewRowSize;

    // 创建一个空矩阵
    List<List<String>> matrix = List.generate(size, (_) => List.generate(size, (_) => '', growable: false));

    // 定义上下左右的方向
    final directions = [
      [-1, 0], // 上
      [1, 0],  // 下
      [0, -1], // 左
      [0, 1],  // 右
    ];

    // 随机生成路径
    Random random = Random();
    int currentX = random.nextInt(size);
    int currentY = random.nextInt(size);

    // 用来存储路径
    List<List<int>> path = [];
    Set<String> visited = {};

    // 填充路径
    path.add([currentX, currentY]);
    visited.add('$currentX,$currentY');
    matrix[currentY][currentX] = word[0];

    // 记录第一个字母的坐标
    List<int> firstLetterPosition = [currentX, currentY]; // 记录第一个字母的坐标

    // 路径生成
    while (path.length < wordLength) {
      bool pathFound = false;

      // 尝试多个方向，直到找到一个有效的方向
      for (int j = 0; j < 4; j++) {
        List<int> direction = directions[random.nextInt(directions.length)];
        int nextX = currentX + direction[1];
        int nextY = currentY + direction[0];

        // 确保下一个格子在矩阵范围内，并且没有访问过
        if (nextX >= 0 && nextX < size && nextY >= 0 && nextY < size && !visited.contains('$nextX,$nextY')) {
          currentX = nextX;
          currentY = nextY;
          visited.add('$currentX,$currentY');
          path.add([currentX, currentY]);
          matrix[currentY][currentX] = word[path.length - 1];
          pathFound = true;
          correctRouteIndex = visited;
          break; // 找到一个有效的方向，退出尝试
        }
      }

      // 如果没有找到有效路径，重新开始路径生成
      if (!pathFound && path.length < wordLength) {
        path.clear();
        visited.clear();
        currentX = random.nextInt(size);
        currentY = random.nextInt(size);
        firstLetterPosition = [currentX, currentY];
        path.add([currentX, currentY]);
        visited.add('$currentX,$currentY');
        matrix[currentY][currentX] = word[0];
      }
    }

    // 用随机字母填充空白的位置
    for (int i = 0; i < matrix.length; i++) {
      for (int j = 0; j < matrix[i].length; j++) {
        // 检查当前坐标是否在路径中
        bool isInPath = false;
        for (var coordinate in path) {
          if (coordinate[1] == i && coordinate[0] == j) {
            isInPath = true;
            break;
          }
        }
        // 如果坐标不在路径中，则替换为字母
        if (!isInPath) {
          matrix[i][j] = otherAlphabet[random.nextInt(otherAlphabet.length)];
        }
      }
    }

    selectedIndex = firstLetterPosition[1] * size + firstLetterPosition[0];

    return matrix;
  }


  void _onPanUpdate(Offset panOffset) {
    if(resultState != -1) return;
    if(isAnimation) return;
    for (int i = 0; i < wordList.length; i++) {
      if (wordList[i].key == null) continue;
      if (wordList[i].key!.currentContext == null) continue;

      // 获取 item 的 RenderBox
      RenderBox itemRenderBox = wordList[i].key!.currentContext!.findRenderObject() as RenderBox;

      // 获取 item 的位置和大小（假设每个元素是圆形的，所以宽高相等）
      Offset itemOffset = itemRenderBox.localToGlobal(Offset.zero);

      // 圆心是 item 的中心
      Offset itemCenter = Offset(itemOffset.dx + letterItemSize / 2, itemOffset.dy + letterItemSize / 2);
      double itemRadius = letterItemSize / 2;  // 半径等于宽度的一半

      // 计算 panOffset 和 itemCenter 之间的距离
      double distance = (panOffset - itemCenter).distance;

      // 判断 panOffset 和 itemCenter 的距离是否小于等于圆的半径
      if (distance <= itemRadius) {
        // 只有激活的才能连起来
        if(wordList[i].isActivation){
          wordList[i].isSelected = true;
          selectedIndex = i;

          selectedIndexs.add(i);

          if(!isDemo && quizModelConfig.isOptionAudioPermitted){
              unawaited(audioPlayerEx.stop());
              unawaited(stemVideoController?.stopAndReset());
              _setStemPlaying(false);
            SingletonPlayFileOrNet.playFileOrNet( // 播放音频 要 淡入淡出的感觉
              filePath: wordList[selectedIndex].audioFile,
              url: wordList[selectedIndex].audio,
              playbackRate: QuizPlayConfig.of(context).playSpeed,
              isMain: false,
            );
          }

          if(!selectedIndexs.contains(i)){
            selectedIndexs.add(i);
          }else{
            _checkActivation();
          }
        }
      }
    }
    _activationItem();
    _setOffsetData();
    
    if(mounted) setState(() {});
  }


  void _onTapUp(TapUpDetails details){
    if(isAnimation) return;
    if(resultState != -1) return;
    _onPanUpdate(details.globalPosition);
    _verifyAnswer(isTap: true);
  }

  /// 已经连接的获取位置 和 字母
  void _setOffsetData() {
    if(customPaintKey.currentContext == null) return; 
    // 获取 CustomPaint 的 RenderBox
    RenderBox customPaintRenderBox = customPaintKey.currentContext!.findRenderObject() as RenderBox;

    selectOffsetList.clear();
    showLineWord = "";
    for (int i = 0; i < selectedIndexs.length; i++) {
      _AlphabetWordsData itemData = wordList[selectedIndexs[i]];
      if(itemData.key == null) continue;
      if(itemData.key!.currentContext == null) continue;

      // 获取 item 的 RenderBox
      RenderBox itemRenderBox = itemData.key!.currentContext!.findRenderObject() as RenderBox;

      // 获取 item 的全局位置
      Offset itemGlobalOffset = itemRenderBox.localToGlobal(Offset.zero);

      if(itemData.isActivation){
        // double inverseScale = letterItemSize - letterItemSize / 1.05;
        // itemGlobalOffset = itemGlobalOffset + Offset(inverseScale, inverseScale);
      }

      // 将 item 的全局坐标转换为相对于 CustomPaint 的坐标
      Offset itemRelativeToCustomPaint = customPaintRenderBox.globalToLocal(itemGlobalOffset);

      // 圆心是 item 的中心
      Offset itemCenter = Offset(itemRelativeToCustomPaint.dx + letterItemSize / 2, itemRelativeToCustomPaint.dy + letterItemSize / 2);

      // 将计算出的圆心加入到 selectOffsetList 中
      selectOffsetList.add(itemCenter);
      showLineWord += itemData.text;
    }
  }


  /// 检查除选中的以外 有没有选中的 如果有就删除
  void _checkActivation(){
    int thisIndex = selectedIndexs.indexOf(selectedIndex);
    if(thisIndex == -1) return;
    List<int> respList = selectedIndexs.sublist(0, thisIndex + 1);
    selectedIndexs = respList;

    for (int i = 0; i < wordList.length; i++) {
      if(selectedIndexs.contains(wordList[i].index)) {
        wordList[i].isSelected = true;
      }else{
        wordList[i].isSelected = false;
      }
      
    }
  }

  /// 查找可以连接的字母 设置为激活状态
  void _activationItem(){
    int row = selectedIndex ~/ gridViewRowSize; // 计算当前行
    int col = selectedIndex % gridViewRowSize; // 计算当前列
    List<int> activeIndexes = [];
    // 上
    if (row > 0) activeIndexes.add(selectedIndex - gridViewRowSize);
    // 下
    if (row < gridViewRowSize - 1) activeIndexes.add(selectedIndex + gridViewRowSize);
    // 左
    if (col > 0) activeIndexes.add(selectedIndex - 1);
    // 右
    if (col < gridViewRowSize - 1) activeIndexes.add(selectedIndex + 1);

    // 加上当前的 selectedIndex
    activeIndexes.add(selectedIndex);
    for(int i = 0; i < wordList.length; i++){
      if(wordList[i].isSelected) {
        wordList[i].isActivation = false;
        continue;
      }
      if(activeIndexes.contains(wordList[i].index)){
        wordList[i].isActivation = true;
      }else{
        wordList[i].isActivation = false;
      }
    }

    // 当前的上一个要激活 可以回退
    int previous = selectedIndexs.indexOf(selectedIndex) - 1;
    if(previous < 0) return;
    wordList[selectedIndexs[previous]].isActivation = true;
  }


  /// 松手后验证答案
  Future<void> _verifyAnswer({bool isTap = false}) async{
    if(quizModelConfig.isOptionAudioPermitted){
      await Future.delayed(const Duration(seconds: 1));
    }
    // 字母队列播放完成中后才可以继续
    if(resultState != -1) return;
    if(isAnimation) return;
    isAnimation = true;

    logStep.trigger = isTap ? QuizLogTrigger.click : QuizLogTrigger.swipe;
    logStep.details?.match = showLineWord;
    logStep.endTime = DateTime.now();
    
    // List<int> correctIndex = [];
    // for (var element in correctRouteIndex) {
    //   int x = int.parse(element.split(",").first);
    //   int y = int.parse(element.split(",").last);
    //   correctIndex.add(y * gridViewRowSize + x);
    // }
    // String correctIndexStr = correctIndex.join(",");
    // String selectedIndexsStr = selectedIndexs.join(",");

    if(initWord.startsWith(showLineWord)){
    // if(correctIndexStr.contains(selectedIndexsStr)){
      if(showLineWord == initWord){
        logModel.steps.add(logStep.copyWith());
        if(mounted) widget.listener?.onStep?.call(logModel);

        // await Future.delayed(const Duration(milliseconds: 500));
        resultState = 1;
        if(mounted) setState(() {});
        playStemAudio(
          isPlayFlag: true,
          onRes: () {
            // showSuccessAnimation = true;
            // if(mounted) setState(() {});
            setLocalData();
          },
        );
      }
      isAnimation = false;
      
      
    }else{

      logModel.steps.add(logStep.copyWith());
      if(mounted) widget.listener?.onStep?.call(logModel);

      errorCount ++;
      if(mounted) widget.listener?.onErrorCount?.call(errorCount);

      resultState = 0;
      if(mounted) setState(() {});
      await AssetAudioUtils.playErr();
      resultState = -1;
      if(mounted) setState(() {});

      // 获取从哪个位置开始错误的
      int startErrIndex = 0;
      for(int i = 0; i < selectedIndexs.length; i++){
        if(i >= initWord.length) continue;
        _AlphabetWordsData item = wordList[selectedIndexs[i]];
        if(item.text != initWord[i]){
          startErrIndex = i;
          break;
        }
      }

      if(startErrIndex != 0){//不可能是从第0个开始错 因为第0个是默认的
        // 把错误的选中舍去
        selectedIndexs = selectedIndexs.sublist(0, startErrIndex);
      }else{// 如果为0说明已经回答正确 但是超出啦正确的字符
        // 把错误的舍去 并把正确的最后一位舍去
        selectedIndexs = selectedIndexs.sublist(0, initWord.length - 1);
      }

      // 把没有选中的状态置为false 取消选中和取消激活
      for(int i = 0; i < wordList.length; i++){
        if(!selectedIndexs.contains(wordList[i].index)){
          wordList[i].isSelected = false;
          wordList[i].isActivation = false;
        }
      }

      if(selectedIndexs.isNotEmpty){
        /// 把当前选择的下标改为正确的最后一个
        selectedIndex = selectedIndexs.last;
      }

      /// 重新计算激活状态和位置
      _activationItem();
      _setOffsetData();

      isAnimation = false;
    }

    if(mounted) setState(() {});

  }



  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;

    Widget wordsWidget(){
      return AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isRead ? 1 : 0,
        child: SizedBox(
          width: containerSize + paddingSize * 2,
          height: containerSize + paddingSize * 2,
          child: IgnorePointer(
            ignoring: !readStemCompleted,
            child: TestBoxWidget(
              id: '${widget.data?.type ?? 'unknown'}_draw_canvas',
              label: initWord,
              child: GestureDetector(
                onPanUpdate: (details) => _onPanUpdate(details.globalPosition),
                onPanEnd: (details) => _verifyAnswer(),
                onTapUp: (details) {
                  _onTapUp(details);
                },
                child: ErrShakeWidget(
                  shake: resultState == 0,
                  shakeOffset: 5,
                  scaleOneTime: false,
                  shakeCount: 3,
                  showAnimation: true,
                  shakeDuration: const Duration(milliseconds: 300),
                  scale: false,
                  child: CustomPaint(
                    key: customPaintKey,
                    size: Size(containerSize, containerSize),
                    painter: _AlphabetWordsConnectionPainter(selectOffsetList, letterItemSize / 3, QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.6)),
                    child: GridView.builder(
                      itemCount: wordList.length,
                      padding: EdgeInsets.all(paddingSize),
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: gridViewRowSize,
                        mainAxisSpacing: letterSpacing,
                        crossAxisSpacing: letterSpacing,
                        mainAxisExtent: letterItemSize,
                      ),
                      itemBuilder: (context, index) {
                        final bool isFirstHighlightedCell = selectedIndexs.isNotEmpty &&
                            selectedIndexs.first == wordList[index].index;
                        Widget child = _AlphabetWordsItem(
                          data: wordList[index],
                          readStemCompleted: readStemCompleted,
                          selectedIndex: selectedIndex,
                        );
                        if (isFirstHighlightedCell) {
                          child = Semantics(
                            identifier: 'quizplay-GRID_CONNECTION-${wordList[index].index}',
                            label: wordList[index].text,
                            container: true,
                            child: child,
                          );
                        }
                        return Semantics(
                          identifier: 'quizplay-GRID_CONNECTION-${wordList[index].index}',
                          label: wordList[index].text,
                          container: true,
                          child: child,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget imageWidget(){
      QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
      if(quizModelConfig.stemIsText){
          final bool showStemReplayButton = quizModelConfig.isStemAudioPermitted &&
              ((stemAudio?.trim().isNotEmpty ?? false) || (stemFileAudio?.trim().isNotEmpty ?? false));
          final double actionButtonSize = 64.wMin;
        int matchLength = 0;
        for (int i = 0; i < showLineWord.length && i < initWord.length; i++) {
          if (initWord[i] == showLineWord[i]) {
            matchLength++;
          } else {
            break;
          }
        }
        String highlighted = initWord.substring(0, matchLength);
        String after = initWord.substring(matchLength);
        int allLength = highlighted.length + after.length;

        List<TextSpan> textSpans = [];
        if(stemAssList.isNotEmpty) {
          int currentPosition = 0;
          for(int i = 0; i < stemAssList.length; i++){
            String leftSpace = stemAssList[i].leftSpace;
            if(i != 0) textSpans.add(TextSpan(text: leftSpace));

            for(int j = 0; j < stemAssList[i].text.length; j++){
              currentPosition ++;
              textSpans.add(TextSpan(
                text: stemAssList[i].text[j],
                style: TextStyle(
                  color: currentPosition < matchLength ? quizPlayStyle.cTextBrand : null,
                  backgroundColor: stemAssList[i].isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : null,
                ),
              ));
            }
          }
        }else{
          textSpans.add(TextSpan(
            text: highlighted,
            style: TextStyle(color: quizPlayStyle.cTextBrand),
          ));
          textSpans.add(TextSpan(
            text: after,
          ));
        }

        return Container(
            width: 700.wMin + (showStemReplayButton ? actionButtonSize + 16.wMin : 0),
          height: 600.wMin,
          alignment: Alignment.center,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
            children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 700.wMin),
                    child: AutoSizeText.rich(
                    TextSpan(
                      children: textSpans,
                    ),
                    maxLines: 2,
                    minFontSize: 6,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: allLength > 20 ? 48.wMin : 90.wMin,
                      color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                ),
                  ),
                  if (showStemReplayButton) ...[
                    SizedBox(width: 16.wMin),
                      Padding(
                        padding: EdgeInsets.only(top: 3.wMin),
                        child: Align(
                          alignment: Alignment.center,
                        child: PlayIconButton(
                          size: actionButtonSize,
                          playing: isPlay,
                          testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${currentIndex}',
                          testLabel: initWord,
                          onTap: () => playStemAudio(
                            isPlayFlag: quizModelConfig.isStemAudioPermitted,
                          ),
                        ),
                        ),
                    ),
                  ],
            ],
          ),
            ),
        );
      }else if(quizModelConfig.stemIsAudio){
        return TestBoxWidget(
          id: '${widget.data?.type ?? 'unknown'}_play_audio_button_${currentIndex}',
          label: initWord,
          child: TrumpetWidget(
            width: 600.wMin,
            height: 600.wMin,
            playing: isPlay,
            onTap: () => playStemAudio(isPlayFlag: quizModelConfig.stemAudio??true),
          ),
        );
      }

        if ((quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText) &&
            (stemVideo?.hasPlayableSource == true)) {
          return IgnorePointer(
            ignoring: !readStemCompleted,
            child: Container(
              alignment: MediaQuery.of(context).orientation == Orientation.portrait
                  ? Alignment.center
                  : Alignment.topCenter,
              child: Container(
                height: 600.wMin,
                alignment: MediaQuery.of(context).orientation == Orientation.portrait
                    ? Alignment.center
                    : Alignment.topCenter,
                child: TipsVideoWidget(
                  key: ValueKey('alphabet-stem-video-$currentIndex'),
                  posterPath: stemImagePath,
                  videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? "",
                  autoPlayMuted: stemVideo?.isMute ?? false,
                  width: 600.wMin,
                  height: 600.wMin,
                  glossList: gloss,
                  controller: stemVideoController,
                  hideCenterPlayButtonUntilFirstPlay: false,
                  startSeconds: stemVideo?.startSeconds,
                  endSeconds: stemVideo?.endSeconds,
                  lines: stemVideo?.lines,
                  ass: stemVideo?.ass,
                  translateAss: stemVideo?.chineseTranslateAss,
                  onWillPlay: () async {
                    await audioPlayerEx.stop();
                    _setStemPlaying(false);
                  },
                  onPlayingChanged: (playing) {
                    _setStemPlaying(playing);
                  },
                ),
              ),
            ),
          );
        }

      return IgnorePointer(
        ignoring: !readStemCompleted,
        child: Container(
          alignment: MediaQuery.of(context).orientation == Orientation.portrait ? Alignment.center : Alignment.topCenter,
          child: Container(
            height: 600.wMin,
            alignment: MediaQuery.of(context).orientation == Orientation.portrait ? Alignment.center : Alignment.topCenter,
            child: TipsImageWidget(
              path: stemImagePath,
              filePath: stemImageFilePath,
              width: 600.wMin,
              height: 600.wMin,
              showTrumpet: false,
              playing: isPlay,
              glossList: gloss,
              testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${currentIndex}',
              testLabel: initWord,
              onTap: () {
                playStemAudio(isPlayFlag: quizModelConfig.stemAudio??true);
              },
            ),
          ),
        ),
      );
    }

    Widget textWidget(){
      QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
        final bool showStemReplayButton = quizModelConfig.isStemAudioPermitted &&
            ((stemAudio?.trim().isNotEmpty ?? false) || (stemFileAudio?.trim().isNotEmpty ?? false));
        final double actionButtonSize = 64.wMin;
      Widget textWidget = Container();
      int allLength = initWord.length;
      if(!quizModelConfig.isImageText){
        
        textWidget = AutoSizeText(
          showLineWord,
          maxLines: 1,
          minFontSize: 6,
          style: TextStyle(
            fontSize: allLength > 20 ? 48.wMin : 74.wMin, 
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        );
      }else{
        int matchLength = 0;
        for (int i = 0; i < showLineWord.length && i < initWord.length; i++) {
          if (initWord[i] == showLineWord[i]) {
            matchLength++;
          } else {
            break;
          }
        }
        String highlighted = initWord.substring(0, matchLength);
        String after = initWord.substring(matchLength);

        List<TextSpan> textSpans = [];
        if(stemAssList.isNotEmpty) {
          int currentPosition = 0;
          for(int i = 0; i < stemAssList.length; i++){
            String leftSpace = stemAssList[i].leftSpace;
            if(i != 0) textSpans.add(TextSpan(text: leftSpace));

            for(int j = 0; j < stemAssList[i].text.length; j++){
              currentPosition ++;
              textSpans.add(TextSpan(
                text: stemAssList[i].text[j],
                style: TextStyle(
                  color: currentPosition <= matchLength ? quizPlayStyle.cTextBrand : null,
                  backgroundColor: stemAssList[i].isRead ? quizPlayStyle.cTextBrand.withValues(alpha: 0.8) : null,
                ),
              ));
            }
          }
        }else{
          textSpans.add(TextSpan(
            text: highlighted,
            style: TextStyle(color: quizPlayStyle.cTextBrand),
          ));
          textSpans.add(TextSpan(
            text: after,
          ));
        }

        textWidget = AutoSizeText.rich(
          TextSpan(
            children: textSpans,
          ),
          maxLines: 1,
          minFontSize: 6,
          style: TextStyle(
            fontSize: allLength > 20 ? 48.wMin : 74.wMin, 
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        );

        
      }

      return AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isRead ? 1 : 0,
        child: Container(
          alignment: MediaQuery.of(context).orientation == Orientation.portrait ? Alignment.center : Alignment.bottomCenter,
            width: containerSize + paddingSize + (showStemReplayButton ? actionButtonSize + 16.wMin : 0),
          height: 130.wMin,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: containerSize + paddingSize),
                    child: textWidget,
                  ),
                  if (showStemReplayButton) ...[
                    SizedBox(width: 16.wMin),
                    Padding(
                      padding: EdgeInsets.only(top: 3.wMin),
                      child: Align(
                        alignment: Alignment.center,
                        child: PlayIconButton(
                          size: actionButtonSize,
                          playing: isPlay,
                          testId: '${widget.data?.type ?? 'unknown'}_play_audio_button_${currentIndex}',
                          testLabel: initWord,
                          onTap: () => playStemAudio(
                            isPlayFlag: quizModelConfig.isStemAudioPermitted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ),
      );
    }

    Widget bodyWidget(){
      if(MediaQuery.of(context).orientation == Orientation.landscape){
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          
          children: [
              SizedBox(
              width: 600.wMin,
              child: SizedBox(
                height: 600.wMin + 130.wMin,
                child: Semantics(
                  identifier: "quizplay-GRID_CONNECTION-answer",
                  label: initWord,
                  child: IgnorePointer(
                    ignoring: resultState == 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: imageWidget()),
                        if(!quizModelConfig.stemIsText) textWidget(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            wordsWidget(),
          ],
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          Expanded(child: imageWidget()),
          if(!quizModelConfig.stemIsText) textWidget(),
          wordsWidget(),
        ],
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: MediaQuery.of(context).padding,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedOpacity(
            opacity: showSuccessAnimation ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            child: bodyWidget(),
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
}


class _AlphabetWordsConnectionPainter extends CustomPainter {
  final List<Offset> points;
  final double strokeWidth;
  final Color color;

  _AlphabetWordsConnectionPainter(this.points, this.strokeWidth, this.color);

  @override
  void paint(Canvas canvas, Size size) {

    Paint paint = Paint()
      ..color = color.withValues(alpha:0.6) // 使用显眼的颜色
      ..strokeWidth = strokeWidth // 适当增加线条宽度
      ..style = PaintingStyle.fill;

    // 如果 points 中有足够的点，才进行连接绘制
    if (points.isNotEmpty) {
      for (int i = 0; i < points.length - 1; i++) {
        // 在每一对相邻点之间绘制一条线
        canvas.drawLine(points[i], points[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true; // 如果数据不变，不需要重绘
  }
}




class _AlphabetWordsItem extends StatefulWidget {
  final _AlphabetWordsData data; 
  final int selectedIndex;
  final bool readStemCompleted;
  const _AlphabetWordsItem({required this.data, required this.selectedIndex, required this.readStemCompleted});

  @override
  State<_AlphabetWordsItem> createState() => __AlphabetWordsItemState();
}

class __AlphabetWordsItemState extends State<_AlphabetWordsItem> with TickerProviderStateMixin{
  late AnimationController _animationController;
  late Animation _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(duration: const Duration(milliseconds: 700), vsync: this);
    _animation = ColorTween(begin: const Color(0xff00B3F8), end: const Color(0xff0086BA)).animate(_animationController);
    if(widget.data.index == widget.selectedIndex){
      _animationController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AlphabetWordsItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(widget.selectedIndex != oldWidget.selectedIndex){
      if(widget.data.index == widget.selectedIndex){
        if(!_animationController.isForwardOrCompleted){
          _animationController.repeat(reverse: true);
        }
      }else{
        _animationController.reset();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    Color borderColor = Colors.transparent;
    if(widget.data.isSelected){
      borderColor = quizPlayStyle.cTextPrimary.withValues(alpha: 0.16);
    }else if(widget.data.isActivation){
      borderColor = quizPlayStyle.cTextBrand;
    }else if(widget.data.index == widget.selectedIndex && widget.data.isSelected){
      borderColor = quizPlayStyle.cTextPrimary.withValues(alpha:0.39);
    }


    return SizedBox(
      key: widget.data.key,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        scale: widget.data.isActivation && !widget.data.isSelected || widget.data.index == widget.selectedIndex ? 1.05 : 1,
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.zero,
              margin: EdgeInsets.zero,
              child: Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28.wMin),
                      color: QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary,
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16.wMin),
                      color: !widget.readStemCompleted ? QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary : (widget.data.isSelected || widget.data.index == widget.selectedIndex ? _animation.value : QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary),
                      border: Border.all(
                        width: 1, 
                        color: !widget.readStemCompleted ? Colors.transparent : borderColor,
                      ),
                      boxShadow: !widget.readStemCompleted ? [] : [
                        BoxShadow(
                          color: const Color(0xff0072F8).withValues(alpha:widget.data.isActivation || widget.data.isSelected || widget.data.index == widget.selectedIndex ? 0.4 : 0),
                          offset: const Offset(0, 4),
                          blurRadius: 20,
                          spreadRadius: 0,
                        ),
                        BoxShadow(
                          color: const Color(0xff0072F8).withValues(alpha:widget.data.isActivation || widget.data.isSelected || widget.data.index == widget.selectedIndex ? 0.4 : 0),
                          offset: const Offset(0, 1.5),
                          blurRadius: 10,
                          spreadRadius: 0,
                        ),
                        BoxShadow(
                          color: const Color(0xff0072F8).withValues(alpha:widget.data.isActivation || widget.data.isSelected || widget.data.index == widget.selectedIndex ? 0.3 : 0),
                          offset: const Offset(0, 1),
                          blurRadius: 5,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: Container(
                      padding: EdgeInsets.all(10.wMin),
                      alignment: Alignment.center,
                      child: AutoSizeText(
                        widget.data.text,
                        style: TextStyle(
                          fontSize: 60.wMin, 
                          color: widget.data.isPlaying ? quizPlayStyle.cTextBrand : quizPlayStyle.cTextPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AlphabetWordsData{
  String text;
  /// 是否激活
  bool isActivation = false;
  /// 是否已经选中
  bool isSelected = false;
  /// 每个字母的key
  GlobalKey? key;
  /// 下标
  int index;

  /// 是否正在播放当前字母
  bool isPlaying = false;

  String? audio;
  String? audioFile;
  

  _AlphabetWordsData({
    required this.text,
    required this.index,
    this.audio,
    this.audioFile,
    this.key,
  });
}
