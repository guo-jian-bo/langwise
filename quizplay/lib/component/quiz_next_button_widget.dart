
import 'package:flutter/material.dart';
import 'package:lib_common/utils/optimize_utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../models/quiz_play_style.dart';
import '../utils/config.dart';
import 'tap_scale_widget.dart';

class QuizNextButtonWidget extends StatelessWidget {
  /// 点击回调。
  final void Function()? onTap;

  /// 是否禁用。
  final bool isDisabled;

  /// 下一步按钮测试 id。
  final String? testId;

  /// 下一步按钮测试语义文案。
  final String? testLabel;
  

  /// 创建下一步按钮组件。
  const QuizNextButtonWidget({super.key, this.onTap, this.isDisabled = false, this.testId, this.testLabel,});

  @override
  Widget build(BuildContext context) {

    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    return IgnorePointer(
      ignoring: isDisabled,
      child: FutureBuilder(
        initialData: false,
        future: Future.delayed(const Duration(milliseconds: 300), (){
          return true;
        }),
        builder: (context, snapshot) {
          return AnimatedOpacity(
            opacity: snapshot.data ?? false ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: TapScaleWidget(
              scale: 1.01,
              testId: testId,
              testLabel: testLabel,
              onTap: OptimizeUtils.noneThrottle(() {
                onTap?.call();
              }, 500),
              child: AnimatedContainer(
                height: 88.wMin,
                width: 220.wMin,
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: quizPlayStyle.cBgPrimary,
                  border: Border.all(
                    color: isDisabled ? quizPlayStyle.cBorderDefault : quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.2),
                    width: 1.wMin,
                  ),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: isDisabled ? quizPlayStyle.cSurfaceLayerElevated : quizPlayStyle.cSurfaceBrand.withValues(alpha: 0.12),
                ),
                child: Text(
                  "下一个练习",
                  style: TextStyle(
                    fontSize: 28.wMin,
                    color: isDisabled ? quizPlayStyle.cTextDisabled : quizPlayStyle.cSurfaceBrand,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
