import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../models/video_play_info_model.dart';
import '../../utils/size_utils.dart';

class VolumeProgressWidget extends StatefulWidget {
  final void Function()? onStartMove;
  final void Function()? onEndMove;
  final VideoPlayInfoModel videoPlayInfoModel;
  final VideoState state;
  const VolumeProgressWidget({
    super.key, 
    this.onStartMove, 
    this.onEndMove, 
    required this.videoPlayInfoModel, 
    required this.state, 
  });

  @override
  State<VolumeProgressWidget> createState() => _VolumeProgressWidgetState();
}

class _VolumeProgressWidgetState extends State<VolumeProgressWidget> {

  bool _starMove = false;

  /// 音量 0.0 - 100.0
  double _volume = 100.0;

  @override
  void initState() {
    super.initState();
    _volume = widget.videoPlayInfoModel.playerVolume;
  }

  @override
  void dispose() {
    super.dispose();
  }


  /// 设置音量
  Future<void> _setVolume() async{
    await widget.state.widget.controller.player.setVolume(_volume);
  }


  @override
  Widget build(BuildContext context) {
    double allWidth = 300.wMin;

    String volumeImg = "assets/images/volume1.png";
    if(_volume == 0){
      volumeImg = "assets/images/volume0.png";
    }else if(_volume < 50){
      volumeImg = "assets/images/volume1.png";
    }else if(_volume == 100){
      volumeImg = "assets/images/volume2.png";
    }

    return AnimatedScale(
      duration: const Duration(milliseconds: 100),
      scale: _starMove ? 1.05 : 1,
      child: Row(
        spacing: 6,
        children: [
      
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onPanStart: (details) {
                _starMove = true;
                if(mounted) setState(() {});
                widget.onStartMove?.call();
              },
              onPanUpdate: (details) {
                double currentX = details.localPosition.dx;
                double updatePercentage = (currentX / allWidth).clamp(0.0, 1.0);
                _volume = updatePercentage * 100;
                if(mounted) setState(() {});
                _setVolume();
              },
              onPanEnd: (details) {
                _starMove = false;
                if(mounted) setState(() {});
                widget.onEndMove?.call();
              },
              child: Container(
                height: 50.wMin,
                width: allWidth,
                color: Colors.transparent,
                alignment: Alignment.centerLeft,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 100),
                    height: _starMove ? 20.wMin : 10.wMin,
                    width: allWidth,
                    color: Colors.white.withValues(alpha: 0.48),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: allWidth * (_volume / 100),
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
      
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 100),
            child: Image.asset(
              volumeImg,
              package: "video_player",
              key: ValueKey(volumeImg),
              width: 24.wMin,
              height: 24.wMin,
            ),
          ),
      
        ],
      ),
    );
  }


}