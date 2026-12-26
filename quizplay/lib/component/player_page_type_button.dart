import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../utils/config.dart';
import 'tap_scale_widget.dart';

class PlayerPageTypeButton extends StatelessWidget {
  /// 当前页面类型按钮的测试 id。
  final String? testId;

  /// 当前页面类型按钮的测试语义文案。
  final String? testLabel;

  const PlayerPageTypeButton({super.key, this.testId, this.testLabel});

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        return TapScaleWidget(
          onTap: () {
            QuizPlayConfig.of(context).listener?.onPageTypeTap?.call(context);
          },
          testId: testId,
          testLabel: testLabel,
          scale: 1.05,
          child: Container(
            height: 56.wMin,
            width: 136.wMin,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: QuizPlayConfig.of(context).quizPlayStyle.cSurfaceLayerDarken,
              border: Border.all(width: 1.2.wMin, color: const Color(0xffF472B6)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  margin: EdgeInsets.only(right: 12.wMin),
                  child: ShaderMask(
                    shaderCallback: (Rect bounds) {
                      return const LinearGradient(
                        colors: [Color(0xffF472B6), Color(0xffF43F5E)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ).createShader(bounds);
                    },
                    child: SvgPicture.asset(
                      'assets/letter_svg/lian.svg',
                      package: 'quiz_play',
                      width: 32.wMin,
                    ),
                  ),
                ),
                ShaderMask(
                  shaderCallback: (Rect bounds) {
                    return const LinearGradient(
                      colors: [Color(0xffF472B6), Color(0xffF43F5E)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ).createShader(bounds);
                  },
                  child: Text(
                    '练',
                    style: TextStyle(
                      fontSize: 28.wMin,
                      fontWeight: FontWeight.w500,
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
