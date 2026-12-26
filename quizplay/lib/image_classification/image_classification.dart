import 'dart:async';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cool_card_swiper/widgets/cool_swiper.dart';
import 'package:quiz_play/component/errShakeWidget.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/inline_adaptive_tts_text.dart';
import '../component/successful_pairing_widget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/animation_utils.dart';
import '../utils/asset_audio_utils.dart';
import '../utils/config.dart';

class ImageClassification extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 图片分类
  const ImageClassification({super.key, this.listener, this.data});

  @override
  State<StatefulWidget>  createState() => _ImageClassificationState();
}

class _ImageClassificationState extends State<ImageClassification> with TickerProviderStateMixin{
  static const int _videoAutoReloadTimes = 2;

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  final List<_ImageClassificationData> allData = [];

  QuizModelConfig quizModelConfig = QuizModelConfig();

  final Random random = Random();

  final double imageSize = 400.wMin;

  final ScrollController scrollController = ScrollController();


  /// 分类
  List<_ImageClassificationClassData> categoryList = [];

  /// 分类数据
  Map<String, List<_ImageClassificationData>> categoryMap = {};

  OverlayEntry? _currentOverlayEntry;

  bool dataIsRead = false;

  bool animationIsRead = false;

  bool isStartDrag = false;

  int currentDragIndex = -1;

  Size mainSize = const Size(400, 400);

  bool isAllComplete = false;

  /// 返回结果开关 防止重复返回
  bool resultFlag = false;

