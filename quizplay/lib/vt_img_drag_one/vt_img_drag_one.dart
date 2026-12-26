
import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_text_widget.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/errShakeWidget.dart';
import '../models/quiz_operation_steps_model.dart';
import '../quiz_play.dart';
import '../utils/animation_utils.dart';
import '../utils/asset_audio_utils.dart';
import '../utils/config.dart';
import '../utils/utils.dart';


Map<String, dynamic> test = {
        "uid": 184619,
        "type": "LABEL_PICTURE",
        "purpose": "LEARN",
        "contentList": [
          {
            "uid": 105998,
            "type": "EN_WORD",
            "semanticId": 665859
          },
          {
            "uid": 137072,
            "type": "EN_WORD",
            "semanticId": 711314
          },
          {
            "uid": 143094,
            "type": "EN_WORD",
            "semanticId": 717553
          }
        ],
        "stems": [
          {
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/57444F48834ED0A0A2F6FA1504A76833.webp?auth_key=1767886348-tjusg1r39pzk-0-dfa91f7de57e26943c44434d9ae8b31a"
          }
        ],
        "options": [
          {
            "text": "teacher",
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/D90EE7AC598A9725ED29A91A4AE2EEB8.mp3?auth_key=1767886348-umxlbj7n4rst-0-c8c2c65ef156fcd13e2ca0a21cd607b6",
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/ED3138CE80C165CBCA87D3A6BB43F150.webp?auth_key=1767886348-273efynkmpr7-0-b5d4d1504295f25159c8bd740e45fa6c",
            "imageKey": "knowledge/semantic/ED3138CE80C165CBCA87D3A6BB43F150.webp",
            "boxs": [
              0.41,
              0.18,
              0.56,
              0.76
            ]
          },
          {
            "text": "ruler",
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/A5429E9AE1046D233AD81B6B8E74E483.mp3?auth_key=1767886348-e21dnb3zw80d-0-29843a57e8711c42245e2ce485d3306b",
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/D58B602B53F0CFC5E83E64277F0044C7.webp?auth_key=1767886348-68dacb02hya3-0-850b8d87b96675a7fe0bfb27c6a771fd",
            "imageKey": "knowledge/semantic/D58B602B53F0CFC5E83E64277F0044C7.webp",
            "boxs": [
              0.4,
              0.84,
              0.47,
              0.04
            ]
          },
          {
            "text": "book",
            "audioUrl": "https://track.timelywise.cn/knowledge/speech/F83B53CDF0BAAAC379D8BE5D70900087.mp3?auth_key=1767886348-aqb9cwd8kslr-0-b437cc5200dba520f581fd1eafb93f32",
            "imageUrl": "https://img.timelywise.cn/knowledge/semantic/1B58E7A72324F780CD970D45EFE3A013.webp?auth_key=1767886348-35875epu012j-0-19dc730c998816c7b01c0edb8da18f47",
            "imageKey": "knowledge/semantic/1B58E7A72324F780CD970D45EFE3A013.webp",
            "boxs": [
              0.11,
              0.78,
              0.29,
              0.16
            ]
          }
        ],
        "config": {
          "uid": 1264,
          "stemDisplay": "IMAGE",
          "optionDisplay": "TEXT",
          "preTeaching": null,
          "stemAudio": true,
          "optionAudio": true,
          "questionAudio": null,
          "inputMode": null,
          "highlight": null,
          "followSentence": null,
          "breakdownLevel": null,
          "optionCount": 2,
          "errorCount": null
        },
        "guide": [
          {
            "lang": "en",
            "text": "Listen to the scene description, then drag the words to match the correct objects in the picture. Tap the words to hear them again."
          },
          {
            "lang": "zh",
            "text": "听场景描述，然后将词语拖拽到图片中对应的物体上。可点击词语再次听发音。"
          }
        ],
        "estimatedTime": 15,
        "access": "NORMAL"
      };


