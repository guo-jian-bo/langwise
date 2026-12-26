import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/src/widgets/setting_widgets/video_center_body_widget.dart';

import '../../models/video_play_info_model.dart';
import '../../utils/size_utils.dart';
import 'video_bottom_widget.dart';
import 'video_title_widget.dart';

class VideoPlayerSettingWidget extends StatefulWidget {
  final VideoState state;
  final VideoPlayInfoModel videoPlayInfoModel;
  /// 设计图尺寸
  final Size designSize;
  const VideoPlayerSettingWidget({
    super.key, 
    required this.videoPlayInfoModel,
    required this.state,
    this.designSize = const Size(1920, 1080),
  });

  @override
  State<VideoPlayerSettingWidget> createState() => _VideoPlayerSettingWidgetState();
}

class _VideoPlayerSettingWidgetState extends State<VideoPlayerSettingWidget> {
  /// 显示设置
  bool showSetting = false;
  Timer? showSettingTimer;

  @override
  void initState() {
    super.initState();

    changeShowSetting();
  }

  @override
  void dispose() {
    super.dispose();
  }


  /// 隐藏显示设置界面
  Future<void> changeShowSetting() async{
    showSetting = !showSetting;
    if(mounted) setState(() {});
    if(showSetting){
      starShowSettingCountdown();
    }else{
      showSettingTimer?.cancel();
    }
  }

  /// 开启计时器 50秒后自动隐藏设置界面
  void starShowSettingCountdown(){
    showSettingTimer?.cancel();
    showSettingTimer = Timer(const Duration(seconds: 5), (){
      showSetting = false;
      if(mounted) setState(() {});
    });
  }

  /// 双击界面 暂停或播放
  Future<void> doubleTap() async{
    await widget.state.widget.controller.player.playOrPause();
    if(!widget.videoPlayInfoModel.playing){
      showSetting = true;
      showSettingTimer?.cancel();
    }else{
      starShowSettingCountdown();
    }
  }

  /// 点击播放按钮
  Future<void> play() async{
    showSetting = true;
    if(mounted) setState(() {});
    starShowSettingCountdown();
    await widget.state.widget.controller.player.playOrPause();
  }

  /// 快进15秒
  Future<void> fastForward() async{
    showSetting = true;
    if(mounted) setState(() {});
    starShowSettingCountdown();
    if((widget.videoPlayInfoModel.positionDuration + Duration(seconds: 15)) >= widget.videoPlayInfoModel.allDuration){
      await widget.state.widget.controller.player.seek(widget.videoPlayInfoModel.allDuration);
    }else{
      await widget.state.widget.controller.player.seek(widget.videoPlayInfoModel.positionDuration + Duration(seconds: 15));
    }
  }

  /// 快退15秒
  Future<void> fastBack() async{
    showSetting = true;
    if(mounted) setState(() {});
    starShowSettingCountdown();
    if((widget.videoPlayInfoModel.positionDuration - Duration(seconds: 15)).inMilliseconds <= 0){
      await widget.state.widget.controller.player.seek(Duration(seconds: 0));
    }else{
      await widget.state.widget.controller.player.seek(widget.videoPlayInfoModel.positionDuration - Duration(seconds: 15));
    }
  }

  @override
  void didUpdateWidget(covariant VideoPlayerSettingWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(widget.videoPlayInfoModel.completed){
      showSetting = true;
      if(mounted) setState(() {});
      // starShowSettingCountdown();
    }
  }

  @override
  Widget build(BuildContext context) {

    MediaQueryData mediaQueryData = MediaQuery.of(context);

    bool isLandscape = mediaQueryData.orientation == Orientation.landscape;

    double paddingBottom = 0;
    double paddingTop = 0;
    if(isLandscape) {
      paddingTop = mediaQueryData.padding.top;
      paddingBottom = mediaQueryData.padding.bottom;
    }

    return LayoutBuilder(
      builder: (context, constraints) {

        return GestureDetector(
      
          child: Container(
            color: Colors.transparent,
            child: Stack(
              alignment: Alignment.center,
              children: [

                VideoCenterBodyWidget(
                  playing: widget.videoPlayInfoModel.playing,
                  showSetting: showSetting,
                  onBodyTap: changeShowSetting,
                  onBodyLongPressStart: () async{
                    await widget.state.widget.controller.player.setRate(3.0);
                  },
                  onBodyLongPressEnd: () async{
                    await widget.state.widget.controller.player.setRate(1.0);
                  },
                  onBodyDoubleTap: doubleTap,
                  onPlay: play,
                  onBack: fastBack,
                  onAdd: fastForward,
                ),

                AnimatedPositioned(
                  top: showSetting ? 0 : (-150.wMin - paddingTop),
                  duration: const Duration(milliseconds: 100),
                  child: GestureDetector(
                    onTap: starShowSettingCountdown,
                    onDoubleTap: starShowSettingCountdown,
                    child: VideoTitleWidget(
                      state: widget.state,
                      videoPlayInfoModel: widget.videoPlayInfoModel,
                      onStartMove: () {
                        showSetting = true;
                        showSettingTimer?.cancel();
                      },
                      onEndMove: starShowSettingCountdown,
                    ),
                  ),
                ),

                AnimatedPositioned(
                  bottom: showSetting ? 0 : (-100 - 64.wMin - paddingBottom),
                  duration: const Duration(milliseconds: 100),
                  child: GestureDetector(
                    onTap: starShowSettingCountdown,
                    onDoubleTap: starShowSettingCountdown,
                    child: VideoBottomWidget(
                      showSetting: showSetting,
                      state: widget.state,
                      videoPlayInfoModel: widget.videoPlayInfoModel,
                      onStartMove: () {
                        showSetting = true;
                        showSettingTimer?.cancel();
                      },
                      onEndMove: starShowSettingCountdown,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }



  


  

  

  


}