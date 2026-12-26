import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/utils/animation_utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/custom_painter/gradient_border_painter.dart';
import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/asset_audio_utils.dart';
import '../utils/config.dart';
import '../utils/singleton_play_file_or_net.dart';
import '../utils/utils.dart';

class TSpellBallDrag extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 拖动小球 拼写单词或句子
  /// ```
  ///   Text  Text
  ///     Text
  ///       Text
  /// 
  /// -------------------
  /// |   _ _ _ _ _     |
  /// -------------------
  /// ```
  const TSpellBallDrag({super.key, this.data, this.listener});

  @override
  State<TSpellBallDrag> createState() => _TSpellBallDragState();
}

class _TSpellBallDragState extends State<TSpellBallDrag> with TickerProviderStateMixin{

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;
  
  String stemImagePath = "";
  String stemImageFilePath = "";
  String word = ""; // 初始化的单词
  String? stemAudio;
  String? stemFileAudio;
  bool isStemPlaying = false;
  QuizModelConfig quizModelConfig = QuizModelConfig();
  final List<String> wordList = [];
  final List<String> wordAudioList = [];
  final List<String> wordAudioFileList = [];
  final List<QuizModelStems> stemsAllData = [];
  int currentIndex = -1;

  final List<_TSpellBallDragBallData> balls = [];
  final List<String> collectedWords = [];
  final Random random = Random();

  /// 每个球的大小
  List<Size> ballSizeList = [];

  /// 底部框的高度
  double bottomBoxHeigh = 120.wMin;

  final GlobalKey bottomBoxKey = GlobalKey();

  /// 此widget的大小
  Size _mainSize = Size.zero;

  /// 球的容器大小/
  double containerWidth = 0;
  double containerHeight = 0;

  /// 图片区域的大小
  double imageContainerWidth = 0;
  double imageContainerHeight = 0;

  bool isRead = false;

  /// 当前选择是否错误 0错误 1正确
  int currentErrStatus = -1;

  /// 动画正在执行中 不能进行点击
  bool animatedFlag = true;

  bool isPad = false;

  bool showSuccessAnimation = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  StreamSubscription<QuizStateType>? stateController;


  @override
  void initState() {
    super.initState();
    if(widget.data != null){
      logModel.exerciseId = widget.data?.uid;
      setParamData();
      setLocalData();
    }
  }

  void setParamData(){
    if(widget.data == null) return;
    List<QuizModelStems?>? stems = widget.data?.stems;
    
    if(stems == null) return;
    quizModelConfig = widget.data?.config??QuizModelConfig();
    // quizModelConfig.stemDisplay = "IMAGE";
    // quizModelConfig.stemAudio = true;
    // quizModelConfig.optionDisplay = "AUDIO";
    for(int i = 0 ; i < stems.length; i++){
      if(stems[i] == null) continue;
      stemsAllData.add(stems[i]!);
    }
  }

  void setLocalData(){
    currentIndex ++;
    if(currentIndex >= stemsAllData.length) {
      logModel.endTime = DateTime.now();
      if(mounted) widget.listener?.onFinish?.call(logModel);
      return;
    }
    showSuccessAnimation = false;
    wordList.clear();
    wordAudioList.clear();
    wordAudioFileList.clear();
    collectedWords.clear();
    if(mounted) setState(() {});
    QuizModelStems current = stemsAllData[currentIndex];
    word = current.text??"";
    stemImagePath = current.imageUrl??"";
    stemImageFilePath = current.imageFileUrl??"";
    stemAudio = current.audioUrl;
    stemFileAudio = current.audioFileUrl;

    List<QuizModelOptions?> options = widget.data?.options??[];
    for(QuizModelOptions? item in options){
      if(item == null) continue;
      wordList.add(item.text??"");
      wordAudioList.add(item.audioUrl??"");
      wordAudioFileList.add(item.audioFileUrl??"");
    }

   
    for(int i = 0; i < word.length; i++){
      collectedWords.add("_");
    }
    init();
  }


