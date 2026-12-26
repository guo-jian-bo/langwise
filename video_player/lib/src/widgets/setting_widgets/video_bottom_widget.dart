

import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/src/models/video_play_info_model.dart';
import 'package:video_player/src/utils/fullscreen_utils.dart';
import 'package:video_player/src/utils/size_utils.dart';

import '../../utils/play_date_utils.dart';
import 'icon_button_widget.dart';

class VideoBottomWidget extends StatefulWidget {
  final VideoState state;
  final bool showSetting;
  final VideoPlayInfoModel videoPlayInfoModel;
  final void Function()? onStartMove;
  final void Function()? onEndMove;
  const VideoBottomWidget({
    super.key, 
    required this.state,
    required this.showSetting,
    required this.videoPlayInfoModel,
    this.onStartMove, 
    this.onEndMove,
  });

  @override
  State<VideoBottomWidget> createState() => _VideoBottomWidgetState();
}

class _VideoBottomWidgetState extends State<VideoBottomWidget> {
  /// 进度条key
  final GlobalKey _progressKey = GlobalKey();

  /// 开始拖动进度
  bool _starPanPosition = false;

  Duration _positionDuration = Duration.zero;
  
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    MediaQueryData mediaQueryData = MediaQuery.of(context);

    double paddingBottom = 0;
    if(widget.videoPlayInfoModel.fullScreen) {
      paddingBottom = mediaQueryData.padding.bottom;
    }

    return Container(
      height: 150.wMin + paddingBottom,
      padding: EdgeInsets.only(
        bottom: paddingBottom,
        left: 96.wMin,
        right: 96.wMin,
      ),
      width: ScreenUtils().devSize.width,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xff08090D).withValues(alpha: 0),
            Color(0xff08090D).withValues(alpha: 0.9),
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.videoPlayInfoModel.playlist?.title??"",
                  style: TextStyle(
                    fontSize: 24.wMin,
                    color: Color(0xffF9F9FA),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _buildFullWidget(),
            ],
          ),
          AnimatedScale(
            duration: const Duration(milliseconds: 100),
            scale: _starPanPosition ? 1.01 : 1,
            child: Container(
              key: _progressKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      _buildOverallProgressWidget(),
                      _buildBufferProgressWidget(constraints.maxWidth),
                      _buildPositionProgressWidget(constraints.maxWidth),
                    ],
                  );
                },
              ),
            ),
          ),
          Row(
            children: [
              _buildPositionText(),
              const Spacer(),
              _buildDurationText(),
            ],
          ),
        ],
      ),
    );

  }

  /// 全屏/缩小按钮
  Widget _buildFullWidget(){
    return IconButtonWidget(
      img: "assets/images/full.png",
      imgSize: 40.wMin,
      imgTapSize: 40.wMin,
      boxSize: 70.wMin,
      onTap: (){
        if(widget.videoPlayInfoModel.fullScreen){
          FullScreenUtils.instance.exit(context);
        }else{
          FullScreenUtils.instance.enter(context);
        }
      },
    );
  }

  Widget _buildDurationText(){
    String all = PlayDateUtils.formatHMS(widget.videoPlayInfoModel.allDuration);
    return Text(
      all,
      style: TextStyle(
        fontSize: 16.wMin,
        color: Color(0xff61646A),
      ),
    );
  }

  Widget _buildPositionText(){
    String position = PlayDateUtils.formatHMS(widget.videoPlayInfoModel.positionDuration);
    return Text(
      position,
      style: TextStyle(
        fontSize: 16.wMin,
        color: Color(0xff61646A),
      ),
    );
  }

  /// 播放位置进度条
  Widget _buildPositionProgressWidget(double allWidth){
    double percentage = 0;
    if(widget.videoPlayInfoModel.allDuration.inMilliseconds != 0){
      if(_starPanPosition){
        percentage = (_positionDuration.inMilliseconds / widget.videoPlayInfoModel.allDuration.inMilliseconds);
      }else{
        percentage = (widget.videoPlayInfoModel.positionDuration.inMilliseconds / widget.videoPlayInfoModel.allDuration.inMilliseconds);
      }
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (details) {
          _starPanPosition = true;
          double currentX = details.localPosition.dx;
          double updatePercentage = (currentX / allWidth).clamp(0.0, 1.0);
          Duration positionDuration = widget.videoPlayInfoModel.allDuration * updatePercentage;
          _positionDuration = positionDuration;
          if(mounted) setState(() {});
          widget.onStartMove?.call();
        },
        onTapUp: (details) {
          widget.state.widget.controller.player.seek(_positionDuration);
          _starPanPosition = false;
          if(mounted) setState(() {});
          widget.onEndMove?.call();
        },
        onTapCancel: () {
          widget.state.widget.controller.player.seek(_positionDuration);
          _starPanPosition = false;
          if(mounted) setState(() {});
          widget.onEndMove?.call();
        },
        child: Container(
          height: 30.wMin,
          alignment: Alignment.centerLeft,
          color: Colors.transparent,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                alignment: Alignment.centerLeft,
                child: Container(
                  height: _starPanPosition ? 16.wMin : 10.wMin,
                  width: allWidth * percentage,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16.wMin),
                    color: Color(0xff0EA5E9),
                  ),
                ),
              ),
              Positioned(
                left: (allWidth * percentage - 20.wMin),
                child: GestureDetector(
                  onPanStart: (details) {
                    _starPanPosition = true;
                    if(mounted) setState(() {});
                    widget.onStartMove?.call();
                  },
                  onPanUpdate: (details) {
                    final RenderBox? renderBox = _progressKey.currentContext?.findRenderObject() as RenderBox?;
                    if(renderBox == null) return;
                    final localOffset = renderBox.globalToLocal(details.globalPosition);
                    double currentX = localOffset.dx;
                    double updatePercentage = (currentX / allWidth).clamp(0.0, 1.0);
                    _positionDuration = widget.videoPlayInfoModel.allDuration * updatePercentage;
                    if(mounted) setState(() {});
                  },
                  onPanEnd: (details) async{
                    await widget.state.widget.controller.player.seek(_positionDuration);
                    _starPanPosition = false;
                    if(mounted) setState(() {});
                    widget.onEndMove?.call();
                  },
                  child: Container(
                    padding: EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.transparent,
                    ),
                    child: Container(
                      width: _starPanPosition ? 30.wMin : 20.wMin,
                      height: _starPanPosition ? 30.wMin : 20.wMin,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xff0EA5E9),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 缓冲进度条
  Widget _buildBufferProgressWidget(double allWidth){
    double percentage = 0;
    if(widget.videoPlayInfoModel.allDuration.inMilliseconds != 0){
      percentage = (widget.videoPlayInfoModel.bufferDuration.inSeconds / widget.videoPlayInfoModel.allDuration.inSeconds);
    }
    return Container(
      height: _starPanPosition ? 16.wMin : 10.wMin,
      width: allWidth * percentage,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.wMin),
        color: Colors.white.withValues(alpha: 0.2),
      ),
    );
  }

  /// 进度条背景
  Widget _buildOverallProgressWidget(){
    return Container(
      height: _starPanPosition ? 16.wMin : 10.wMin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.wMin),
        color: Colors.white.withValues(alpha: 0.48 * 0.4),
      ),
    );
  }

  
}