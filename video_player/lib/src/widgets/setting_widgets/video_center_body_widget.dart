import 'package:flutter/material.dart';
import 'package:video_player/src/utils/size_utils.dart';

import 'icon_button_widget.dart';
import 'video_rate_widget.dart';

class VideoCenterBodyWidget extends StatefulWidget {
  final bool playing;
  final bool showSetting;
  final void Function()? onBack;
  final void Function()? onAdd;
  final void Function()? onPlay;
  final void Function()? onBodyTap;
  final void Function()? onBodyDoubleTap;
  final void Function()? onBodyLongPressStart;
  final void Function()? onBodyLongPressEnd;
  const VideoCenterBodyWidget({
    super.key, 
    required this.playing,
    required this.showSetting, 
    this.onBack, 
    this.onAdd, 
    this.onPlay,
    this.onBodyTap,
    this.onBodyDoubleTap,
    this.onBodyLongPressStart,
    this.onBodyLongPressEnd,
  });

  @override
  State<VideoCenterBodyWidget> createState() => _VideoCenterBodyWidgetState();
}

class _VideoCenterBodyWidgetState extends State<VideoCenterBodyWidget> {
  /// 显示倍速
  bool showRate = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onBodyTap,
      onDoubleTap: widget.onBodyDoubleTap,
      onLongPressStart: (details) {
        if(!widget.playing) return;
        showRate = true;
        if(mounted) setState(() {});
        widget.onBodyLongPressStart?.call();
      },
      onLongPressEnd: (details) {
        if(!widget.playing) return;
        showRate = false;
        if(mounted) setState(() {});
        widget.onBodyLongPressEnd?.call();
      },
      
      child: Container(
        width: double.infinity,
        height: double.infinity,
        alignment: Alignment.center,
        color: Colors.transparent,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(),
 
            Positioned(
              top: 120.wMin,
              child: AnimatedOpacity(
                opacity: showRate ? 1 : 0,
                duration: const Duration(milliseconds: 100),
                child: VideoRateWidget(),
              ),
            ),
           
        
            AnimatedOpacity(
              duration: const Duration(milliseconds: 100),
              opacity: widget.showSetting ? 1 : 0,
              child: IgnorePointer(
                ignoring: !widget.showSetting,
                child: Row(
                  spacing: 80.wMin,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButtonWidget(
                      img: "assets/images/back_15s.png",
                      imgSize: 40.wMax,
                      imgTapSize: 40.wMax,
                      boxSize: 70.wMax,
                      onTap: widget.onBack,
                    ),
                    IconButtonWidget(
                      img: widget.playing ? "assets/images/pause.png" : "assets/images/play.png",
                      imgSize: 70.wMax,
                      imgTapSize: 70.wMax,
                      boxSize: 140.wMax,
                      onTap: widget.onPlay,
                    ),
                    IconButtonWidget(
                      img: "assets/images/add_15s.png",
                      imgSize: 40.wMax,
                      imgTapSize: 40.wMax,
                      boxSize: 70.wMax,
                      onTap: widget.onAdd,
                    ),
                  ],
                ),
              ),
            ),

            
          ],
        ),
      ),
    );
  }
}