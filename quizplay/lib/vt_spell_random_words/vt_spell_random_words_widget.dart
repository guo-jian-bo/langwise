import 'package:common_utils/common_utils.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/custom_painter/gradient_border_painter.dart';
import 'package:quiz_play/component/test_box_widget.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../utils/config.dart';
import 'vt_spell_random_words_data.dart';

class VtSpellRandomWordsWidget extends StatefulWidget {
  final int index;
  final VtSpellRandomWordsData spellRandomWordsData;
  final Future<bool> Function(int, VtSpellRandomWordsData)? onTap;
  final String? testId;

  const VtSpellRandomWordsWidget({super.key, required this.index, required this.spellRandomWordsData, this.onTap, this.testId});

  @override
  State<VtSpellRandomWordsWidget> createState() => _VtSpellRandomWordsWidgetState();
}

class _VtSpellRandomWordsWidgetState extends State<VtSpellRandomWordsWidget>
    with SafeSetStateMixin, SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  // 缩放动画对象
  late Animation<double> _scaleAnimation;

  late VtSpellRandomWordsData __vtImageMatchData;

  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    __vtImageMatchData = widget.spellRandomWordsData;
    _initAnimation();
  }

  @override
  Widget build(BuildContext context) {
    return ShakeAnimationWidget(
      duration: const Duration(milliseconds: 130),
      shakeOffset: 10,
      onControllerCreated: (controller) {
        _shakeController = controller;
        // 添加状态监听器
        _shakeController.addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            debugPrint("Animation completed!");
            _shakeController.reset();
          } else if (status == AnimationStatus.dismissed) {
            debugPrint("Animation dismissed!");
            _shakeController.reset();
            safeSetState(() {
              __vtImageMatchData.isSucceed = true;
            });
          }
        });
      },
      child: (widget.testId == null || widget.testId!.isEmpty)
          ? GestureDetector(
              onTap: () async {
                final bool? isSucceed = await widget.onTap?.call(widget.index, __vtImageMatchData);
                // 简化处理，假设 null 时视为 false
                if (ObjectUtil.isEmpty(isSucceed) || !isSucceed!) {
                  // 抖动动画
                  _shakeController.forward();
                }
              },
              child: AnimatedBuilder(
                animation: _scaleAnimation,
                builder: (BuildContext context, Widget? child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value,
                    child: child,
                  );
                },
                child: Container(
                  margin: EdgeInsets.only(left: (widget.index == 0) ? 0 : 20.wMin),
                  color: Colors.transparent,
                  child: CustomPaint(
                    painter: GradientBorderPainter(
                        strokeWidth: 1.3,
                        radius: BorderRadius.all(Radius.circular(Dimens.dn_16.wMin)),
                        gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: __vtImageMatchData.isSucceed
                                ? [
                                    Colors.white.withOpacity(0.4),
                                    Colors.white.withOpacity(0.0001),
                                    Colors.white.withOpacity(0.0001),
                                    Colors.white.withOpacity(0.1),
                                  ]
                                : [
                                    Colours.red_FF5F61.withOpacity(0.15), // 内圈颜色
                                    Colours.red_FF525D.withOpacity(0.38), // 外圈颜色
                                  ])),
                    child: Container(
                      width: Dimens.dn_117.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                      height: Dimens.dn_117.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Dimens.dn_16.wMin),
                        gradient: RadialGradient(
                            colors: __vtImageMatchData.isSucceed
                                ? [
                                    const Color(0xff808080).withOpacity(0.3),
                                    const Color(0xff808080).withOpacity(0.3),
                                  ]
                                : [
                                    Colours.red_FF5F61.withOpacity(0.15), // 内圈颜色
                                    Colours.red_FF525D.withOpacity(0.38), // 外圈颜色
                                  ]),
                        boxShadow: [
                          BoxShadow(
                            color: QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary.withValues(alpha:  0.3),
                            offset: const Offset(0, 3.5),
                            blurRadius: 13,
                          ),
                        ],
                      ),
                      child: Text(
                        __vtImageMatchData.title ?? '',
                        style: TextStyle(
                          color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                          fontSize: 86.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : TestBoxWidget(
              id: widget.testId!,
              label: __vtImageMatchData.title ?? '',
              child: GestureDetector(
                onTap: () async {
                  final bool? isSucceed = await widget.onTap?.call(widget.index, __vtImageMatchData);
                  // 简化处理，假设 null 时视为 false
                  if (ObjectUtil.isEmpty(isSucceed) || !isSucceed!) {
                    // 抖动动画
                    _shakeController.forward();
                  }
                },
                child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (BuildContext context, Widget? child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: child,
            );
          },
          child: Container(
            margin: EdgeInsets.only(left: (widget.index == 0) ? 0 : 20.wMin),
            color: Colors.transparent,
            child: CustomPaint(
              painter: GradientBorderPainter(
                  strokeWidth: 1.3,
                  radius: BorderRadius.all(Radius.circular(Dimens.dn_16.wMin)),
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: __vtImageMatchData.isSucceed
                          ? [
                              Colors.white.withOpacity(0.4),
                              Colors.white.withOpacity(0.0001),
                              Colors.white.withOpacity(0.0001),
                              Colors.white.withOpacity(0.1),
                            ]
                          : [
                              Colours.red_FF5F61.withOpacity(0.15), // 内圈颜色
                              Colours.red_FF525D.withOpacity(0.38), // 外圈颜色
                            ])),
              child: Container(
                width: Dimens.dn_117.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                height: Dimens.dn_117.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Dimens.dn_16.wMin),
                  gradient: RadialGradient(
                      colors: __vtImageMatchData.isSucceed
                          ? [
                              const Color(0xff808080).withOpacity(0.3),
                              const Color(0xff808080).withOpacity(0.3),
                            ]
                          : [
                              Colours.red_FF5F61.withOpacity(0.15), // 内圈颜色
                              Colours.red_FF525D.withOpacity(0.38), // 外圈颜色
                            ]),
                  boxShadow: [
                    BoxShadow(
                      color: QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary.withValues(alpha:  0.3),
                      offset: const Offset(0, 3.5),
                      blurRadius: 13,
                    ),
                  ],
                ),
                child: Text(
                  __vtImageMatchData.title ?? '',
                  style: TextStyle(
                    color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                    fontSize: 86.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
            ),
    );
  }

  void _initAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // 交错动画
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween:
            Tween(begin: 0.0, end: 1.1).chain(CurveTween(curve: const Interval(0.0, 0.8, curve: Curves.easeOut))),
        weight: 7,
      ),
      TweenSequenceItem(
        tween:
            Tween(begin: 1.1, end: 0.9).chain(CurveTween(curve: const Interval(0.8, 0.9, curve: Curves.easeOut))),
        weight: 2,
      ),
      TweenSequenceItem(
        tween:
            Tween(begin: 0.9, end: 1.0).chain(CurveTween(curve: const Interval(0.9, 1.0, curve: Curves.easeOut))),
        weight: 1,
      ),
    ]).animate(_animationController);

    _animationController.forward();
  }

  @override
  void didUpdateWidget(covariant VtSpellRandomWordsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    __vtImageMatchData = widget.spellRandomWordsData;
    if (oldWidget.spellRandomWordsData != widget.spellRandomWordsData) {
      _animationController.reset();
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}