class VTImgDragOne extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 把文字拖动到图片上配对
  /// ```
  /// -----------
  /// |         |   <---  Audio/Text
  /// |  Image  |         Audio/Text
  /// |         |
  /// -----------
  /// ```
  const VTImgDragOne({super.key, this.listener, this.data});

  @override
  State<VTImgDragOne> createState() => _VTImgDragOneState();
}

class _VTImgDragOneState extends State<VTImgDragOne> with TickerProviderStateMixin{

  /// 日志
  QuizLogModel logModel = QuizLogModel();
  QuizLogStepModel logStep = QuizLogStepModel();
  /// 错误次数
  int errorCount = 0;

  
  String networkImg = "";
  String networkFileImg = "";
  QuizModelVideo? stemVideo;
  final List<_VTImgDragOneOriginalData> optionsList = [
    // _VTImgDragOneOriginalData(text: "a girl", originalOffset: const Offset(50, 350), audioLink: "http://track.benewtech.cn/FjfjyhPSX_gzIML_4MgWTaNRPyW0"),
    // _VTImgDragOneOriginalData(text: "a boy", originalOffset: const Offset(290, 380), audioLink: "http://track.benewtech.cn/FjfjyhPSX_gzIML_4MgWTaNRPyW0"),
  ];

  QuizModelConfig quizModelConfig = QuizModelConfig();
  /// 0=基础 1=隐藏文本
  int optionType = 0;

  /// 空格数据列表
  List<_VTImgDragOneBlankData> blankList = [];

  /// 可以拖动的数据列表
  List<_VTImgDragOneData> dragList = [];

  Size imageSize = Size(724.wMin, 724.wMin);

  bool isRead = false;

  bool isPad = false;

  OverlayEntry? _currentOverlayEntry;

  StreamSubscription<QuizStateType>? stateController;

  bool animationFlag = false;

  AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  TipsVideoWidgetController? stemVideoController;

  @override
  void initState() {
    super.initState();

    // widget.data = QuizModel.fromJson(test);

    logModel.exerciseId = widget.data?.uid;
    setParamData();
    init();
    
  }

  @override
  void dispose() {
    unawaited(stemVideoController?.release());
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
      optionType = 0;
    }else if(quizModelConfig.stemIsAudio){
      optionType = 1;
    }
    if(stems.isEmpty) return;
    QuizModelStems? current = stems.first;
    if(current == null) return;
    networkImg = current.imageUrl??"";
    networkFileImg = current.imageFileUrl??"";
    stemVideo = current.video;
    unawaited(stemVideoController?.release());
    stemVideoController = quizModelConfig.stemIsVideo ? TipsVideoWidgetController() : null;

