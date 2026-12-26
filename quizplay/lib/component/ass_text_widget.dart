

import 'package:flutter/material.dart';
import '../utils/karaoke_subtitles_utils.dart';


class AssTextWidget extends StatefulWidget {
  final List<AssSubtitle>? assData;
  final String text;
  final TextStyle? style;
  const AssTextWidget({
    super.key, 
    this.assData,
    required this.text, 
    this.style, 
  });

  @override
  State<AssTextWidget> createState() => _AssTextWidgetState();
}

class _AssTextWidgetState extends State<AssTextWidget> {



  @override
  Widget build(BuildContext context) {
    if((widget.assData??[]).isEmpty){
      return Text(
        widget.text,
        style: widget.style,
      );
    }
    return Text.rich(
      TextSpan(
        style: widget.style,
        children: List.generate(widget.assData!.length, (index){
          final style = (widget.style ?? const TextStyle()).copyWith(
            color: widget.assData![index].isRead
                ? Colors.white
                : const Color(0xFF9A9A9A),
          );
          return WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.assData![index].leftSpace,
                  style: style,
                ),
                Text(
                  widget.assData![index].text,
                  style: style,
                ),
                Text(
                  widget.assData![index].rightSpace,
                  style: style,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}