  void init(){
    isRead = false;
    if(mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) async{
      stateListener();
      isPad = MediaQuery.of(context).size.shortestSide >= 600;

      ballSizeList.clear();
      for(int i = 0; i < wordList.length; i++){
        if(quizModelConfig.optionIsAudio){
          ballSizeList.add(Size(92.wMin, 92.wMin));
        }else{
          Size item = getLetterWidth(wordList[i]);
          item = Size(item.width + 20, item.height + 20);
          ballSizeList.add(item);
        }
      }

      final RenderBox box = context.findRenderObject() as RenderBox;
      final Size size = box.size;
      EdgeInsets padding = MediaQuery.of(context).padding;
      _mainSize = Size(size.width - padding.left - padding.right, size.height - padding.bottom - padding.top);

      
      if(MediaQuery.of(context).orientation == Orientation.landscape){
        containerWidth = _mainSize.width / 1.9;
        if(isPad){
          containerHeight = _mainSize.height / 1.5;
        }else{
          containerHeight = _mainSize.height;
        }
        imageContainerWidth = _mainSize.width / 2.2;
        imageContainerHeight = _mainSize.height;
      }else{
        containerWidth = _mainSize.width;
        containerHeight = _mainSize.height / 2 - 10.wMin;
        imageContainerWidth = containerWidth;
        imageContainerHeight = containerHeight;
        
      }

      _initializeBalls();
      if(mounted) setState(() {});
      await Future.delayed(const Duration(milliseconds: 500));
      isRead = true;
      animatedFlag = false;
      if(mounted) setState(() {});

      logModel.startTime = DateTime.now();
      if(mounted) widget.listener?.onStep?.call(logModel);
      logStep.startTime = DateTime.now();

      Future.delayed(const Duration(milliseconds: 1), (){
        playStemAudio(isPlayFlag: quizModelConfig.stemAudio??true);
      });
    });
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) {
      if (state == QuizStateType.pauseAllState) {
        isStemPlaying = false;
        if (mounted) setState(() {});
        audioPlayerEx.stop();
      } 
    });
  }

  void playStemAudio({bool isPlayFlag = false, void Function()? onRes}){
    if(QuizPlayConfig.of(context).isDemo){
      onRes?.call();
      return;
    }
    if(!isPlayFlag) {
      onRes?.call();
      return;
    }
    if(!mounted) {
      onRes?.call();
      return;
    }
    isStemPlaying = true;
    if(mounted) setState(() {});

    audioPlayerEx.playFileOrNetSync(
      url: stemAudio,
      filePath: stemFileAudio,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_){
      isStemPlaying = false;
      if(mounted) setState(() {});
      onRes?.call();
    }).catchError((e){
      isStemPlaying = false;
      if(mounted) setState(() {});
      onRes?.call();
    });
  }


  Size getLetterWidth(String letter) {
    // if(stemType == 2 || stemType == 3){
    //   return Size(100.wMin, 100.wMin);
    // }
    final textSpan = TextSpan(
      text: letter, 
      style: TextStyle(
        fontSize: 90.wMin,
        fontWeight: FontWeight.w600,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();
    return textPainter.size;
  }

  @override
  void dispose() {
    stateController?.cancel();
    audioPlayerEx.dispose();
    super.dispose();
  }

  void _initializeBalls() {
    balls.clear();
    
    for (int i = 0; i < wordList.length; i++) {
      if(collectedWords.contains(wordList[i])) continue;
      Offset position;
      bool overlapping;

      int numberOfAttempts = 100;

      // 确保球不会超出边界且不重叠
      do {
        numberOfAttempts -- ;
        overlapping = false;
        position = Offset(
          random.nextDouble() * (containerWidth - ballSizeList[i].width),
          random.nextDouble() * (containerHeight - ballSizeList[i].height - bottomBoxHeigh), // 留出底部框的空间
        );
        for (var ball in balls) {
          double wh = max(ballSizeList[i].height, ballSizeList[i].width);
          if ((position - ball.position).distance < wh) {
            overlapping = true;
            break;
          }
        }
        
      } while (overlapping && numberOfAttempts > 0);

      balls.add(_TSpellBallDragBallData(
        id: i,
        letter: wordList[i],
        audio: wordAudioList[i],
        audioFile: wordAudioFileList[i],
        position: position,
        startPosition: position,
        w: ballSizeList[i].width,
        h: ballSizeList[i].height,
        rotate: (Random().nextDouble() * 0.6) - 0.2,
        controller: AnimationController(vsync: this, duration: const Duration(milliseconds: 300)),
      ));
    }
  }

  Future<void> _onTap(_TSpellBallDragBallData ball) async{
    await Future.delayed(const Duration(milliseconds: 100));
    if(animatedFlag) return;
    if(currentErrStatus != -1) return;
    animatedFlag = true;
    isStemPlaying = false;
    ball.isTap = false;
    if(mounted) setState(() {});
    playOptionAudio(ball, onRes: (){
      ball.isTouch = true;
      ball.isMove = true;
      if(mounted) setState(() {});
      ball.startPosition = ball.position;
      if(mounted){
        AnimationUtils.toOffset(
          begin: ball.position,
          end: Offset((containerWidth - ball.w) / 2, containerHeight - bottomBoxHeigh),
          that: this,
          onUpdate: (offset, value) {
            ball.position = offset;
            if(mounted) setState(() {});
            return mounted;
          },
          onCompleted: () {
            verificationFun(ball, true);
          },
        );
      }
    });
  }

  void playOptionAudio(_TSpellBallDragBallData ball, {void Function()? onRes}){
    if(QuizPlayConfig.of(context).isDemo){
      onRes?.call();
      return;
    }
    if(!(quizModelConfig.optionAudio??true)) {
      onRes?.call();
      return;
    }
    if(!mounted) {
      onRes?.call();
      return;
    }
    for(var item in balls){
      item.isPlaying = false;
    }
    ball.isPlaying = true;
    if(mounted) setState(() {});
    audioPlayerEx.playFileOrNetSync(
      url: ball.audio,
      filePath: ball.audioFile,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_){
      ball.isPlaying = false;
      if(mounted) setState(() {});
      onRes?.call();
    }).catchError((e){
      ball.isPlaying = false;
      if(mounted) setState(() {});
      onRes?.call();
    });
  }


  void _onDragStart(_TSpellBallDragBallData ball) {
    if(animatedFlag) return;
    animatedFlag = true;
    ball.isMove = true;
    ball.startPosition = ball.position;
    if(mounted) setState(() {});
    if(quizModelConfig.optionAudio??true){
      isStemPlaying = false;
      if(mounted) setState(() {});
      SingletonPlayFileOrNet.playFileOrNet(
        url: ball.audio,
        filePath: ball.audioFile,
        playbackRate: QuizPlayConfig.of(context).playSpeed,
      );
    }
    
  }

  void _onDragUpdate(Offset delta, _TSpellBallDragBallData ball) {
    if(currentErrStatus != -1) return;
    // 更新当前球的位置
    final newPosition = ball.position + delta;
    // 限制到容器边界
    final clampedX = newPosition.dx.clamp(0.0, containerWidth - ball.w);
    final clampedY = newPosition.dy.clamp(0.0, containerHeight - ball.h);
    ball.position = Offset(clampedX, clampedY);

    double boxPosition = containerHeight - bottomBoxHeigh - ball.h / 2;
    if (ball.position.dy > boxPosition) {
      ball.isTouch = true;
    } else {
      ball.isTouch = false;
    }
    if(mounted) setState(() {});

    // 检测碰撞并调整其他小球位置
    for (var otherBall in balls) {
      if (otherBall.id != ball.id) {
        _resolveCollision(ball, otherBall);
      }
    }
    if(mounted) setState(() {});
  }

  void _onDragEnd(_TSpellBallDragBallData ball, DragEndDetails details) {
    ball.isMove = false;
    // 检测是否进入底部框
    double boxPosition = containerHeight - bottomBoxHeigh - ball.h / 2;
    if (ball.position.dy > boxPosition) {
      verificationFun(ball);
    } else {
      animatedFlag = false;
      ball.startPosition = ball.position;
    }
    if(mounted) setState(() {});
  }

  Future<void> verificationFun(_TSpellBallDragBallData ball, [bool tap = false]) async{
    String collectedWord = "";
    int startIndex = 0;
    for(int i = 0; i < collectedWords.length; i++){
      if(collectedWords[i] == "_") {
        startIndex = i;
        break;
      }
      collectedWord += collectedWords[i];
    } 
    collectedWord += ball.letter;

    logStep.endTime = DateTime.now();
    logStep.trigger = tap ? QuizLogTrigger.click : QuizLogTrigger.drag;
    logStep.details = QuizLogStepDetails(
      target: word.substring(startIndex, startIndex + ball.letter.length),
      match: ball.letter,
    );
    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    if(word.startsWith(collectedWord)){

      currentErrStatus = 1;
      if(mounted) setState(() {});
      Future.delayed(const Duration(milliseconds: 400), (){
        currentErrStatus = -1;
        if(mounted) setState(() {});
      });
      if(mounted){
        AnimationUtils.toOffset(
          begin: ball.position,
          end: Offset((containerWidth - ball.w) / 2, containerHeight - bottomBoxHeigh),
          milliseconds: tap ? 0 : 100,
          that: this,
          onUpdate: (offset, value) {
            ball.position = offset;
            if(mounted) setState(() {});
            return mounted;
          },
          onCompleted: () {
            int allSize = 0;
            for(int i = 0; i < ball.letter.length; i++){
              for(int j = 0; j < collectedWords.length; j++){
                if(collectedWords[j] == "_") {
                  collectedWords[j] = ball.letter[i];
                  break;
                }
              }
            }
            for(int i = 0; i < collectedWords.length; i++){
              if(collectedWords[i] != "_") {
                allSize ++;
              }
              
            }
            ball.isComplete = true;
            if(mounted) setState(() {});
            if(allSize == word.length){

              playStemAudio(
                isPlayFlag: true,
                onRes: (){
                  Future.delayed(const Duration(milliseconds: 1000), (){
                    setLocalData();
                  });
                }
              );
              // Future.delayed(const Duration(milliseconds: 3000), (){
              //   setLocalData();
              // });
            }else{
              animatedFlag = false;
            }
          },
        );
      }
    }else{

      errorCount ++;
      if(mounted) widget.listener?.onErrorCount?.call(errorCount);

      currentErrStatus = 0;
      if(mounted) setState(() {});
      Future.delayed(const Duration(milliseconds: 600), (){
        currentErrStatus = -1;
        if(mounted) setState(() {});
      });
      
      if(mounted){
        ball.isTouch = false;
        setState(() {});
        await AssetAudioUtils.playErr();
        if(mounted) setState(() {});
        AnimationUtils.toOffset(
          begin: ball.position,
          end: ball.startPosition,
          curve: _TSpellBallDragBallCurve(),
          milliseconds: 1000,
          that: this,
          onUpdate: (offset, value) {
            ball.position = offset;
            if(mounted) setState(() {}); 
            return mounted; 
          },
          onCompleted: () {
            animatedFlag = false;
            if(mounted) setState(() {});
          },
        );
        
      }
    }
  }




  /// 小球碰撞的处理
  void _resolveCollision(_TSpellBallDragBallData ball, _TSpellBallDragBallData otherBall) {
    // 记录原始位置
    final originalPosition = otherBall.startPosition; 

    final distance = (ball.position - otherBall.position).distance;
    if (distance < ball.w) {
      // 修改这里：计算实际需要移动的距离，确保不重叠
      final overlap = ball.w - distance;  // 使用球的直径作为最小距离
      final dx = (otherBall.position.dx - ball.position.dx) / distance;
      final dy = (otherBall.position.dy - ball.position.dy) / distance;

      // 尝试将 otherBall 移动回原始位置
      Offset displacement = Offset(dx * overlap / 2, dy * overlap / 2);  // 除以2来调整移动距离

      // 检测是否会超出边界
      final potentialPosition = originalPosition + displacement;
      final isOutOfBounds = potentialPosition.dx < 0 ||
          potentialPosition.dx > containerWidth - ball.w ||
          potentialPosition.dy < 0 ||
          potentialPosition.dy > containerHeight - ball.h;

      if (isOutOfBounds) {
        // 换一个方向挤开
        displacement = Offset(-dx * overlap / 2, -dy * overlap / 2);  // 这里也除以2
      }

      // 更新被挤小球的位置，避免超出边界
      final clampedX = (originalPosition.dx + displacement.dx).clamp(0.0, containerWidth - ball.w);
      final clampedY = (originalPosition.dy + displacement.dy).clamp(0.0, containerHeight - ball.h);
      otherBall.position = Offset(clampedX, clampedY);
      
      
      // 递归处理被挤的小球
      for (var anotherBall in balls) {
        if(anotherBall.isMove) continue;
        if (anotherBall.id != ball.id && anotherBall.id != otherBall.id) {
          _resolveCollision(otherBall, anotherBall);
        }
      }
      if(mounted) setState(() {});
    }else{
      // if(!otherBall.isMove){
      //   otherBall.position = otherBall.startPosition;
      //   if(mounted) setState(() {});
      // }
      
    }
  }



  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;

    
    Widget buildBall(_TSpellBallDragBallData ball) {
      Widget body = Container();
      if(quizModelConfig.optionIsAudio){
        body = Image.asset(
          'assets/images/icon_audio_w.png',
          package: 'quiz_play',
          width: 40.wMin,
          height: 40.wMin,
        );
      }else{
        body = Text(
          ball.letter,
          style: TextStyle(
            fontSize: 61.wMin, 
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w700,
          ),
        );
      }

      return Transform.rotate(
        angle: ball.rotate,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 100),
          scale: ball.isComplete || !isRead ? 0 : (ball.isTouch ? 0.6 : 1),
          child: CustomPaint(
            painter: GradientBorderPainter(
              strokeWidth: 1,
              radius: BorderRadius.circular(20.wMin),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.4),
                  Colors.white.withValues(alpha: 0.0001),
                  Colors.white.withValues(alpha: 0.0001),
                  Colors.white.withValues(alpha: 0.1),
                ],
              )
            ),
            child: Container(
              width: ball.w,
              height: ball.h,
              decoration: BoxDecoration(
                color: const Color(0xff808080).withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(20.wMin),
                boxShadow: [BoxShadow(blurRadius: 5, color: QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary)],
              ),
              alignment: Alignment.center,
              child: body,
            ),
          ),
        ),
      );
    }

    Widget imageWidget(){
      Widget textWidget = Container(
        margin: EdgeInsets.only(top: 30.wMin),
        padding: EdgeInsets.symmetric(horizontal: 20.wMin),
        child: AutoSizeText(
          word,
          minFontSize: 6,
          textAlign: TextAlign.center,
          maxLines: 4,
          style: TextStyle(
            fontSize: 90.wMin,
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

      Widget audioWidget = Visibility(
        visible: (quizModelConfig.stemAudio??true),
        child: Container(
          alignment: Alignment.center,
          child: PlayIconButton(
            playing: isStemPlaying,
            testId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
            testLabel: word,
            onTap: () {
              playStemAudio(isPlayFlag: quizModelConfig.stemAudio??true);
            },
          ),
        ),
      );

      if(quizModelConfig.stemIsText){
        return Container(
          width: imageContainerWidth,
          height: imageContainerHeight,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              audioWidget,
              textWidget,
            ],
          ),
        );
      }else if(quizModelConfig.stemIsAudio){
        return Container(
          width: imageContainerWidth,
          height: imageContainerHeight,
          alignment: Alignment.center,
            child: TestBoxWidget(
              id: '${widget.data?.type ?? 'unknown'}_play_audio_button',
              label: word,
              child: TrumpetWidget(
                width: 360.wMin,
                height: 360.wMin,
                playing: isStemPlaying,
                scale: 1.02,
                onTap: () {
                  playStemAudio(isPlayFlag: quizModelConfig.stemAudio??true);
                },
              ),
          ),
        );
      }    


      return Container(
        width: imageContainerWidth,
        height: imageContainerHeight,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TipsImageWidget(
              path: stemImagePath,
              filePath: stemImageFilePath,
              width: 568.wMin,
              height: 568.wMin,
              showTrumpet: quizModelConfig.stemAudio??true,
              playing: isStemPlaying,
              testId: '${widget.data?.type ?? 'unknown'}_image_item',
              testLabel: word,
              playTestId: '${widget.data?.type ?? 'unknown'}_play_audio_button',
              playTestLabel: word,
              onTap: () {
                playStemAudio(isPlayFlag: quizModelConfig.stemAudio??true);
              },
            ),
            Visibility(
              visible: quizModelConfig.isImageText || quizModelConfig.stemIsText,
              child: textWidget,
            ),

          ],
        ),
      );
    }

    Widget wordsWidget(){
      return SizedBox(
        width: containerWidth,
        height: containerHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [

            // 单词框
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              key: bottomBoxKey,
              height: bottomBoxHeigh,
              child: ErrShakeWidget(
                shake: currentErrStatus == 0,
                shakeOffset: 5,
                scaleOneTime: false,
                shakeCount: 3,
                showAnimation: true,
                shakeDuration: const Duration(milliseconds: 300),
                scale: false,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.center,
                  margin: const EdgeInsets.symmetric(horizontal: 30),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: currentErrStatus == 1 ? Colors.green : QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        offset: const Offset(2, 3),
                        blurRadius: 4,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        offset: const Offset(2, 3),
                        blurRadius: 4,
                      ),
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.25),
                        offset: const Offset(-0.5, 1),
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.30),
                        offset: const Offset(0.5, 1),
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: Text(
                    collectedWords.join(""),
                    style: TextStyle(
                      fontSize: isPad ? 40 : 24, 
                      fontWeight: FontWeight.w700,
                      color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary.withValues(alpha: 0.61),
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ),
            ),

            // 容器区域
            SizedBox(
              width: containerWidth,
              height: containerHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: balls.map((ball) {
                  return AnimatedBuilder(
                    animation: ball.controller,
                    builder: (context, child) {
                      final animationOffset = Offset(
                        ball.controller.value * 10 * (random.nextDouble() - 0.5),
                        ball.controller.value * 10 * (random.nextDouble() - 0.5),
                      );
                      return AnimatedPositioned(
                        duration: Duration(milliseconds: ball.isMove ? 0 : 100),
                        left: ball.position.dx + animationOffset.dx,
                        top: ball.position.dy + animationOffset.dy,
                        child: TestBoxWidget(
                          id: '${widget.data?.type ?? 'unknown'}_letter_item_drag_${ball.id}',
                          label: ball.letter,
                          child: GestureDetector(
                            onPanStart: (details) => _onDragStart(ball),
                            onPanUpdate: (details) => _onDragUpdate(details.delta, ball),
                            onPanEnd: (details) => _onDragEnd(ball, details),
                            child: GestureDetector(
                              onTapDown: (details) {
                                ball.isTap = true;
                                if(mounted) setState(() {});
                              },
                              onTapCancel: () {
                                ball.isTap = false;
                                if(mounted) setState(() {});
                              },
                              onTapUp: (details) => _onTap(ball),
                              child: AnimatedScale(
                                duration: const Duration(milliseconds: 50),
                                scale: ball.isTap ? 1.1 : 1,
                                child: buildBall(ball),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      );
    }


    Widget bodyWidget(){
      if(MediaQuery.of(context).orientation == Orientation.landscape){
        return Row(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            imageWidget(),
            wordsWidget(),
          ],
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          imageWidget(),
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
            duration: const Duration(milliseconds: 200),
            opacity: showSuccessAnimation ? 0 : 1,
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

class _TSpellBallDragBallCurve extends Curve{
  @override
  double transformInternal(double t) {
    /// 回弹公式：结合正弦波和指数衰减
    const double oscillations = 3; // 回弹次数
    const double damping = 10.0; // 衰减速度

    // t: 动画进度 (0~1)
    return (1 - pow(e, -damping * t) * cos(oscillations * 2 * pi * t)).toDouble();
  }
}

class _TSpellBallDragBallData {
  final int id;
  final String letter;
  Offset position;
  Offset startPosition;
  final AnimationController controller;
  bool isTouch = false;
  bool isComplete = false;
  bool isMove = false;
  double rotate;
  bool isTap = false;

  double w;
  double h;

  String? audio;
  String? audioFile;
  bool isPlaying = false;

  _TSpellBallDragBallData({
    required this.id,
    required this.letter,
    required this.position,
    required this.controller,
    required this.startPosition,
    this.w = 50,
    this.h = 50,
    this.rotate = 0,
    this.audio,
    this.audioFile,
  });
}

extension OffsetExtension on Offset {
  Offset operator +(Offset other) => Offset(dx + other.dx, dy + other.dy);
  Offset operator -(Offset other) => Offset(dx - other.dx, dy - other.dy);
}