    List<QuizModelOptions?>? options = widget.data?.options;
    if(options == null) return;
    optionsList.clear();
    for(int i = 0; i < options.length; i++){
      if(options[i] == null) continue;
      List<double?> boxs = options[i]!.boxs??[];
      if(boxs.length < 2) continue;
      double xPercentage = boxs.first??0;
      double yPercentage = boxs[1]??0;
      double xPosition = imageSize.width * xPercentage;  // x 轴的百分比位置
      double yPosition = imageSize.height * yPercentage;  // y 轴的百分比位置

      double width = boxs[2]??0;
      double height = boxs[3]??0;

      double blankWidth = width * imageSize.width; // 宽度
      double blankHeight = height * imageSize.height; // 高度

      optionsList.add(_VTImgDragOneOriginalData(
        text: options[i]!.text??"",
        originalOffset: Offset(xPosition, yPosition),
        audioLink: options[i]!.audioUrl,
        audioFileLink: options[i]!.audioFileUrl,
        blankSize: Size(blankWidth, blankHeight),
      ));
    }
    optionsList.shuffle();

  }

  void init(){
    isRead = false;
    
    WidgetsBinding.instance.addPostFrameCallback((_) async{
      logModel.startTime = DateTime.now();
      if(mounted) widget.listener?.onStep?.call(logModel);
      logStep.startTime = DateTime.now();
      stateListener();
      isPad = MediaQuery.of(context).size.shortestSide >= 600;

      initData();

      isRead = true;

      if(mounted) setState(() {});
    });
  }


  bool get isLandscape => MediaQuery.of(context).orientation == Orientation.landscape;


  void stateListener() {
    stateController = QuizPlayConfig.of(context).stateController?.stream.listen((state) async {
      if (state == QuizStateType.pauseAllState) {
        for (int i = 0; i < dragList.length; i++) {
          dragList[i].isPlaying = false;
        }
        if (mounted) setState(() {});
        await audioPlayerEx.stop();
        await stemVideoController?.stopAndReset();
      } 
    });
  }

  Future<void> initData() async{
    blankList.clear();
    dragList.clear();
    for(int i = 0; i < optionsList.length; i++){
      blankList.add(_VTImgDragOneBlankData(
        text: optionsList[i].text,
        key: GlobalKey(),
        offset: optionsList[i].originalOffset,
        blankSize: optionsList[i].blankSize,
      ));

      dragList.add(_VTImgDragOneData(
        text: optionsList[i].text,
        key: GlobalKey(),
        audioLink: optionsList[i].audioLink,
        audioFileLink: optionsList[i].audioFileLink,
      ));
    }

    dragList.shuffle();
    await Future.delayed(const Duration(milliseconds: 500));
    if(dragList.isNotEmpty){
      playItem(dragList.first);
    }
    

  }


  /// 停止播放 所有图标状态
  void stopAll() {
    for (var element in dragList) {
      if (element.isPlaying) {
        element.isPlaying = false;
      }
    }
  }

  Future<void> playItem(_VTImgDragOneData data) async{
    stopAll();
    unawaited(stemVideoController?.stopAndReset());

    if(!(quizModelConfig.stemAudio??true)) return;
    try {
      if(QuizPlayConfig.of(context).isDemo) return;
    } catch (e) {
      return;
    }

    data.isPlaying = true;
    _currentOverlayEntry?.markNeedsBuild();
    if(mounted) setState(() {});
    playNetAudio(data.audioFileLink, data.audioLink, onRes: () {
      data.isPlaying = false;
      _currentOverlayEntry?.markNeedsBuild();
      if(mounted) setState(() {});
    });
    
  }

  void _onPanStart(DragStartDetails details, int index){
    if(animationFlag) return;
    animationFlag = true;
    for(int i = 0; i < dragList.length; i++){
      dragList[i].isPlaying = false;
    }
    if(mounted) setState(() {});
    if(dragList[index].isDragComplete) return;
    RenderBox? dataRen = dragList[index].key?.currentContext?.findRenderObject() as RenderBox?;
    if(dataRen == null) return;
    Offset dataloc = dataRen.localToGlobal(Offset.zero);
    final String? packageFont = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    double fontSizeMultiple = QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple;
    _currentOverlayEntry = OverlayEntry(
      builder: (context) {
        
        return Container(
          alignment: Alignment.topLeft,
          color: Colors.transparent,
          child: Transform.translate(
            offset: dataloc + dragList[index].offset,
            child: SizedBox(
              width: dataRen.size.width + 10.wMin,
              height: dataRen.size.height,
              child: Material(
                type: MaterialType.transparency,
                child: PlayTextWidget(
                  text: dragList[index].text,
                  isPlay: dragList[index].isPlaying,
                  isSelected: dragList[index].isMove,
                  showWave: optionType == 1,
                  packageFont: packageFont,
                  fontSize: 60.wMin * fontSizeMultiple,
                  hideAudio: !(quizModelConfig.stemAudio??true),
                ),
              ),
            ),
          ),
        );
      },
    );
    Overlay.of(context).insert(_currentOverlayEntry!);
    dragList[index].isMove = true;
    if(mounted) setState(() {});
    playItem(dragList[index]);
  }

  void _onPanUpdate(DragUpdateDetails details, int index) {
    if(dragList[index].isDragComplete) return;

    dragList[index].offset += details.delta;
    _currentOverlayEntry?.markNeedsBuild();
    for(int i = 0; i < blankList.length; i++){
      blankList[i].isTouch = false;
    }
    if(mounted) setState(() {});
    _VTImgDragOneBlankData? resp = getEnterTheRange(details.globalPosition);
    if(resp == null) return;
    resp.isTouch = true;

    if(mounted) setState(() {});
  }

  void _onPanEnd(DragEndDetails details, index) {
    // dragList[index].isPlaying = false;
    // if(mounted) setState(() {});
    if(dragList[index].isDragComplete) return;
    _VTImgDragOneBlankData? resp = getEnterTheRange(details.globalPosition);
    if(resp == null) {
      AnimationUtils.toOffset(
        begin: dragList[index].offset,
        end: dragList[index].initOffset,
        that: this,
        onUpdate: (p0, p1) {
          dragList[index].offset = p0;
          _currentOverlayEntry?.markNeedsBuild();
          if(mounted) setState(() {});
          return mounted;
        },
        onCompleted: () {
          animationFlag = false;
          dragList[index].isMove = false;
          _currentOverlayEntry?.remove();
          _currentOverlayEntry = null;
          if(mounted) setState(() {});
        },
      );
      return;
    }

    RenderBox? respRen = resp.key?.currentContext?.findRenderObject() as RenderBox?;
    RenderBox? dataRen = dragList[index].key?.currentContext?.findRenderObject() as RenderBox?;
    if (respRen == null || dataRen == null) {
      animationFlag = false;
      return;
    }
    // 获取 respRen 和 dataRen 的尺寸
    Size respRenSize = respRen.size;
    Size dataRenSize = dataRen.size;

    dragList[index].dragHeight = dataRenSize.height;
    dragList[index].dragWidth = dataRenSize.width;

    // 计算 respRen 和 dataRen 的中心点
    Offset respRenCenter = respRen.localToGlobal(Offset.zero) + Offset(respRenSize.width / 2, respRenSize.height / 2);
    Offset dataRenCenter = dataRen.localToGlobal(Offset.zero) + Offset(dataRenSize.width / 2, dataRenSize.height / 2);

    // 计算偏移量，使 dataRen 的中心点和 respRen 的中心点对齐
    Offset offset = respRenCenter - dataRenCenter;

    // 加上 dragList[index].offset，确保其他的偏移量被考虑
    offset += dragList[index].offset;


    dragList[index].isDragComplete = true;
    
    
    AnimationUtils.toOffset(
      begin: dragList[index].offset,
      end: offset,
      that: this,
      milliseconds: 100,
      onUpdate: (p0, p1) {
        dragList[index].offset = p0;
        _currentOverlayEntry?.markNeedsBuild();
        if(mounted) setState(() {});
        return mounted;
      },
      onCompleted: () {
        resp.isFill = true;
        resp.isTouch = false;
        dragList[index].isMove = false;
        _currentOverlayEntry?.remove();
        _currentOverlayEntry = null;
        if(mounted) setState(() {});
        checkBlank(dragList[index], resp);
      },
      );
  }

  void _onPanCancel(int index) {
    animationFlag = false;
    dragList[index].isPlaying = false;
    dragList[index].isMove = false;
    _currentOverlayEntry?.remove();
    _currentOverlayEntry = null;
    if(mounted) setState(() {});
  }

  _VTImgDragOneBlankData? getEnterTheRange(Offset offset){
    _VTImgDragOneBlankData? resp;
    for(int i = 0; i < blankList.length; i++){
      _VTImgDragOneBlankData item = blankList[i];
      if(item.isFill) continue;
      RenderBox? itemRen = item.key?.currentContext?.findRenderObject() as RenderBox?;
      if(itemRen == null) continue;
      final itemRenOffsetInDataRen = itemRen.localToGlobal(Offset.zero);
      final itemRenRect = itemRenOffsetInDataRen & itemRen.size;
      if (itemRenRect.contains(offset)) {
        if(resp != null){
          RenderBox? respRen = resp.key?.currentContext?.findRenderObject() as RenderBox?;
          if(respRen == null) continue;
          final respRenOffsetInDataRen = respRen.localToGlobal(Offset.zero);
          final respRenRect = respRenOffsetInDataRen & respRen.size;
          if(respRenRect.size > itemRenRect.size){ // 比较大小 如果是小的话就改变返回的结果
            resp = item;
          }
        }else{
          resp = item;
        }
      }
    }
    return resp;
  }

  /// 校验答案
  Future<void> checkBlank(_VTImgDragOneData drag, _VTImgDragOneBlankData blank) async{
    await Future.delayed(const Duration(milliseconds: 500));


    logStep.endTime = DateTime.now();
    logStep.trigger = QuizLogTrigger.drag;
    logStep.details = QuizLogStepDetails(
      target: blank.text,
      match: drag.text,
    );

    logModel.steps.add(logStep.copyWith());
    if(mounted) widget.listener?.onStep?.call(logModel);
    logStep.startTime = DateTime.now();

    if(drag.text == blank.text){
      /// 正确
      drag.isCorrectError = 0;
      blank.data = drag;
      if(mounted) setState(() {});
      AssetAudioUtils.playBingo();
      await Future.delayed(const Duration(milliseconds: 500));
      animationFlag = false;
      if(mounted) setState(() {});
      for(int i = 0; i < dragList.length; i++){
        if(!dragList[i].isDragComplete) return;
      }
      logModel.endTime = DateTime.now();
      if(mounted) widget.listener?.onFinish?.call(logModel);
    }else{

      errorCount ++;
      if(mounted) {
        bool? isContinue = await widget.listener?.onErrorCount?.call(errorCount);
        if(isContinue == false) return;
      }

      /// 错误
      drag.isCorrectError = 1;
      if(mounted) setState(() {});
      AssetAudioUtils.playErr();
      await Future.delayed(const Duration(milliseconds: 500));
      
      drag.isCorrectError = -1;
      blank.isFill = false;
      if(mounted) setState(() {});
      if(mounted){
        try {
          AnimationUtils.toOffset(
            begin: drag.offset,
            end: drag.initOffset,
            that: this,
            onUpdate: (p0, p1) {
              drag.offset = p0;
              if(mounted) setState(() {});
              return mounted;
            },
            onCompleted: () {
              animationFlag = false;
              drag.isMove = false;
              drag.isDragComplete = false;
              blank.isTouch = false;
              if(mounted) setState(() {});
            },
          );
        } catch (_) {}
      }

    }
  }


  void playNetAudio(String? filePath, String? audio, {void Function()? onRes}){
    if(QuizPlayConfig.of(context).isDemo){
      onRes?.call();
      return;
    }

    if(!mounted) {
      onRes?.call();
      return;
    }

    audioPlayerEx.playFileOrNetSync(
      url: audio,
      filePath: filePath,
      playbackRate: QuizPlayConfig.of(context).playSpeed,
    ).then((_){
      onRes?.call();
    }).catchError((e){
      onRes?.call();
    });
  }


  @override
  Widget build(BuildContext context) {
    isPad = MediaQuery.of(context).size.shortestSide >= 600;

    Widget textListItemWidget(int index){
      Color textColor = QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary;
      List<Color>? borderColors;
      List<Color>? backColors;
      if(dragList[index].isCorrectError == 0){
        textColor = const Color(0xff38CE47).withValues(alpha: 0.98);
        borderColors = [
          const Color(0xff38CE47),
          const Color(0xff38CE47),
        ];
        backColors = [
          const Color(0xff114026).withValues(alpha: 0.2),
          const Color(0xff143A16).withValues(alpha: 0.4),
        ];
      }else if(dragList[index].isCorrectError == 1){
        textColor = const Color(0xffF54135).withValues(alpha: 0.98);
        borderColors = [
          const Color(0xffF54135),
          const Color(0xffF54135),
        ];
        backColors = [
          const Color(0xffFF8571).withValues(alpha: 0.1),
          const Color(0xffFF4937).withValues(alpha: 0.2),
        ];
      }
      return Container(
        margin: EdgeInsets.symmetric(
          horizontal: 20.wMin,
          vertical: 20.wMin,
        ),
        child: Opacity(
          opacity: dragList[index].isMove || dragList[index].isCorrectError == 0 ? 0 : 1,
          child: IgnorePointer(
            ignoring: animationFlag,
            child: TestBoxWidget(
              id: '${widget.data?.type ?? 'unknown'}_image_item_drag_${index}',
                label: dragList[index].text,
              child: GestureDetector(
                onPanStart: (details) => _onPanStart(details, index),
                onPanUpdate: (details) => _onPanUpdate(details, index),
                onPanEnd: (details) => _onPanEnd(details, index),
                onPanCancel: () => _onPanCancel(index),
                child: Transform.translate(
                  offset: dragList[index].offset,
                  child: ErrShakeWidget(
                  shakeOffset: 8,
                  scaleOneTime: false,
                  shakeCount: 3,
                  showAnimation: true,
                  shakeDuration: const Duration(milliseconds: 200),
                  shake: dragList[index].isCorrectError == 1,
                  scale: false,
                  child: PlayTextWidget(
                    key: dragList[index].key,
                    text: dragList[index].text,
                    isPlay: dragList[index].isPlaying,
                    isSelected: dragList[index].isMove,
                    borders: borderColors,
                    fontColor: textColor,
                    backColor: backColors,
                    showWave: optionType == 1,
                    hideAudio: !(quizModelConfig.stemAudio??true),
                    fontSize: 60.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                    onTapPlay: () {
                      playItem(dragList[index]);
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


    List<Positioned> itemBlank() {
      List<Positioned> list = [];
      for(int i = 0; i < blankList.length; i++){
        list.add(Positioned(
          left: blankList[i].offset.dx,
          top: blankList[i].offset.dy,
          key: blankList[i].key,
          child: Opacity(
            opacity: blankList[i].isFill ? 0 : 1,
            child: GestureDetector(
              onTap: () {
                if(blankList[i].data == null) return;
                playItem(blankList[i].data!);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: blankList[i].blankSize.width,
                height: blankList[i].blankSize.height,
                padding: EdgeInsets.all(5.wMin),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16.wMin),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: (blankList[i].isTouch) ? [
                      const Color(0xffDDDDDD).withValues(alpha: 0.5),
                      const Color(0xffDDDDDD).withValues(alpha: 0.5),
                    ] : [
                      const Color(0xff757575).withValues(alpha: 0.08),
                      const Color(0xffDDDDDD).withValues(alpha: 0.29),
                    ],
                  ),
                ),
                child: DottedBorder(
                  borderType: BorderType.RRect,
                  radius: Radius.circular(12.wMin),
                  dashPattern: [5.wMin, 5.wMin],
                  padding: EdgeInsets.zero,
                  strokeCap: StrokeCap.round,
                  strokeWidth: 3.wMin,
                  color: (blankList[i].isTouch) ? const Color(0xff2FB2FF) : Colors.white,
                  child: Container(),
                ),
              ),
            ),
          ),
        ));

        list.add(Positioned(
          left: blankList[i].offset.dx + (blankList[i].blankSize.width - (blankList[i].data?.dragWidth??0)) / 2,  
          top: blankList[i].offset.dy + (blankList[i].blankSize.height - (blankList[i].data?.dragHeight??0)) / 2,
          child: Visibility(
            visible: blankList[i].data != null,
            child: PlayTextWidget(
              text: blankList[i].data?.text??'',
              isPlay: blankList[i].data?.isPlaying??false,
              isSelected: blankList[i].data?.isMove??false,
              borders: const [Color(0xff38CE47), Color(0xff38CE47)],
              fontColor: const Color(0xff38CE47),
              backColor: [
                const Color(0xff114026).withValues(alpha: 0.2), 
                const Color(0xff143A16).withValues(alpha: 0.4),
              ],
              showWave: optionType == 1,
              hideAudio: !(quizModelConfig.stemAudio??true),
              fontSize: 60.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
              onTapPlay: () {
                playItem(blankList[i].data!);
              },
            ),
          ),
        ));
      }
      return list;
    }

    Widget imgWidget(){
      return Container(
        alignment: isLandscape ? Alignment.centerRight : Alignment.bottomCenter,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            quizModelConfig.stemIsVideo
                ? TipsVideoWidget(
                    posterPath: networkImg.trim().isNotEmpty
                        ? networkImg
                        : "",
                    videoPath: stemVideo?.videoFileUrl ?? stemVideo?.videoUrl ?? "",
                    autoPlayMuted: stemVideo?.isMute ?? false,
                    width: imageSize.width,
                    height: imageSize.height,
                    controller: stemVideoController,
                    startSeconds: stemVideo?.startSeconds,
                    endSeconds: stemVideo?.endSeconds,
                    lines: stemVideo?.lines,
                    ass: stemVideo?.ass,
                    translateAss: stemVideo?.chineseTranslateAss,
                    onWillPlay: () async {
                      await audioPlayerEx.stop();
                    },
                  )
                : TipsImageWidget(
                    path: networkImg,
                    width: imageSize.width,
                    height: imageSize.height,
                    showTrumpet: false,
                  ),
            ...itemBlank(),
          ],
        ),
      );
    }

    

    Widget textListWdiget(){
      return SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.center,
          children: List.generate(dragList.length, (index){
            return textListItemWidget(index);
          }),
        ),
      );
    }

    Widget textListWidget1(){
      return SizedBox(
        height: imageSize.height + 40.wMin,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: List.generate(dragList.length, (index){
              return textListItemWidget(index);
            }),
          ),
        ),
      );
    }

    if(!isLandscape){
      return Container(
        width: double.infinity,
        height: double.infinity,
        alignment: Alignment.center,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: isRead ? 1 : 0,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: imgWidget(),
              ),
              SizedBox(height: 181.wMin),
              Expanded(
                child: textListWdiget(),
              ),
            ],
          ),
        ),
      );
    }


    return Container(
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: isRead ? 1 : 0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            imgWidget(),
            SizedBox(width: 40.wMin),
            textListWidget1(),
          ],
        ),
      ),
    );
  }
}

