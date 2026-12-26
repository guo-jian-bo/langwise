import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/test_box_widget.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/models/quiz_play_style.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../models/quiz_model.dart';
import '../utils/language_text_utils.dart';

/// 完成后的提示
class CompleterTipsTextWidget extends StatelessWidget {
  const CompleterTipsTextWidget({super.key});

  @override
  Widget build(BuildContext context) {
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96.wMin,
            height: 96.wMin,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: style.cFeedbackInfoBackground,
            ),
            child: Image.asset(
              "assets/images/icon_congratulations.png",
              package: "quiz_play",
              width: 48.wMin,
              height: 48.wMin,
            ),
          ),
          SizedBox(height: 8.wMin),
          Text(
            "太棒啦！这个题目已完成！",
            style: TextStyle(
              color: style.cTextPrimary,
              fontSize: 32.wMin,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 16.wMin),
          Text.rich(
            textAlign: TextAlign.center,
            TextSpan(
              style: TextStyle(
                color: style.cTextPrimary,
                fontSize: 24.wMin,
                fontWeight: FontWeight.w400,
              ),
              children: [
                const TextSpan(text: "你可以点击左侧每个填空内的 "),
                WidgetSpan(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 4.wMin),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2.wMin),
                      color: style.cSurfaceQuaternary,
                    ),
                    child: Text(
                      "解析",
                      style: TextStyle(
                        fontSize: 22.wMin,
                        color: style.cTextSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
                const TextSpan(text: " 按钮，\n查看答案和详细解释。"),
              ],
            ),
          ),
          SizedBox(height: 16.wMin),
          Text.rich(TextSpan(
            style: TextStyle(
              color: style.cTextPrimary,
              fontSize: 24.wMin,
              fontWeight: FontWeight.w400,
            ),
            children: [
              const TextSpan(text: "点击下方的 "),
              WidgetSpan(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 4.wMin),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2.wMin),
                    color: style.cSurfaceInfo,
                  ),
                  child: Text(
                    "完成",
                    style: TextStyle(
                      fontSize: 22.wMin,
                      color: style.cInverseTextLight,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
              const TextSpan(text: " 按钮，前往下一个挑战吧！"),
            ],
          )),
        ],
      ),
    );
  }
}

class AnswerAnalysisWidget extends StatelessWidget {
  final String? correctAnswer;
  final List<QuizModelOptionsExplanation?>? answerAnalysis;
  final void Function()? onClose;
  final double? width;
  final double? height;
  final double? maxHeight;
  final double? boxMaxHeight;
  /// 蒙层区域的测试 id。
  final String? overlayTestId;

  /// 蒙层区域的测试语义文案。
  final String? overlayTestLabel;

  /// 关闭按钮的测试 id。
  final String? closeTestId;

  /// 关闭按钮的测试语义文案。
  final String? closeTestLabel;

  /// 答案解析
  const AnswerAnalysisWidget({
    super.key,
    this.correctAnswer,
    this.answerAnalysis,
    this.onClose,
    this.width,
    this.height,
    this.maxHeight,
    this.boxMaxHeight,
    this.overlayTestId,
    this.closeTestId,
    this.overlayTestLabel,
    this.closeTestLabel,
  });

