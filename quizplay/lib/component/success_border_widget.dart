import 'package:flutter/material.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../models/quiz_play_style.dart';

class SuccessBorderWidget extends StatelessWidget {
  final double width;
  final double height;
  final Widget child;
  final double borderRadius;
  final bool showSuccessBorder;
  final double? successBorderWidth;
  final Color? successBorderColor;
  const SuccessBorderWidget({
    super.key, 
    required this.width, 
    required this.height, 
    this.showSuccessBorder = false, 
    required this.child,
    this.borderRadius = 32,
    this.successBorderWidth,
    this.successBorderColor,
  });

  @override
  Widget build(BuildContext context) {
    final QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          child,
          Visibility(
            visible: showSuccessBorder,
            child: IgnorePointer(
              ignoring: true,
              child: Container(
                width: width,
                height: height,
                alignment: Alignment.topRight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius),
                  border: Border.all(width: successBorderWidth??8.wMin, color: successBorderColor??quizPlayStyle.cFeedbackSuccessBorder),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      top: -1.wMin,
                      right: -1.wMin,
                      child: Container(
                        width: 80.wMin,
                        height: 80.wMin,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(borderRadius / 2),
                            topRight: Radius.circular(borderRadius / 2),
                          ),
                          color: successBorderColor??quizPlayStyle.cFeedbackSuccessBorder,
                        ),
                        child: Image.asset(
                          "assets/images/icon_vector.png",
                          package: "quiz_play",
                          width: 40.wMin,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}