class _VTImgDragOneOriginalData{
  String text;
  String? audioLink;
  String? audioFileLink;
  Offset originalOffset;
  Size blankSize;
  _VTImgDragOneOriginalData({
    required this.text,
    this.audioLink,
    this.audioFileLink,
    required this.originalOffset,
    required this.blankSize,
  });
}

class _VTImgDragOneData{
  String text;
  String? audioLink;
  String? audioFileLink;
  bool isPlaying = false;

  /// 已经拖动完成
  bool isDragComplete = false;
  /// -1无状态 0=正确 1=错误
  int isCorrectError = -1;
  Offset offset = Offset.zero;
  Offset initOffset = Offset.zero;
  bool isMove = false;

  GlobalKey? key;

  double? dragHeight;
  double? dragWidth;

  /// 可以拖动的数据
  _VTImgDragOneData({
    required this.text,
    this.audioLink,
    this.audioFileLink,
    this.key,
  });


}

class _VTImgDragOneBlankData{
  String text;
  _VTImgDragOneData? data;
  Offset offset;
  Size blankSize;
  bool isTouch = false;
  bool isFill = false;
  GlobalKey? key;
  /// 空格数据
  _VTImgDragOneBlankData({
    required this.text,
    this.offset = Offset.zero,
    this.blankSize = Size.zero,
    this.key,
  });
}