  @override
  Widget build(BuildContext context) {
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;

    List<QuizModelOptionsExplanation?> sortedGloss = LanguageTextUtils.sortLocalLangFirst(context, answerAnalysis ?? []);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 24.wMin),
      height: boxMaxHeight,
      color: style.cBgSolid.withValues(alpha: 0.6),
      alignment: Alignment.bottomCenter,
      child: (overlayTestId == null || overlayTestId!.isEmpty)
          ? GestureDetector(
              onTap: (){},
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: Container(
                  width: width,
                  height: height,
                  constraints: maxHeight != null
                      ? BoxConstraints(maxHeight: maxHeight!)
                      : null,
                  decoration: BoxDecoration(
                    color: style.cBgSolid,
                    borderRadius: BorderRadius.circular(16.wMin),
                    border: Border.all(color: style.cFeedbackSuccessBorder, width: 2.wMin),
                  ),

                  child: Stack(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: SingleChildScrollView(
                          key: ValueKey(correctAnswer),
                          padding: EdgeInsets.all(16.wMin),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: EdgeInsets.only(right: 68.wMin),
                                child: Text(
                                  "答案解析：${correctAnswer ?? ""}",
                                  style: TextStyle(
                                    color: style.cFeedbackSuccessText,
                                    fontSize: 32.wMin * style.fontSizeMultiple,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              SizedBox(height: 6.wMin),

                              ListView.separated(
                                itemCount: sortedGloss.length,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                separatorBuilder: (context, index) {
                                  return Container(
                                    padding: EdgeInsets.symmetric(vertical: 8.wMin),
                                    alignment: Alignment.centerLeft,
                                    child: DottedBorder(
                                      color: style.cTextSecondary,
                                      strokeWidth: 1.wMin,
                                      padding: EdgeInsets.zero,
                                      dashPattern: [8.wMin, 6.wMin],
                                      customPath: (size) => Path()
                                      ..moveTo(0, size.height)
                                      ..relativeLineTo(size.width, 0),
                                      child: SizedBox(height: 1.wMin, width: 136.wMin),
                                    ),
                                  );
                                },
                                itemBuilder: (context, index) {
                                  return Text(
                                    sortedGloss[index]?.text ?? "",
                                    style: TextStyle(
                                      color: index == 0 ? style.cTextPrimary : style.cTextSecondary,
                                      fontSize: 32.wMin * style.fontSizeMultiple,
                                      fontWeight: index == 0 ? FontWeight.w500 : FontWeight.w400,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 8.wMin,
                        top: 8.wMin,
                        child: TapScaleWidget(
                          onTap: onClose,
                          testId: closeTestId,
                          testLabel: closeTestLabel,
                          child: Container(
                            width: 56.wMin,
                            height: 56.wMin,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: style.cSurfaceTertiary,
                            ),
                            child: Icon(Icons.close,
                                color: style.cTextTertiary, size: 32.wMin),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : TestBoxWidget(
              id: overlayTestId!,
              label: overlayTestLabel,
              child: GestureDetector(
                onTap: (){},
                child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: Container(
            width: width,
            height: height,
            constraints: maxHeight != null
                ? BoxConstraints(maxHeight: maxHeight!)
                : null,
            decoration: BoxDecoration(
              color: style.cBgSolid,
              borderRadius: BorderRadius.circular(16.wMin),
              border: Border.all(color: style.cFeedbackSuccessBorder, width: 2.wMin),
            ),
        
            child: Stack(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: SingleChildScrollView(
                    key: ValueKey(correctAnswer),
                    padding: EdgeInsets.all(16.wMin),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.only(right: 68.wMin),
                          child: Text(
                            "答案解析：${correctAnswer ?? ""}",
                            style: TextStyle(
                              color: style.cFeedbackSuccessText,
                              fontSize: 32.wMin * style.fontSizeMultiple,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        SizedBox(height: 6.wMin),
                        
                        ListView.separated(
                          itemCount: sortedGloss.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          separatorBuilder: (context, index) {
                            return Container(
                              padding: EdgeInsets.symmetric(vertical: 8.wMin),
                              alignment: Alignment.centerLeft,
                              child: DottedBorder(
                                color: style.cTextSecondary,
                                strokeWidth: 1.wMin,
                                padding: EdgeInsets.zero,
                                dashPattern: [8.wMin, 6.wMin],
                                customPath: (size) => Path()
                                ..moveTo(0, size.height)
                                ..relativeLineTo(size.width, 0),
                                child: SizedBox(height: 1.wMin, width: 136.wMin),
                              ),
                            );
                          },
                          itemBuilder: (context, index) {
                            return Text(
                              sortedGloss[index]?.text ?? "",
                              style: TextStyle(
                                color: index == 0 ? style.cTextPrimary : style.cTextSecondary,
                                fontSize: 32.wMin * style.fontSizeMultiple,
                                fontWeight: index == 0 ? FontWeight.w500 : FontWeight.w400,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: 8.wMin,
                  top: 8.wMin,
                  child: TapScaleWidget(
                    onTap: onClose,
                    testId: closeTestId,
                    testLabel: closeTestLabel,
                    child: Container(
                      width: 56.wMin,
                      height: 56.wMin,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: style.cSurfaceTertiary,
                      ),
                      child: Icon(Icons.close,
                          color: style.cTextTertiary, size: 32.wMin),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
            ),
    );
  }
}
