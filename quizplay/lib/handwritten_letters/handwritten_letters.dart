import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:ui_essentials/ui_essentials.dart';


import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/config.dart';
import '../utils/svg_path_utils.dart';
import '../utils/utils.dart';
import 'handwritten_letters_fun.dart';
import 'handwritten_letters_painer.dart';
import 'svg_info_data.dart';

class HandwrittenLetters extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 手写字母
  const HandwrittenLetters({super.key, this.listener, this.data});

  @override
  State<HandwrittenLetters> createState() => _HandwrittenLettersState();
}

class _HandwrittenLettersState extends State<HandwrittenLetters> with TickerProviderStateMixin{

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;


  // String stemText = "Lang Wise Q";
  String stemText = "";
  String? stemAudio;
  String? stemFileAudio;
  String stemImg = "";
  QuizModelVideo? stemVideo;
  TipsVideoWidgetController? stemVideoController;
  bool stemIsPlaying = false;
  final List<QuizModelStems> stemsAllData = [];
  int currentStemIndex = -1;

  /// 0=描写 1=无笔画 2=无文本+无笔画
  // int stemType = 0;

  QuizModelConfig quizModelConfig = QuizModelConfig();

  /// 画笔的宽度
  double strokeWidth = 20.wMin;

  /// Test 顶部小字的size
  final Size topMinLetterSize = const Size(50, 30);

  /// 用户绘画可以错误的次数
  final int userDrawErrCount = 3;

  /// 用户当前错误次数 绘画完成一个字母后重置为userDrawErrCount
  int currentErrCount = 0;

  /// 存放字母
  List<_LetterData> letterList = [];

  /// 文字是否准备好
  bool fontIsRead = false;

  /// svg的信息
  SvgInfoData? svgPathData;

  Size mainSize = Size.zero;

  /// svg字母的大小
  Size letterSize = Size.zero;

  /// 用来存储用户的绘制路径
  List<Offset> userPoints = [];  

  /// 当前笔画
  List<Offset> svgCurrentOffsetPaths = [];

  /// 当前执行的字母
  int currentIndex = -1;

  /// 用户当前画的第几个笔画
  int userDrawIndex = 0;

  /// 用户已经完成的线
  List<Path> userCompleteList = [];

  /// 从用户绘画的动画正在执行中
  bool excessiveAnim = false;

  /// 用户绘画不标准 然后透明度过渡消失
  double userDrawOption = 1.0;

  /// 是否开始引导 错误次数用尽之后开始引导
  bool startGuide = false;

  /// 引导的箭头方向
  double guideArrowDirection = 0;

  /// 引导圆形的大小
  double guideCircleSize = 60;

  // 添加一个变量来存储圆形位置
  Offset circleOffset = Offset.zero;
  int _lastPathIndex = 0;

  /// 是否开始绘制 如果开始绘制取消定时器
  Timer? _isStartDrawTimer;

  /// 长时间没绘制 开头的圆开始闪烁
  late AnimationController _isStartDrawController;

  /// 当前字母是否全部完成
  bool currentLetterComplete = false;

  /// 字母画布的key
  GlobalKey canvasGlobalKey = GlobalKey();

  /// 已经完成的字母的key
  GlobalKey bigLetterKey = GlobalKey();

  /// 绘画文字的位置 用作已完成动画
  Offset completeAnimOffset = Offset.zero;
  double completeAnimScale = 1;

  /// 引导圆的箭头相仿
  double currentAngle = 0.0;

  /// 当前字母完成 执行从原来位置到头部小字母位置后 小字母需要一段时间去闪动一下颜色
  bool fontDrawAnimationComplete = false;

  final ScrollController _scrollController = ScrollController();

  /// 滚动开关 完成当前字母 执行成功(撒花)动画时 不能滚动头部小字母
  bool scrollerFlag = true;

  bool isPad = false;

  bool getSvgMinListFlag = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  StreamSubscription<QuizStateType>? stateController;

  /// 画布放大尺寸高度
  double canvasScaleHeight = 100.wMin;
  /// 是否显示缩小后的字母
  bool showSmallLetter = true;
  


  @override
  void initState() {
    super.initState();
    _isStartDrawController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    if(widget.data != null){
      logModel.exerciseId = widget.data?.uid;
      logModel.mode = QuizLogMode.similarity;
      setParamData();
      init();
      logModel.startTime = DateTime.now();
      if(mounted) widget.listener?.onStep?.call(logModel);
    }
  }

  void setParamData(){
    if(widget.data == null) return;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if(stems == null) return;
    quizModelConfig = widget.data?.config??QuizModelConfig();
    for(int i = 0 ; i < stems.length; i++){
      if(stems[i] == null) continue;
      stemsAllData.add(stems[i]!);
    }
  }

