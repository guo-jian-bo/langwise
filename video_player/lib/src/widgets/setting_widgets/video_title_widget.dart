

import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:video_player/src/utils/size_utils.dart';
import 'package:video_player/src/widgets/setting_widgets/icon_button_widget.dart';

import '../../models/video_play_info_model.dart';
import '../../utils/fullscreen_utils.dart';
import 'volume_progress_widget.dart';

class VideoTitleWidget extends StatefulWidget {
  final void Function()? onStartMove;
  final void Function()? onEndMove;
  final VideoPlayInfoModel videoPlayInfoModel;
  final VideoState state;
  
  const VideoTitleWidget({
    super.key, 
    this.onStartMove, 
    this.onEndMove, 
    required this.videoPlayInfoModel,
    required this.state, 
  });

  @override
  State<VideoTitleWidget> createState() => _VideoTitleWidgetState();
}

class _VideoTitleWidgetState extends State<VideoTitleWidget> {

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

    double paddingTop = 0;
    if(FullScreenUtils.instance.isFullScreen) {
      paddingTop = MediaQuery.of(context).padding.top;
    }

    return Container(
      height: 140.wMin + paddingTop,
      padding: EdgeInsets.only(
        top: paddingTop,
        left: 84.wMin,
        right: 84.wMin,
      ),
      width: ScreenUtils().devSize.width,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.8),
            Colors.black.withValues(alpha: 0),
          ],
        ),
      ),
      child: Row(
        children: [
          IconButtonWidget(
            img: "assets/images/x.png",
            imgSize: 40.wMin,
            imgTapSize: 40.wMin,
            boxSize: 70.wMin,
            onTap: (){
              if(isFullscreen(context)){
                exitFullscreen(context);
              }else{
                Navigator.pop(context);
              }
            },
          ),
          const Spacer(),
          VolumeProgressWidget(
            onStartMove: widget.onStartMove,
            onEndMove: widget.onEndMove,
            videoPlayInfoModel: widget.videoPlayInfoModel,
            state: widget.state,
          ),
        
        ],
      ),
    );
  }


}