  StreamSubscription<QuizStateType>? stateController;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);

  final List<AnimationController?> _controllers = [];

  bool _videoPreloaded = false;
  int _mediaPlayToken = 0;

  bool get _isStemMediaPermitted => quizModelConfig.isStemAudioPermitted || quizModelConfig.stemIsVideo;

  bool _hasClassAudio(_ImageClassificationClassData data) {
    final String audioUrl = data.audio?.trim() ?? "";
    final String audioFile = data.audioFile?.trim() ?? "";
    return audioUrl.isNotEmpty || audioFile.isNotEmpty;
  }

  bool _hasClassVideo(_ImageClassificationClassData data) {
    final String videoUrl = data.video?.videoFileUrl?.trim() ?? data.video?.videoUrl?.trim() ?? "";
    return videoUrl.isNotEmpty;
  }

  bool _canPlayClassMedia(_ImageClassificationClassData data) {
    if (quizModelConfig.optionIsVideo) {
      return _hasClassVideo(data);
    }
    return (quizModelConfig.optionAudio ?? true) && _hasClassAudio(data);
  }


  @override
  void initState() {
    super.initState();
    if(widget.data != null){
      logModel.exerciseId = widget.data?.uid;
      setParamData();
      WidgetsBinding.instance.addPostFrameCallback((_) async{
        logModel.startTime = DateTime.now();
        if(mounted) widget.listener?.onStep?.call(logModel);
        stateListener();
        final RenderBox box = context.findRenderObject() as RenderBox;
        mainSize = box.size;
        init();
        if(mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    audioPlayerEx.dispose();
    stateController?.cancel();
    for (int i = 0; i < allData.length; i++) {
      unawaited(allData[i].videoController?.release());
      unawaited(allData[i].dragVideoController?.release());
    }
    for (int i = 0; i < categoryList.length; i++) {
      unawaited(categoryList[i].videoController?.release());
    }
    try {
      for (var controller in _controllers) {
        controller?.dispose();
      }
    } catch (_) {}
    super.dispose();
  }

  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        await stopAllMedia();
        if (mounted) setState(() {});
      } 
    });
  }

  void setParamData(){
    if(widget.data == null) return;
    List<QuizModelStems?>? stems = widget.data?.stems;
    if(stems == null) return;
    quizModelConfig = widget.data?.config??QuizModelConfig();
    // quizModelConfig.stemDisplay = "TEXT";
    // quizModelConfig.optionDisplay = "AUDIO";
    allData.clear();
    for(int i = 0 ; i < stems.length; i++){
      if(stems[i] == null) continue;

      double rotation = (random.nextDouble() * 15) * pi / 180;
      double rotation1 = (random.nextDouble() * -15) * pi / 180;
      allData.add(_ImageClassificationData(
        text: stems[i]!.text,
        imageUrl: stems[i]!.imageUrl??"",
        imageFileUrl: stems[i]!.imageFileUrl??"",
        video: stems[i]?.video,
        className: stems[i]?.category??"",
        audio: stems[i]?.audioUrl,
        audioFile: stems[i]?.audioFileUrl,
        gloss: stems[i]?.gloss,
        videoController: (quizModelConfig.stemIsVideo || quizModelConfig.stemIsVideoText)
            ? TipsVideoWidgetController()
            : null,
        dragVideoController: quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null,
        key: GlobalKey(),
        centerKey: GlobalKey(),
        rotation: (i.isEven ? rotation : rotation1) / (2 * pi), 
        logStep: QuizLogStepModel(
          trigger: QuizLogTrigger.drag,
          details: QuizLogStepDetails(
            target: stems[i]?.category,
          ),
        ),
      ));
    }

    List<QuizModelOptions?>? options = widget.data?.options;
    if(options == null) return;
    categoryList.clear();
    for(int i = 0 ; i < options.length; i++){
      if(options[i] == null) continue;
      categoryList.add(_ImageClassificationClassData(
        text: options[i]!.text??"",
        key: GlobalKey(),
        image: options[i]?.imageUrl,
        imageFile: options[i]?.imageFileUrl,
        video: options[i]?.video,
        audio: options[i]?.audioUrl,
        audioFile: options[i]?.audioFileUrl,
        videoController: quizModelConfig.optionIsVideo ? TipsVideoWidgetController() : null,
      ));
    }

    categoryMap.clear();
    for (int i = 0; i < allData.length; i++) {
      if (!categoryMap.containsKey(allData[i].className)) {
        categoryMap[allData[i].className] = [];
      }
    }
    allData.shuffle();

  }

  void init(){
    dataIsRead = false;
    animationIsRead = false;
    isStartDrag = false;
    _videoPreloaded = false;

    WidgetsBinding.instance.addPostFrameCallback((_) async{
      await Future.delayed(const Duration(milliseconds: 500));
      dataIsRead = true;

      initAnimation();
      if(mounted) setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(preloadAllVideos());
        }
      });
    });
  }

  Future<void> preloadAllVideos() async {
    if (_videoPreloaded) return;
    _videoPreloaded = true;
    try {
      for (int i = 0; i < allData.length; i++) {
        await allData[i].videoController?.preload();
      }
      for (int i = 0; i < categoryList.length; i++) {
        await categoryList[i].videoController?.preload();
      }
    } catch (_) {
      _videoPreloaded = false;
    }
  }


  Future<void> initAnimation() async{
    await Future.delayed(const Duration(milliseconds: 500));
    if(!mounted) return;

    Offset lastOffset = Offset.zero;

    for(int i = 0; i < allData.length; i++){
      RenderBox? itemRen = allData[i].key?.currentContext?.findRenderObject() as RenderBox?;
      RenderBox? itemCenRen = allData[i].centerKey?.currentContext?.findRenderObject() as RenderBox?;
      allData[i].rotation = 0;
      if(itemRen == null || itemCenRen == null) {
        if(mounted) {
          final con = AnimationUtils.toOffset(
            begin: allData[i].centerOffset,
            end: lastOffset + Offset(imageSize, 0),
            that: this,
            milliseconds: 300,
            onUpdate: (p0, p1) {
              allData[i].centerOffset = p0;
              if(mounted) setState(() {});
              return mounted;
            },
            onCompleted: () { 
              allData[i].centerComplete = true;
              if(mounted) setState(() {});
            },
          );
          _controllers.add(con);
        }
        continue;
      }

      Offset itemOffset = itemRen.localToGlobal(Offset.zero);
      Offset itemCenOffset = itemCenRen.localToGlobal(Offset.zero);
      Offset offset = itemOffset - itemCenOffset;

      lastOffset = offset;
      
      if(mounted) setState(() {});
      if(mounted){
        final con = AnimationUtils.toOffset(
          begin: allData[i].centerOffset,
          end: offset,
          that: this,
          milliseconds: 300,
          onUpdate: (p0, p1) {
            allData[i].centerOffset = p0;
            if(mounted) setState(() {});
            return mounted;
          },
          onCompleted: () {
            allData[i].centerComplete = true;
            if(mounted) setState(() {});
          },
        );
        _controllers.add(con);
      }
      
    }

    await Future.delayed(const Duration(milliseconds: 500));
    if(!mounted) return;
    animationIsRead = true;

    for(int i = 0; i < allData.length; i++){
      allData[i].logStep.startTime = DateTime.now();  
    }

    if(mounted) setState(() {});
  }

  void listToOffset(int index){
    if(index > allData.length - 3) return;
    scrollController.animateTo(
      (imageSize + 37.wMin) * index, 
      duration: const Duration(milliseconds: 100), 
      curve: Curves.linear,
    );
  }

  Future<void> stopAllMedia({
    _ImageClassificationData? exceptItem,
    _ImageClassificationClassData? exceptClass,
    TipsVideoWidgetController? exceptStemController,
    TipsVideoWidgetController? exceptOptionController,
    bool invalidatePendingPlay = true,
  }) async {
    if (invalidatePendingPlay) {
      _mediaPlayToken++;
    }
    for(int i = 0; i < allData.length; i++){
      allData[i].isPlaying = false;
      if (!identical(allData[i], exceptItem) ||
          !identical(allData[i].videoController, exceptStemController)) {
        await allData[i].videoController?.stopAndReset();
      }
      if (!identical(allData[i], exceptItem) ||
          !identical(allData[i].dragVideoController, exceptStemController)) {
        await allData[i].dragVideoController?.stopAndReset();
      }
    }
    for(int i = 0; i < categoryList.length; i++){
      categoryList[i].isPlaying = false;
      if (!identical(categoryList[i], exceptClass) ||
          !identical(categoryList[i].videoController, exceptOptionController)) {
        await categoryList[i].videoController?.stopAndReset();
      }
    }
    try {
      await audioPlayerEx.stop();
    } catch (_) {}
    if(mounted) setState(() {});
  }

  Future<void> playItem(_ImageClassificationData data) async {
    if(QuizPlayConfig.of(context).isDemo) return;
    final int playToken = ++_mediaPlayToken;
    final TipsVideoWidgetController? targetController = data.videoController;
    await targetController?.preload();
    await stopAllMedia(
      exceptItem: data,
      exceptStemController: targetController,
      invalidatePendingPlay: false,
    );
    if (playToken != _mediaPlayToken) return;
    data.isPlaying = true;
    if(mounted) setState(() {});
    if (quizModelConfig.stemIsVideo) {
      try {
        await targetController?.playOnceWithAutoReload(
          muted: data.video?.isMute,
          autoReloadTimes: _videoAutoReloadTimes,
        );
      } finally {
        if (playToken != _mediaPlayToken) return;
        data.isPlaying = false;
        if(mounted) setState(() {});
      }
      return;
    }

    audioPlayerEx.playFileOrNetSync(
      filePath: data.audioFile,
      url: data.audio,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_){
      data.isPlaying = false;
      if(mounted) setState(() {});
    }).catchError((e){
      data.isPlaying = false;
      if(mounted) setState(() {});
    });
  }

  Future<void> playClassAudio(_ImageClassificationClassData data, {void Function()? onRes}) async {
    if (!_canPlayClassMedia(data)) {
      onRes?.call();
      return;
    }
    final int playToken = ++_mediaPlayToken;
    await data.videoController?.preload();
    await stopAllMedia(
      exceptClass: data,
      exceptOptionController: data.videoController,
      invalidatePendingPlay: false,
    );
    if (playToken != _mediaPlayToken) return;
    data.isPlaying = true;
    if(mounted) setState(() {});
    if (quizModelConfig.optionIsVideo) {
      try {
        await data.videoController?.playOnceWithAutoReload(
          muted: data.video?.isMute,
          autoReloadTimes: _videoAutoReloadTimes,
        );
      } finally {
        if (playToken != _mediaPlayToken) return;
        data.isPlaying = false;
        if(mounted) setState(() {});
        onRes?.call();
      }
      return;
    }

    audioPlayerEx.playFileOrNetSync(
      filePath: data.audioFile,
      url: data.audio,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_){
      data.isPlaying = false;
      if(mounted) setState(() {});
      onRes?.call();
    }).catchError((e){
      data.isPlaying = false;
      if(mounted) setState(() {});
      onRes?.call();
    });
  }

  void _onPanStart(DragStartDetails details, _ImageClassificationData data, int index){
    if(currentDragIndex != -1) return;
    if(data.isComplete) {
      currentDragIndex = -1;
      return;
    }
    RenderBox? dataRen = data.key?.currentContext?.findRenderObject() as RenderBox?;
    if(dataRen == null) {
      currentDragIndex = -1;
      return;
    }
    currentDragIndex = index;
    data.isStartMove = true;
    isStartDrag = true;
    if(!quizModelConfig.stemIsVideo){
      Offset dataloc = dataRen.localToGlobal(Offset.zero);
      final String? packageFont = Theme.of(context).textTheme.bodyMedium?.fontFamily;
      _currentOverlayEntry = OverlayEntry(
        builder: (context) {
          return Container(
            alignment: Alignment.topLeft,
            color: Colors.transparent,
            child: Transform.translate(
              offset: dataloc + data.offset,
              child: SizedBox(
                width: dataRen.size.width,
                height: dataRen.size.height,
                child: Material(
                  color: Colors.transparent,
                  child: imageItemContent(
                    data,
                    packageFont: packageFont,
                    useDragVideoController: true,
                  ),
                ),
              ),
            ),
          );
        },
      );
      Overlay.of(context).insert(_currentOverlayEntry!);
    }
    
    if(mounted) setState(() {});

    if(quizModelConfig.stemIsVideo){
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!data.isStartMove) return;
        if (currentDragIndex != index) return;
        unawaited(playItem(data));
      });
      return;
    }
    if(quizModelConfig.stemAudio ?? false){
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!data.isStartMove) return;
        if (currentDragIndex != index) return;
        unawaited(playItem(data));
      });
    }

    
  }

  void _onPanUpdate(DragUpdateDetails details, _ImageClassificationData data, int index){
    
    if(mounted) setState(() {});
    if(data.isComplete) {
      currentDragIndex = -1;
      return;
    }
    if(currentDragIndex != index) return;
    data.isMove = true;
    data.offset += details.delta;
    if(!quizModelConfig.stemIsVideo){
      _currentOverlayEntry?.markNeedsBuild();
    }
    

    for(int i = 0; i < categoryList.length; i++){
      categoryList[i].isTouch = false;
    }
    if(mounted) setState(() {});
    _ImageClassificationClassData? resp = getEnterTheRange(data);
    if(resp == null) return;
    resp.isTouch = true;
    if(mounted) setState(() {});
  }

  void _onPanEnd(DragEndDetails details, _ImageClassificationData data, int index){
    if(data.isComplete) return;
    if(currentDragIndex != index) return;
    unawaited(stopAllMedia());
    _ImageClassificationClassData? resp = getEnterTheRange(data);
    if(resp == null) {
      for(int i = 0; i < categoryList.length; i++){
        categoryList[i].isTouch = false;
      }
      final con = AnimationUtils.toOffset(
        begin: data.offset,
        end: data.initOffset,
        that: this,
        milliseconds: 100,
        onUpdate: (p0, p1) {
          data.offset = p0;
          if(!quizModelConfig.stemIsVideo){
            _currentOverlayEntry?.markNeedsBuild();
          }
          if(mounted) setState(() {});
          return mounted;
        },
        onCompleted: () {
          if(!quizModelConfig.stemIsVideo){
            _currentOverlayEntry?.remove();
            _currentOverlayEntry = null;
          }
          isStartDrag = false;
          data.isMove = false;
          data.isStartMove = false;
          currentDragIndex = -1;
          if(mounted) setState(() {});
        },
      );
      _controllers.add(con);
      return;
    }

    toCompleteOffset(resp, data, index);
  }


  void toCompleteOffset(_ImageClassificationClassData resp, _ImageClassificationData data, int index){
    RenderBox? respRen = resp.key?.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? dataRen = data.key?.currentContext?.findRenderObject() as RenderBox?;
    if (respRen == null || dataRen == null) {
      currentDragIndex = -1;
      return;
    }
    // 获取 respRen 和 dataRen 的尺寸
    Size respRenSize = respRen.size;
    Size dataRenSize = dataRen.size;

    // 计算 respRen 和 dataRen 的中心点
    Offset respRenCenter = respRen.localToGlobal(Offset.zero) + Offset(respRenSize.width / 2, respRenSize.height / 2);
    Offset dataRenCenter = dataRen.localToGlobal(Offset.zero) + Offset(dataRenSize.width / 2, dataRenSize.height / 2);

    // 计算偏移量，使 dataRen 的中心点和 respRen 的中心点对齐
    Offset offset = respRenCenter - dataRenCenter;

    double rotation = (random.nextDouble() * 15) * pi / 180;
    double rotation1 = (random.nextDouble() * -15) * pi / 180;
    data.rotation = (index.isEven ? rotation : rotation1) / (2 * pi);
    if(mounted) setState(() {});

    final con = AnimationUtils.toOffset(
      begin: data.offset,
      end: offset,
      that: this,
      milliseconds: 100,
      onUpdate: (p0, p1) {
        data.offset = p0;
        if(!quizModelConfig.stemIsVideo){
          _currentOverlayEntry?.markNeedsBuild();
        }
        if(mounted) setState(() {});
        return mounted;
      },
      onCompleted: () {
        resp.isTouch = false;
        data.isMove = false;
        isStartDrag = false;
        data.isStartMove = false;
        if(!quizModelConfig.stemIsVideo){
          _currentOverlayEntry?.remove();
          _currentOverlayEntry = null;
        }
        if(mounted) setState(() {});
        // only perform validation; success/failure audio is handled inside checkBlank
        checkBlank(data, resp);
      },
    );
    _controllers.add(con);
  }

  void _onPanCancel(_ImageClassificationData data){
    unawaited(stopAllMedia());
    for(int i = 0; i < categoryList.length; i++){
      categoryList[i].isTouch = false;
    }
    if(!quizModelConfig.stemIsVideo){
      _currentOverlayEntry?.remove();
      _currentOverlayEntry = null;
    }
    data.isMove = false;
    data.isStartMove = false;
    isStartDrag = false;
    currentDragIndex = -1;
    if(mounted) setState(() {});
  }


  /// 校验答案
  Future<void> checkBlank(_ImageClassificationData data, _ImageClassificationClassData resp) async{
    await stopAllMedia();
    await Future.delayed(const Duration(milliseconds: 500));

    data.logStep.endTime = DateTime.now();
    data.logStep.details?.match = resp.text;
    logModel.steps.add(data.logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);

    if(data.className == resp.text){

      data.isComplete = true;
      data.isCorrectError = 0;
      data.isStartMove = false;
      resp.isTouch = false;
      data.isMove = false;
      data.offset = data.initOffset;
      categoryMap[resp.text]?.add(data);
      if(mounted) setState(() {});
      // keep the success chime local to match validation to avoid duplicate effects
      await AssetAudioUtils.playBingo();
      playClassAudio(
        resp,
        onRes: () async{
          currentDragIndex = -1;
          for(int i = 0; i < allData.length; i++){
            if(!allData[i].isComplete) return;
          }
          
          isAllComplete = true;
          if(mounted) setState(() {});

          if(resultFlag) return;
          resultFlag = true;
          logModel.endTime = DateTime.now();
          if(mounted) widget.listener?.onFinish?.call(logModel);
        },
      );
      
    }else{

      errorCount++;
      widget.listener?.onErrorCount?.call(errorCount);

      data.isCorrectError = 1;
      if(mounted) setState(() {});

      await AssetAudioUtils.playErr();

      data.isCorrectError = -1;
      data.rotation = 0;
      if(mounted) setState(() {});
      if(mounted){
        final con = AnimationUtils.toOffset(
          begin: data.offset,
          end: data.initOffset,
          that: this,
          milliseconds: 100,
          onUpdate: (p0, p1) {
            data.offset = p0;
            if(mounted) setState(() {});
            return mounted;
          },
          onCompleted: () {
            resp.isTouch = false;
            data.isMove = false;
            data.isStartMove = false;
            data.isComplete = false;
            currentDragIndex = -1;
            if(mounted) setState(() {});
          },
        );
         _controllers.add(con);
      }
    }
  }

  _ImageClassificationClassData? getEnterTheRange(_ImageClassificationData data){
    RenderBox? dataRen = data.key?.currentContext?.findRenderObject() as RenderBox?;
    if (dataRen == null) return null;

    // `data.key` 所在节点不包含 Transform.translate 的拖拽偏移，这里手动叠加 offset，
    // 让命中判定基于“整张卡片当前所在矩形”而不是手指中心点。
    final Offset dataGlobalOffset = dataRen.localToGlobal(Offset.zero) + data.offset;
    final Rect dataRect = Rect.fromLTWH(
      dataGlobalOffset.dx,
      dataGlobalOffset.dy,
      dataRen.size.width,
      dataRen.size.height,
    );

    for(int i = 0; i < categoryList.length; i++){
      RenderBox? itemRen = categoryList[i].key?.currentContext?.findRenderObject() as RenderBox?;
      if(itemRen == null) continue;
      
      // 获取分类项目的全局位置和大小
      final itemGlobalOffset = itemRen.localToGlobal(Offset.zero);
      final itemRect = Rect.fromLTWH(
        itemGlobalOffset.dx, 
        itemGlobalOffset.dy, 
        itemRen.size.width, 
        itemRen.size.height
      );

      // 轻微放大命中区，让卡片边缘刚碰到卡槽边缘时就可以吸附。
      if (itemRect.inflate(1).overlaps(dataRect)) {
        return categoryList[i];
      }
    }
    return null;
  }
  

  Widget imageItemContent(
    _ImageClassificationData data, {
    String? packageFont,
    bool useVideoController = true,
    bool useDragVideoController = false,
  }){

    if(quizModelConfig.stemIsText){
      return Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32.wMin),
          color: QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary,
        ),
        alignment: Alignment.center,
        child: InlineAdaptiveTtsText(
                text: data.text ?? "",
                showAudioPlayButton: quizModelConfig.stemAudio??true,
                playing: data.isPlaying,
                maxLines: 10,
                minFontSize: 12,
                maxFontSize: 50.wMin *
                    QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                autoAlignSingleLine: true,
                multiLineTextAlign: TextAlign.center,
                fallbackWidth: imageSize - 64.wMin,
                style: TextStyle(
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  fontWeight: FontWeight.w700,
                  fontFamily: packageFont,
                ),
              ),
            );
    }else if(quizModelConfig.stemIsAudio){
      return TrumpetWidget(
        width: imageSize,
        height: imageSize,
        playing: data.isPlaying,
        scale: 1.01,
        onTap: () {
          if(currentDragIndex != -1) return;
          playItem(data);
        },
      );
    }else if(quizModelConfig.stemIsVideo){
      final posterPath = (data.imageUrl?.trim().isNotEmpty ?? false)
          ? data.imageUrl!.trim()
          : "";
      final TipsVideoWidgetController? activeVideoController = useDragVideoController
          ? data.dragVideoController
          : (useVideoController ? data.videoController : null);
      if (!useVideoController) {
        if (!useDragVideoController) {
          return TipsImageWidget(
            path: posterPath,
            filePath: data.imageFileUrl,
            width: imageSize,
            height: imageSize,
            glossList: data.gloss,
            borderLight: data.isStartMove || data.isMove,
            lightEffect: data.isMove,
            showTrumpet: false,
            playing: data.isPlaying,
          );
        }
      }
      if (activeVideoController == null) {
        return TipsImageWidget(
          path: posterPath,
          filePath: data.imageFileUrl,
          width: imageSize,
          height: imageSize,
          glossList: data.gloss,
          borderLight: data.isStartMove || data.isMove,
          lightEffect: data.isMove,
          showTrumpet: false,
          playing: data.isPlaying,
        );
      }
      return TipsVideoWidget(
        posterPath: posterPath,
        videoPath: data.video?.videoFileUrl ?? data.video?.videoUrl ?? "",
        autoPlayMuted: data.video?.isMute ?? false,
        width: imageSize,
        height: imageSize,
        glossList: data.gloss,
        borderRadius: 32.wMin,
        borderLight: data.isStartMove || data.isMove,
        lightEffect: data.isMove,
        startSeconds: data.video?.startSeconds,
        endSeconds: data.video?.endSeconds,
        lines: data.video?.lines,
        ass: data.video?.ass,
        translateAss: data.video?.chineseTranslateAss,
        controller: activeVideoController,
        autoPlayOnce: useDragVideoController,
        enableInternalTapToPlay: false,
        onWillPlay: () async {
          await stopAllMedia(
            exceptItem: data,
            exceptStemController: activeVideoController,
            invalidatePendingPlay: false,
          );
        },
        onPlayingChanged: (playing) {
          data.isPlaying = playing;
          if(mounted) setState(() {});
        },
      );
    }
    return TipsImageWidget(
      path: data.imageUrl??"",
      filePath: data.imageFileUrl,
      width: imageSize,
      height: imageSize,
      glossList: data.gloss,
      borderLight: data.isStartMove || data.isMove,
      lightEffect: data.isMove,
      showTrumpet: quizModelConfig.stemAudio??true,
      playing: data.isPlaying,
    );
  }


  @override
  Widget build(BuildContext context) {
    Widget imageItem(_ImageClassificationData data, int index){
      return Opacity(
        opacity: (data.isStartMove && !quizModelConfig.stemIsVideo) ? 0 : 1,
        child: IgnorePointer(
          ignoring: !data.isComplete && !animationIsRead,
          child: TestBoxWidget(
            id: '${widget.data?.type ?? 'unknown'}_image_item_drag_${index}',
            label: data.text ?? '',
            child: GestureDetector(
              onTap: () {
                if(currentDragIndex != -1) return;
                if(_isStemMediaPermitted){
                  unawaited(playItem(data));
                }
              },
              onPanStart: (details) => _onPanStart(details, data, index),
              onPanUpdate: (details) => _onPanUpdate(details, data, index),
              onPanEnd: (details) => _onPanEnd(details, data, index),
              onPanCancel: () => _onPanCancel(data),
              child: Transform.translate(
                offset: data.offset,
                child: AnimatedRotation(
                  turns: data.rotation,
                  alignment: Alignment.bottomCenter,
                  duration: const Duration(milliseconds: 200),
                  child: imageItemContent(data),
                ),
              ),
            ),
          ),
        ),
      );
    }


    Widget imageListWidget(){
      return Center(
        child: SizedBox(
          height: imageSize,
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: !animationIsRead ? 0 : mainSize.width / 2 - imageSize / 2 - 37.wMin,
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: allData.length,
                  clipBehavior: Clip.none,
                  controller: scrollController,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.only(left: 50.wMin, right: 50.wMin),
                  scrollDirection: Axis.horizontal,
                  separatorBuilder: (context, index) => SizedBox(width: allData[index].isComplete ? 0 : 37.wMin),
                  itemBuilder: (context, index) {
                    return Opacity(
                      opacity: allData[index].centerComplete && !allData[index].isComplete ? 1 : 0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: allData[index].isComplete ? 0 : imageSize,
                        alignment: Alignment.center,
                        child: SizedBox(
                          key: allData[index].key,
                          child: ErrShakeWidget(
                            shakeOffset: 8,
                            scaleOneTime: false,
                            shakeCount: 3,
                            showAnimation: true,
                            shakeDuration: const Duration(milliseconds: 200),
                            shake: allData[index].isCorrectError == 1,
                            scale: false,
                            child: imageItem(allData[index], index),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget classItemWidget(_ImageClassificationClassData data){
      List<_ImageClassificationData> list = (categoryMap[data.text]??[]).reversed.toList();

      Widget cententBody = Container();
      if(quizModelConfig.optionIsText){
        cententBody =  InlineAdaptiveTtsText(
                text: data.text,
                showAudioPlayButton: _hasClassAudio(data) && (quizModelConfig.optionAudio ?? true),
                playing: data.isPlaying,
                maxLines: 10,
                minFontSize: 12,
                maxFontSize: 50.wMin *
                    QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                autoAlignSingleLine: true,
                multiLineTextAlign: TextAlign.center,
                fallbackWidth: 360.wMin - 64.wMin,
                style: TextStyle(
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                  fontWeight: FontWeight.w700,
                ),
              );
            
      }else if(quizModelConfig.optionIsImage){
        cententBody = TipsImageWidget(
          path: data.image??"",
          filePath: data.imageFile,
          width: 360.wMin,
          height: 360.wMin,
          borderLight: data.isTouch,
          lightEffect: data.isTouch,
          showTrumpet: _hasClassAudio(data) && (quizModelConfig.optionAudio ?? true),
          playing: data.isPlaying,
        );
      }else if(quizModelConfig.optionIsAudio){
        cententBody = TrumpetWidget(
          width: 360.wMin,
          height: 360.wMin,
          playing: data.isPlaying,
          scale: 1.01,
          onTap: () {
            if(currentDragIndex != -1) return;
            playClassAudio(data);
          },
        );
      }else if(quizModelConfig.optionIsVideo){
        final posterPath = (data.image?.trim().isNotEmpty ?? false)
            ? data.image!.trim()
            : "";
        cententBody = TipsVideoWidget(
          posterPath: posterPath,
          videoPath: data.video?.videoFileUrl ?? data.video?.videoUrl ?? "",
          autoPlayMuted: data.video?.isMute ?? false,
          width: 360.wMin,
          height: 360.wMin,
          borderRadius: 32.wMin,
          borderLight: data.isTouch,
          lightEffect: data.isTouch,
          startSeconds: data.video?.startSeconds,
          endSeconds: data.video?.endSeconds,
          lines: data.video?.lines,
          ass: data.video?.ass,
          translateAss: data.video?.chineseTranslateAss,
          controller: data.videoController,
          enableInternalTapToPlay: false,
          onWillPlay: () async {
            await stopAllMedia(
              exceptClass: data,
              exceptOptionController: data.videoController,
              invalidatePendingPlay: false,
            );
          },
          onPlayingChanged: (playing) {
            data.isPlaying = playing;
            if(mounted) setState(() {});
          },
        );
      }
      
      Widget borderBody = TapScaleWidget(
        onTap: () {
          if(currentDragIndex != -1) return;
          if(_canPlayClassMedia(data)){
            unawaited(playClassAudio(data));
          }
        },
        testId: '${widget.data?.type ?? 'unknown'}_image_item',
        testLabel: data.text,
        scale: 1.02,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 200),
          scale: data.isTouch ? 1.2 : 1,
          child: DottedBorder(
            borderType: BorderType.RRect,
            radius: Radius.circular(32.wMin),
            dashPattern: [10.wMin, 10.wMin],
            padding: EdgeInsets.zero,
            strokeCap: StrokeCap.round,
            strokeWidth: 4.5.wMin,
            color: !quizModelConfig.optionIsText ? Colors.transparent : const Color(0xff2FB2FF),
            child: SizedBox(
              width: 360.wMin,
              height: 360.wMin,
              child: Container(
                alignment: Alignment.center,
                child: cententBody,
              ),
            ),
          ),
        ),
      );

      Widget cardBody = Container(
        width: imageSize,
        height: imageSize,
        alignment: Alignment.center,
        child: list.isEmpty ? Container() : AnimatedSwitcher(
          duration: const Duration(milliseconds: 100),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: Tween<double>(begin: 1, end: 1).animate(animation), 
              child: child,
            );
          },
          child: list.length != 1 ? CoolSwiper(
            key: ValueKey(list.length),
            children: List.generate(list.length, (index){
              return TapScaleWidget(
                onTap: () {
                  if(currentDragIndex != -1) return;
                  if(_isStemMediaPermitted){
                    unawaited(playItem(list[index]));
                  }
                },
                testId: '${widget.data?.type ?? 'unknown'}_image_item_${index}',
                testLabel: list[index].text,
                scale: 1.02,
                child: Container(
                  color: Colors.transparent,
                  child: imageItem(list[index], index),
                ),
              );
            }),
          ) : SizedBox(
            key: ValueKey(list.length),
            child: TapScaleWidget(
              onTap: () {
                if(currentDragIndex != -1) return;
                if(_isStemMediaPermitted){
                  unawaited(playItem(list[0]));
                }
              },
              testId: '${widget.data?.type ?? 'unknown'}_image_item_${0}',
              testLabel: list[0].text,
              scale: 1.02,
              child: imageItem(list[0], 0),
            ),
          ),
        ),
      );

      return Container(
        key: data.key,
        width: imageSize,
        height: imageSize,
        alignment: Alignment.center,
        child: Stack(
          alignment: Alignment.center,
          children: [
            borderBody,
            AnimatedOpacity(
              opacity: isStartDrag ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: cardBody,
            ),
          ],
        ),
      );
    }

    Widget classWidget(){
      if(!animationIsRead) return Container();
      return FutureBuilder<bool>(
        initialData: false,
        future: Future.delayed(const Duration(milliseconds: 500), () => true),
        builder: (context, snapshot) {
          return AnimatedOpacity(
            opacity: snapshot.data ?? false ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(categoryList.length, (index){
                return classItemWidget(categoryList[index]);
              }),
            ),
          );
        },
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.transparent,
      body: SizedBox(
        height: double.infinity,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              bottom: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: isAllComplete ? 0 : 1,
                child: SizedBox(
                  height: mainSize.height / 2,
                  width: mainSize.width,
                  child: classWidget(),
                ),
              ),
            ),
            Positioned(
              top: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: isAllComplete ? 0 : 1,
                child: SizedBox(
                  height: mainSize.height / 2,
                  width: mainSize.width,
                  child: imageListWidget(),
                ),
              ),
            ),
      
            SizedBox(
              width: imageSize,
              height: imageSize,
              child: Stack(
                children: List.generate(allData.length, (index){
                  return Visibility(
                    visible: !allData[index].centerComplete,
                    child: AnimatedScale(
                      scale: dataIsRead ? 1 : 0,
                      curve: Curves.bounceOut,
                      duration: const Duration(milliseconds: 500),
                      child: Transform.translate(
                        offset: allData[index].centerOffset,
                        key: allData[index].centerKey,
                        // child: FlipCard(
                        //   controller: allData[index].flipCardController!,
                        //   rotateSide: RotateSide.right,
                        //   animationDuration: const Duration(milliseconds: 300),
                        //   axis: FlipAxis.vertical,
                        //   frontWidget: AnimatedRotation(
                        //     turns: allData[index].rotation,
                        //     alignment: Alignment.bottomCenter,
                        //     duration: const Duration(milliseconds: 200),
                        //     child: Container(
                        //       decoration: BoxDecoration(
                        //         borderRadius: BorderRadius.circular(32.wMin),
                        //         color: Colors.white,
                        //       ),
                        //     ),
                        //   ),
                        //   backWidget: imageItem(allData[index], index),
                        // ),
                        child: imageItem(allData[index], index),
                      ),
                    ),
                  );
                }),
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
    );
  }
}

class _ImageClassificationData{
  String? text;
  String? imageUrl;
  String? imageFileUrl;
  String? audio;
  String? audioFile;
  QuizModelVideo? video;
  List<QuizModelGloss?>? gloss;
  TipsVideoWidgetController? videoController;
  TipsVideoWidgetController? dragVideoController;

  /// 播放状态
  bool isPlaying = false;

  /// 类别名称
  String className;

  /// 旋转
  double rotation;

  Offset offset = Offset.zero;

  Offset initOffset = Offset.zero;

  /// 刚开始的位置 随后移动到列表中
  Offset centerOffset = Offset.zero;

  GlobalKey? key;

  bool isMove = false;

  bool isStartMove = false;

  /// -1=无状态 0=成功 1=失败
  int isCorrectError = -1;

  /// 是否已经完成
  bool isComplete = false;

  GlobalKey? centerKey;

  /// 从中间到列表的动画执行完毕
  bool centerComplete = false;

  QuizLogStepModel logStep;

  _ImageClassificationData({
    this.text,
    this.imageUrl,
    this.imageFileUrl,
    this.audio,
    this.audioFile,
    this.video,
    this.gloss,
    this.videoController,
    this.dragVideoController,
    required this.className,
    this.rotation = 0,
    this.key,
    this.centerKey,
    required this.logStep,
    
  });

}

class _ImageClassificationClassData{
  String text;
  String? image;
  String? imageFile;
  String? audio;
  String? audioFile;
  QuizModelVideo? video;
  TipsVideoWidgetController? videoController;
  bool isTouch = false;
  bool isPlaying = false;
  GlobalKey? key;
  _ImageClassificationClassData({
    required this.text,
    this.image,
    this.imageFile,
    this.audio,
    this.audioFile,
    this.video,
    this.videoController,
    this.key,
  });
}