  void init(){
    
    if(currentStemIndex >= stemsAllData.length - 1){
      Future.delayed(const Duration(seconds: 1), (){
        logModel.endTime = DateTime.now();
        if(mounted) widget.listener?.onFinish?.call(logModel);
      });
      return;
    }

    currentStemIndex++;
    userCompleteList.clear();
    userDrawIndex = 0;
    currentIndex = -1;
    showSmallLetter = true;
    startGuide = false;
    userDrawIndex = 0;
    currentErrCount = 0;
    scrollerFlag = true;
    currentLetterComplete = false;
    completeAnimOffset = Offset.zero;
    completeAnimScale = 1;
    getSvgMinListFlag = false;
    letterList.clear();
    
    WidgetsBinding.instance.addPostFrameCallback((_) async{
     
      stateListener();
      if(mounted) {
        isPad = MediaQuery.of(context).size.shortestSide >= 600;
        final RenderBox box = context.findRenderObject() as RenderBox;
        final Size size = box.size;
        EdgeInsets padding = MediaQuery.of(context).padding;
        mainSize = Size(size.width - padding.left - padding.right, size.height - padding.bottom - padding.top);

        if(!isPad){
          strokeWidth = 30.wMin;
        }else{
          guideCircleSize = 80;
          strokeWidth = 40.wMin;
        }      

        stemText = stemsAllData[currentStemIndex].text??"";
        // stemText = "d"; //m
        stemAudio = stemsAllData[currentStemIndex].audioUrl;
        stemFileAudio = stemsAllData[currentStemIndex].audioFileUrl;
        stemImg = stemsAllData[currentStemIndex].imageUrl ?? "";
        stemVideo = stemsAllData[currentStemIndex].video;
        unawaited(stemVideoController?.release());
        stemVideoController = quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null;

        await getLetterList();

        if(letterList.isEmpty) {
          if(mounted) widget.listener?.onFinish?.call(logModel);
        }

        nextCurrentIndex();

        await getSvgData();

        initTimerIsStartDraw();

        fontIsRead = true;
        if(mounted) setState(() {});

        logStep.startTime = DateTime.now();

        if((quizModelConfig.stemAudio??true) || quizModelConfig.stemIsVideo){
          Future.delayed(const Duration(milliseconds: 500), (){
            stemIsPlaying = true;
            if(mounted) setState(() {});
            _playCurrentStemMedia(
              onRes: () {
                stemIsPlaying = false;
                if(mounted) setState(() {});
              },
            );
          });
        }
      }
      
    });
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async{
      if (state == QuizStateType.pauseAllState) {
        stemIsPlaying = false;
        if (mounted) setState(() {});
        await stemVideoController?.stopAndReset();
        if(!excessiveAnim && userDrawIndex != -1) audioPlayerEx.stop();
      } 
    });
  }


  @override
  void dispose() {
    unawaited(stemVideoController?.release());
    audioPlayerEx.dispose();
    stateController?.cancel();
    _isStartDrawController.dispose();
    _isStartDrawTimer?.cancel();
    super.dispose();
  }

  Future<void> getSvgData() async{
    
    double minx = min(mainSize.width, mainSize.height);
    if(isPad){
      double sclae = minx / 5 * 0.01;
      svgPathData = await getSvgInfo(currentIndex, sclae);
    }else{
      double sclae = minx / 4 * 0.01;
      svgPathData = await getSvgInfo(currentIndex, sclae);
    }

    if(svgPathData != null){
      for(int i = 0; i < svgPathData!.offsetPaths!.length; i++){
        svgPathData!.offsetPaths![i] = svgPathData!.offsetPaths![i].map((e) => e + Offset(0, canvasScaleHeight / 2)).toList(); // 位置上移动50 为了放大化画布
      }
    }

    letterSize = Size((svgPathData?.width??0), (svgPathData?.height??0) + canvasScaleHeight); // 高度增加100 为了放大化画布

    setSvgCurrentOffsetPaths();
    if(mounted)setState(() {});
  }

  Future<SvgInfoData?> getSvgInfo(int index, double scale) async{
    String name = stemText[index];
    if(name != name.toUpperCase()){//小写
      name = "${name.toLowerCase()}_min";
    }
    SvgInfoData? svg = await SvgPathUtils.getSvgPaths('packages/quiz_play/assets/letter_svg/$name.svg', scale: scale);

    return svg;
  }

  void setSvgCurrentOffsetPaths(){
    if(svgPathData == null) return;
    if(svgPathData?.offsetPaths == null) return;
    if(userDrawIndex == -1) return;
    if(svgPathData!.offsetPaths![userDrawIndex].length < 3){
      svgCurrentOffsetPaths.clear();
      for(int i = 0; i < 5; i++){
        svgCurrentOffsetPaths.add((svgPathData!.offsetPaths![userDrawIndex]).last);
      }
    }else{
      svgCurrentOffsetPaths = svgPathData!.offsetPaths![userDrawIndex];
    }
  }

  void initTimerIsStartDraw(){
    if(!mounted) return;
    _isStartDrawController.reset();
    _isStartDrawTimer?.cancel();
    _isStartDrawTimer = Timer.periodic(const Duration(seconds: 6), (t){
      if(!_isStartDrawController.isAnimating){
        _isStartDrawController.repeat(reverse: true);
      }else{
        _isStartDrawController.reset();
      }
    });
  }

  /// 获取字母数组
  Future<void> getLetterList() async{
    if(getSvgMinListFlag) return;
    getSvgMinListFlag = true;
    letterList.clear();
    
    for(int i = 0; i < stemText.length; i++){
      QuizLettersModel? letterAudio;
      if(mounted) {
        letterAudio = QuizLettersUtils.getLetter(context, stemText[i]);
      }
      
      double sclae = 0.15;
      if(isPad) sclae = 0.2;
      SvgInfoData? svg;
      double w = 0;
      double h = 0;
      if(stemText[i] != ' '){
        svg = await getSvgInfo(i, sclae * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple);
        w = svg?.width??0;
        h = svg?.height??0;
      }else{
        w = 10;
      }
      // if(svg == null) {
      //   letterList.clear();
      //   return;
      // }

      letterList.add(_LetterData(
        text: stemText[i],
        key: GlobalKey(),
        paths: svg?.paths?.map((e) => e.path).toList(),
        w: w,
        h: h,
        audio: letterAudio?.audioUrl,
        audioFile: letterAudio?.audioFileUrl,
      ));
    }
    if(mounted)setState(() {});
  }

  void _onPanStart(DragStartDetails details){
    _isStartDrawTimer?.cancel();
    _isStartDrawController.reset();

    if(excessiveAnim) return;
    if(userDrawIndex == -1) return;
    if(currentErrCount >= userDrawErrCount) return;//表示错误次数用尽
  }


  /// 用户绘画
  void _onPanUpdate(Offset localPosition){
    if(excessiveAnim) return;
    if(userDrawIndex == -1) return;
    if(currentErrCount >= userDrawErrCount) return;//表示错误次数用尽
    // 防止超出边界 减去strokeWidth=svg画笔的宽度 防止画笔因为宽度超出画布
    double boundedX = localPosition.dx.clamp(strokeWidth / 2, letterSize.width - strokeWidth / 2);
    double boundedY = localPosition.dy.clamp(strokeWidth / 2, letterSize.height - strokeWidth / 2);
    // 使用 boundedX 和 boundedY 来限制绘制坐标
    userPoints.add(Offset(boundedX, boundedY));
    if(mounted)setState(() {});
  }

  /// 绘画停止
  void _onPanEnd(){
    initTimerIsStartDraw();
    if(excessiveAnim) return;
    if(userDrawIndex == -1) return;
    if(currentErrCount >= userDrawErrCount) return;//表示错误次数用尽
    
    
    double res = HandwrittenLettersFun.calculateSimilarity(userPoints, svgCurrentOffsetPaths);

    if(res > 60){ // 相似度高
      highSimilarity(res);
    }else{

      logStep.endTime = DateTime.now();
      logStep.mode = QuizLogMode.similarity;
      logStep.trigger = QuizLogTrigger.swipe;
      logStep.details = QuizLogStepDetails(
        target: letterList[currentIndex].text,
        similarity: res,
      );
      logModel.steps.add(logStep.copyWith());
      if(mounted) widget.listener?.onStep?.call(logModel);

      errorCount ++;
      widget.listener?.onErrorCount?.call(errorCount);

      notStandard();
    }
  }

  /// 不标准的线的处理
  Future<void> notStandard() async{
    currentErrCount ++;
    HandwrittenLettersFun.animToDisappear(
      this,
      onUpdate: (p0) {
        userDrawOption = p0;
        if(mounted)setState(() {});
      },
      onCompleted: () {
        AssetAudioUtils.playErr();
        userPoints.clear();
        userDrawOption = 1;
        if(mounted) setState(() {});
        if(currentErrCount >= userDrawErrCount){
          // 这里开始引导用户绘画
          guideProcessing();
        }
      },
    );
  }

  /// 相似度高的处理
  Future<void> highSimilarity(double similarity) async{
    if(svgPathData == null) return;
    if(svgPathData!.offsetPaths == null) return;
    excessiveAnim = true;
    List<Offset> userOffsets = userPoints.toList();

    userCompleteList.add(HandwrittenLettersFun.offsetToPath(userOffsets));
    userPoints.clear();
    if(mounted) {
      setState(() {});
      HandwrittenLettersFun.animToStandard(
        userOffsets, 
        svgCurrentOffsetPaths,
        this,
        onUpdate: (p0) {
          userCompleteList[userDrawIndex] = p0;
          if(mounted) setState(() {});
        },
        onCompleted: () async{
          if(userDrawIndex + 1 >= (svgPathData?.paths??[]).length){// 说明已经完成最后一笔
            userDrawIndex = -1;
            currentLetterAllComplete(similarity);
          }else{
            userDrawIndex ++;
            setSvgCurrentOffsetPaths();
          }
          excessiveAnim = false;
          if(mounted) setState(() {});
        },
      );
    }
  }


  /// 开始引导处理
  Future<void> guideProcessing() async{
    if(svgPathData?.offsetPaths == null) return;
    _isStartDrawController.reset();
    _isStartDrawTimer?.cancel();
    
    if(userDrawIndex >= (svgPathData?.paths??[]).length) {
      startGuide = false;
      if(mounted) setState(() {});
      return;
    }
    startGuide = true;
    if(svgCurrentOffsetPaths.length < 2) {
      circleOffset = svgCurrentOffsetPaths.last;
      if(mounted) setState(() {});
      return;
    }
    Offset start = svgCurrentOffsetPaths[0];
    Offset end = svgCurrentOffsetPaths[1];
    userPoints.addAll([start, end]);
    circleOffset = end;
    if(mounted) setState(() {});
  }

  
  void _guideOnStart(DragStartDetails details){
    _isStartDrawTimer?.cancel();
    _isStartDrawController.reset();
    // 如果长度太短 就把全部路径加进去
    double currentSize = HandwrittenLettersFun.calculatePathLength(svgCurrentOffsetPaths);
    if(currentSize < 5 && svgCurrentOffsetPaths.isNotEmpty){
      userPoints.addAll(svgCurrentOffsetPaths);
      if(mounted)setState(() {});
      _guideOnPanEnd();
    }

  }

  ///引导圆拖动 严格根据paths路线走
  void _guideOnPanUpdate(DragUpdateDetails details) {
    if (userDrawIndex == -1) return;

    final RenderBox? renderBox = canvasGlobalKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    // 将手指的全局位置转换为相对于GestureDetector的本地位置
    Offset fingerPosition = renderBox.globalToLocal(details.globalPosition);
    
    // 现在fingerPosition和circleOffset在同一个坐标系统中了
    double fingerDistance = (fingerPosition - circleOffset).distance;
    
    // 如果距离太远就不移动（可以调整这个阈值）
    if (fingerDistance > 80) return;
    
    // 计算期望的新位置
    Offset newCircleOffset;
    if(details.delta == Offset.zero){// delta在安卓中手指移动过慢会返0
      newCircleOffset = circleOffset + details.delta;
    }else{
      newCircleOffset = fingerPosition;
    }
    
    // 找到路径上最近的点作为实际位置
    double minDistance = double.infinity;
    int nearestIndex = _lastPathIndex;
    Offset nearestPoint = circleOffset;
    
    // 向前查找最近点
    for (int i = _lastPathIndex; i < svgCurrentOffsetPaths.length; i++) {
      double distance = (svgCurrentOffsetPaths[i] - newCircleOffset).distance;
      if (distance < minDistance) {
        minDistance = distance;
        nearestIndex = i;
        nearestPoint = svgCurrentOffsetPaths[i];
      }
      
      // 如果距离开始增加，就停止查找
      if (i > _lastPathIndex && distance > minDistance) {
        break;
      }
    }
    
    // 更新圆形位置为路径上的点
    circleOffset = nearestPoint;
    
    // 如果找到了更前面的点，更新路径
    if (nearestIndex > _lastPathIndex) {
      // 添加从当前位置到找到的位置之间的所有点
      for (int i = _lastPathIndex + 1; i <= nearestIndex; i++) {
        try {
          if(svgCurrentOffsetPaths.length > i + 1){
            userPoints.add(svgCurrentOffsetPaths[i + 1]);
          }
          
        } finally{}
      }
      _lastPathIndex = nearestIndex;
    }
    if(mounted) setState(() {});
    _guideOnPanEnd();
  }

  void _guideOnPanEnd(){
    if(svgPathData == null) return;
    if(userDrawIndex == -1) return;

    if(_lastPathIndex > svgCurrentOffsetPaths.length - 10){
      _lastPathIndex = 0;
      userCompleteList.add(HandwrittenLettersFun.offsetToPath(svgCurrentOffsetPaths));
      userPoints.clear();
      if(userDrawIndex + 1 >= (svgPathData?.paths??[]).length){// 说明已经完成最后一笔
        userDrawIndex = -1;
        startGuide = false;
        currentLetterAllComplete(100);
        if(mounted) setState(() {});
      }else{
        userDrawIndex ++;
        setSvgCurrentOffsetPaths();
        guideProcessing();
        
        if(mounted) setState(() {});
      }
      if(mounted) setState(() {});
    }
    
  }

  /// 跳过空格
  void nextCurrentIndex(){
    currentIndex ++;
    if(currentIndex < letterList.length){
      if(letterList[currentIndex].text == ' ' || letterList[currentIndex].paths == null){
        nextCurrentIndex();
      }else{
        _scrollToItem();
      }
      
    }
  }

  // 控制滚动，将超出屏幕的 letterList[currentIndex] 移动到屏幕内
  void _scrollToItem() {
    double cuW = 0;
    double allW = 0;
    for (int i = 0; i < letterList.length; i++) {
      if(currentIndex > i){
        cuW += letterList[i].w;
      }
      allW += letterList[i].w;
      
    }
    if(allW < min(mainSize.width, mainSize.height) - 20) return;
    double screenWidth = min(mainSize.width, mainSize.height) - 20;
    double itemWidth = letterList[currentIndex].w;
    double targetOffset = cuW - (screenWidth) / 2 + itemWidth;
    if (targetOffset < 0) targetOffset = 0;
    if(_scrollController.position.maxScrollExtent < targetOffset){
      targetOffset = _scrollController.position.maxScrollExtent;
    }
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
    );
  }

  void playNetAudio(String? fileAudio, String? audio, {bool isPlay = true, void Function()? onRes}){
    if(!mounted) return;
    if(QuizPlayConfig.of(context).isDemo){
      onRes?.call();
      return;
    }
    if(!isPlay) {
      onRes?.call();
      return;
    }

    audioPlayerEx.playFileOrNetSync(
      playbackRate: QuizPlayConfig.of(context).playSpeed,
      url: audio,
      filePath: fileAudio,
    ).then((_){
      onRes?.call();
    }).catchError((e){
      onRes?.call();
    });
  }

  Future<void> _playCurrentStemMedia({void Function()? onRes}) async{
    if(!mounted) return;
    if(QuizPlayConfig.of(context).isDemo){
      onRes?.call();
      return;
    }
    if(quizModelConfig.stemIsVideo){
      await audioPlayerEx.stop();
      try {
        await stemVideoController?.playOnce();
      } finally {
        onRes?.call();
      }
      return;
    }
    playNetAudio(
      stemFileAudio,
      stemAudio,
      isPlay: quizModelConfig.stemAudio??true,
      onRes: onRes,
    );
  }


  /// 当前字母的笔画全部完成
  Future<void> currentLetterAllComplete(double similarity) async{
    if(!scrollerFlag) return;
    scrollerFlag = false;
    stemIsPlaying = false;
    if(mounted) setState(() {});

    logStep.endTime = DateTime.now();
    logStep.mode = QuizLogMode.similarity;
    logStep.trigger = QuizLogTrigger.swipe;
    logStep.details = QuizLogStepDetails(
      target: letterList[currentIndex].text,
      similarity: similarity,
    );
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);

    audioPlayerEx.playFileOrNet(
      playbackRate: QuizPlayConfig.of(context).playSpeed,
      url: letterList[currentIndex].audio,
      filePath: letterList[currentIndex].audioFile,
    ).catchError((_){});

    _scrollToItem();
    _isStartDrawTimer?.cancel();

    currentLetterComplete = true;
    if(mounted) setState(() {});

    _LetterData itemData = letterList[currentIndex];
    if(itemData.key == null) {
      return;
    }
    if(itemData.key!.currentContext == null || bigLetterKey.currentContext == null){
      return;
    }

    RenderBox itemRenderBox = itemData.key!.currentContext!.findRenderObject() as RenderBox;
    RenderBox bigLetteRenderBox = bigLetterKey.currentContext!.findRenderObject() as RenderBox;

    Offset positionItem = itemRenderBox.localToGlobal(Offset.zero);
    Offset bigOffset = bigLetteRenderBox.localToGlobal(Offset.zero);
    Offset offset = positionItem - bigOffset;
    Size itemSize = itemRenderBox.size;
    offset = Offset(offset.dx + itemSize.width / 2, offset.dy + itemSize.height / 2);
    Size bigSize = Size(bigLetteRenderBox.size.width, bigLetteRenderBox.size.height + canvasScaleHeight);

    // 计算宽度的缩放比例
    double scaleX = itemSize.width / bigSize.width;
    // 计算高度的缩放比例
    double scaleY = itemSize.height / bigSize.height;
    double scale = min(scaleX, scaleY);

    HandwrittenLettersFun.animToComplete(
      completeAnimOffset, 
      offset,
      this,
      onUpdate: (p0, p1) {
        completeAnimOffset = p0;
        completeAnimScale = 1 - (1 - scale) * p1;
        if(mounted) setState(() {});
      },
      onCompleted: () {
        allComplete();
      },
        );
    
    
  }

  void allComplete(){
    showSmallLetter = false;
    fontDrawAnimationComplete = true;
    letterList[currentIndex].hide = false;
    if(mounted) setState(() {});
    Future.delayed(const Duration(milliseconds: 200), (){
      fontDrawAnimationComplete = false;
      
      if(mounted) setState(() {});
      nextCurrentIndex();
      if(currentIndex >= stemText.length){
        stemIsPlaying = true;
        if(mounted) setState(() {});
        _playCurrentStemMedia(
          onRes: () {
            stemIsPlaying = false;  
            if(mounted) setState(() {});
            init();
          },
        );
        
        return;
      }
      startGuide = false;
      userDrawIndex = 0;
      currentErrCount = 0;
      userCompleteList.clear();
      if(mounted) setState(() {});
      
      getSvgData().then((_){
        scrollerFlag = true;
        currentLetterComplete = false;
        completeAnimOffset = Offset.zero;
        completeAnimScale = 1;

        logStep.startTime = DateTime.now();
        showSmallLetter = true;
        
        initTimerIsStartDraw();
        if(mounted) setState(() {});
      });
      
    });
  }
  

  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;

    Widget artboardWidget(){

      double cDx = 0;
      double cDy = 0;
      if(userDrawIndex != -1 && svgCurrentOffsetPaths.isNotEmpty){
        int pIndex = 0;
        if(svgCurrentOffsetPaths.length > 5) pIndex = 4;
        Offset firstData = svgCurrentOffsetPaths[pIndex];
        cDx = (firstData.dx - (strokeWidth) / 2);
        cDy = (firstData.dy - (strokeWidth) / 2);
      }

      return AnimatedOpacity(
        opacity: fontIsRead ? 1 : 0,
        duration: const Duration(milliseconds: 500),
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(//背景四线格
              size: Size(min(mainSize.width, mainSize.height), letterSize.height - canvasScaleHeight),
              painter: ThreeLineGridPainter(QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.3)),
            ),
            AnimatedContainer(
              key: canvasGlobalKey,
              duration: const Duration(milliseconds: 200),
              width: letterSize.width,
              height: letterSize.height,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                // color: Colors.yellow.withValues(alpha: 0.1),
                // border: Border.all(width: 1, color: Colors.green),
                borderRadius: BorderRadius.circular(10.wMin),
              ),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: canvasScaleHeight),
                    child: AnimatedOpacity(
                      duration: Duration(milliseconds: currentLetterComplete ? 0 : 500),
                      opacity: currentLetterComplete ? 0 : 0.3,
                      child: CustomPaint(// 原始字母
                        size: letterSize,
                        painter: SvgPathsPainter((svgPathData?.paths??[]), letterSize, strokeWidth, color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary),
                      ),
                    ),
                  ),
                  Visibility(//完成当前字母后
                    visible: currentLetterComplete && !fontDrawAnimationComplete && showSmallLetter,
                    maintainState: true,
                    maintainAnimation: true,
                    child: Transform.translate(
                      offset: completeAnimOffset,
                      child: Transform.scale(
                        scale: completeAnimScale,
                          child: CustomPaint(
                          key: bigLetterKey,
                          size: letterSize,
                          painter: SvgPathsPainter((svgPathData?.paths??[]), letterSize, strokeWidth, color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary),
                        ),
                      ),
                    ),
                  ),

                  // 已经完成的线
                  Stack(
                    children: List.generate(userCompleteList.length, (index){
                      return Visibility(
                        visible: !currentLetterComplete,
                        child: Opacity(
                          opacity: index == userDrawIndex ? 1 : (userDrawOption == 0 ? 1 - userDrawOption : 1),
                          child: CustomPaint(
                            size: letterSize,
                            painter: UserHandwritingCompletePainter([userCompleteList[index]], strokeWidth, color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary),
                          ),
                        ),
                      );
                    }),
                  ),

                  // 引导线
                  Container(
                    margin: EdgeInsets.only(top: canvasScaleHeight),
                    child: AnimatedOpacity(
                      duration: Duration(milliseconds: excessiveAnim || currentLetterComplete ? 0 : 500),
                      opacity: excessiveAnim || currentLetterComplete ? 0 : 1,
                      child: CustomPaint(
                        painter: SvgGuideDashedLinePainter(
                          (svgPathData?.paths??[]).isEmpty || userDrawIndex == -1 ? null : (svgPathData?.paths??[])[userDrawIndex], 
                          letterSize,
                          strokeWidth,
                        ),
                      ),
                    ),
                  ),
                  /// 引导线的圆
                  Positioned(
                    left: cDx,
                    top: cDy,
                    child: AnimatedOpacity(
                      duration: Duration(milliseconds: excessiveAnim || userDrawIndex == -1 || currentLetterComplete ? 0 : 500),
                      opacity: excessiveAnim || userDrawIndex == -1 || currentLetterComplete ? 0 : 1,
                      child: AnimatedBuilder(
                        animation: _isStartDrawController,
                        builder: (context, child) {
                          double scaleValue = 1 + (_isStartDrawController.value * 0.5);
                          return Transform.scale(
                            scale: scaleValue,
                            child: Container(
                              width: strokeWidth,
                              height: strokeWidth,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.blue,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                      
                  // 用户绘画
                  TestBoxWidget(
                    id: '${widget.data?.type ?? 'unknown'}_draw_canvas_${0}',
                    label: '书写区域',
                    child: GestureDetector(
                      onPanStart: _onPanStart,
                      onPanUpdate: (d) => _onPanUpdate(d.localPosition),
                      onPanEnd: (d) => _onPanEnd(),
                      onTapUp: (details) {
                        _onPanUpdate(details.localPosition);
                        if(userPoints.isNotEmpty){
                          if(userPoints.length < 3){
                            userPoints.add(userPoints.last);
                          }
                        }
                        _onPanEnd();
                      },
                      child: Container(
                        width: letterSize.width,
                        height: letterSize.height,
                        alignment: Alignment.topCenter,
                        child: Opacity(
                          opacity: userDrawOption,
                          child: CustomPaint(
                            size: letterSize,
                            painter: UserHandwritingPainter(
                              userPoints,
                              strokeWidth,
                              color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  /// 引导圆形箭头
                  Visibility(
                    visible: startGuide,
                    child: Positioned(
                      left: circleOffset.dx - guideCircleSize / 2,
                      top: circleOffset.dy - guideCircleSize / 2,
                      child: TestBoxWidget(
                        id: '${widget.data?.type ?? 'unknown'}_draw_canvas_${1}',
                        label: '书写区域',
                        child: GestureDetector(
                          onPanStart: (details) => _guideOnStart(details),
                          // onPanEnd: (details) => _guideOnPanEnd(),
                          onPanUpdate: _guideOnPanUpdate,
                          child: Container(
                            width: guideCircleSize,
                            height: guideCircleSize,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.blue,
                            ),
                            alignment: Alignment.center,
                            child: Builder(
                              builder: (context) {
                                double currentSize = HandwrittenLettersFun.calculatePathLength(svgCurrentOffsetPaths);
                                if(currentSize < 5){
                                  return Container(
                                    width: guideCircleSize / 3,
                                    height: guideCircleSize / 3,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                    ),
                                  );
                                }

                                double lerpDouble(double a, double b, double t) {
                                  return a + (b - a) * t;
                                }

                                Offset start = Offset.zero;
                                Offset end = Offset.zero;
                                if (userPoints.length >= 2) {
                                  start = userPoints[userPoints.length - 2];
                                  end = userPoints.last;
                                }

                                double distance = (end - start).distance;
                                double distanceThreshold = 0.001; // 较小的距离阈值
                                if (distance > distanceThreshold) {
                                  double angle = atan2(end.dy - start.dy, end.dx - start.dx);
                                  double adjustedAngle = angle - pi / 2;

                                  // 使用角度差阈值来判断是否更新
                                  double angleDifference = (adjustedAngle - currentAngle).abs();
                                  double angleDifferenceThreshold = 0.001; // 较小的角度变化阈值
                                  if (angleDifference > angleDifferenceThreshold) {
                                    currentAngle = adjustedAngle;
                                  }

                                  double lerpedAngle = lerpDouble(currentAngle, adjustedAngle, 0.1); // 增大平滑系数

                                  return Transform.rotate(
                                    angle: lerpedAngle,
                                    child: Icon(Icons.arrow_downward, color: QuizPlayConfig.of(context).quizPlayStyle.cInverseTextLight, size: guideCircleSize / 2),
                                  );
                                } else {
                                  // 如果距离太小，保持当前角度不变
                                  return Transform.rotate(
                                    angle: currentAngle,
                                    child: Icon(Icons.arrow_downward, color: QuizPlayConfig.of(context).quizPlayStyle.cInverseTextLight, size: guideCircleSize / 2),
                                  );
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                ],
              ),
            ),

          ],
        ),
      );
    }

    /// 标题字母
    Widget strWidget(){

      return AnimatedOpacity(
        opacity: fontIsRead ? 1 : 0,
        duration: const Duration(milliseconds: 500),
        child: Container(
          alignment: Alignment.center,
          // height: 310.wMin,
          // color: Colors.transparent.withValues(alpha: 0.1),
          width: mainSize.width == 0 ? null : min(mainSize.width, mainSize.height),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Visibility(
                visible: (quizModelConfig.stemAudio??true) && !quizModelConfig.stemIsVideo,
                child: Container(
                  margin: EdgeInsets.only(bottom: 20.wMin),
                  child: PlayIconButton(
                    playing: stemIsPlaying,
                    size: 60.wMin,
                    testId: '${widget.data?.type ?? 'unknown'}_handwriting_action_button',
                    testLabel: stemText,
                    onTap: (){
                      if((quizModelConfig.stemAudio??true) || quizModelConfig.stemIsVideo){
                        if(!mounted) return;
                        stemIsPlaying = true;
                        if(mounted) setState(() {});
                        _playCurrentStemMedia(onRes: (){
                          stemIsPlaying = false;
                          if(mounted) setState(() {});
                        });
                      }
                    },
                  ),
                ),
              ),
              Visibility(
                visible: quizModelConfig.stemIsVideo,
                child: Container(
                  margin: EdgeInsets.only(bottom: 20.wMin),
                  child: TipsVideoWidget(
                    posterPath: stemImg,
                    videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? "",
                    autoPlayMuted: stemVideo?.isMute ?? false,
                    width: 260.wMin,
                    height: 260.wMin,
                    controller: stemVideoController,
                    startSeconds: stemVideo?.startSeconds,
                    endSeconds: stemVideo?.endSeconds,
                    lines: stemVideo?.lines,
                    ass: stemVideo?.ass,
                    translateAss: stemVideo?.chineseTranslateAss,
                    onWillPlay: () async{
                      await audioPlayerEx.stop();
                    },
                    onPlayingChanged: (playing) {
                      stemIsPlaying = playing;
                      if(mounted) setState(() {});
                    },
                  ),
                ),
              ),
              CustomPaint(
                painter: ThreeLineGridPainter(QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.3)),
                child: ScrollConfiguration(
                  behavior: const ScrollBehavior(),
                  child: SingleChildScrollView(
                    physics: !scrollerFlag ? const NeverScrollableScrollPhysics() : const ClampingScrollPhysics(),
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(letterList.length, (index){
                        if(letterList[index].text == " ") return SizedBox(width: letterList[index].w);
                        return Opacity(
                          opacity: letterList[index].hide ? 0 : 1,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: -2,
                                top: -2,
                                width: letterList[index].w + 4,
                                height: letterList[index].h + 4,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10.wMin),
                                    color: currentIndex == index ? QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.0),
                                  ),
                                ),
                              ),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: TweenAnimationBuilder(
                                  duration: const Duration(milliseconds: 200),
                                  tween: ColorTween(
                                    begin: fontDrawAnimationComplete && index == currentIndex ? QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary : Colors.green,
                                    end: fontDrawAnimationComplete && index == currentIndex ? Colors.green : QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                  ),
                                  builder: (context, value, child) {
                                    return CustomPaint(
                                      key: letterList[index].key,
                                      size: Size(
                                        letterList[index].w, 
                                        letterList[index].h,
                                      ),
                                      painter: UserHandwritingCompletePainter(
                                        letterList[index].paths, 
                                        4,
                                        color: value??QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                                      ),
                                    );
                                  },
                                ),
                                          
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget bodyWidget(){
      if(MediaQuery.of(context).orientation == Orientation.landscape && !isPad){
        return Row(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Expanded(child: strWidget()),
            artboardWidget(),
          ],
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          SizedBox(height: 30.wMin),
          strWidget(),
          Expanded(
            child: Center(
              child: artboardWidget(),
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: MediaQuery.of(context).padding,
      child: bodyWidget(),
    );
  }
}


class _LetterData{
  String text;
  GlobalKey? key;
  bool isComplete = false;
  List<Path>? paths;
  double w;
  double h;
  bool hide = false;

  String? audio;
  String? audioFile;

  _LetterData({
    required this.text,
    this.key,
    this.paths,
    this.w = 0,
    this.h = 0,
    this.audio,
    this.audioFile,
  });

}
