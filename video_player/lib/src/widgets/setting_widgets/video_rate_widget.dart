import 'package:flutter/material.dart';
import 'package:video_player/src/utils/size_utils.dart';

class VideoRateWidget extends StatelessWidget {
  const VideoRateWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.wMin, vertical: 5.wMin),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.black.withValues(alpha: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8.wMin,
        children: [
           Icon(Icons.play_arrow, color: Colors.white, size: 32.wMin),
           Text(
            "快进中",
            style: TextStyle(
              color: Colors.white,
              fontSize: 24.wMin,
            ),
           )
        ],
      ),
    );
  }
}