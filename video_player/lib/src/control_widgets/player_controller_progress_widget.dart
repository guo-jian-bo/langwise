
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:ui_essentials/ui_essentials.dart';

import 'player_controller_widget.dart';

class PlayerControllerProgressWidget extends StatefulWidget {
  /// 样式
  final PlayerControllerStyle style;
  final PlayerControllerConfig playerConfig;
  final int seekPositionMs;
  final void Function(double)? onChangeStart;
  final void Function(double)? onChangeEnd;
  final void Function(double)? onChanged;

  /// 播放进度条
  const PlayerControllerProgressWidget({
    super.key, 
    required this.style,
    required this.playerConfig, 
    required this.seekPositionMs,
    this.onChangeStart,
    this.onChangeEnd,
    this.onChanged,
  });

  @override
  State<PlayerControllerProgressWidget> createState() => _PlayerControllerProgressWidgetState();
}

class _PlayerControllerProgressWidgetState extends State<PlayerControllerProgressWidget> {
  

  @override
  Widget build(BuildContext context) {
    if(widget.playerConfig.isABRepeat){
      return _buildABWidget();
    }
    return _buildOrdinaryWidget();
  }

  /// 普通模式进度条
  Widget _buildOrdinaryWidget(){
    final int durationMs = widget.playerConfig.duration?.inMilliseconds??0;
    final int maxMs = durationMs <= 0 ? 1 : durationMs;
    final double currentValue = widget.seekPositionMs.clamp(0, maxMs).toDouble();

    return Container(
      height: 44.wMin,
      padding: EdgeInsets.only(
        left: 100.wMin,
        right: 100.wMin,
      ),
      child: SliderTheme(
        data: SliderThemeData(
          trackHeight: 6.wMin,
          thumbShape: RoundSliderThumbShape(enabledThumbRadius: 14.wMin),
          overlayShape: SliderComponentShape.noOverlay,
          tickMarkShape: SliderTickMarkShape.noTickMark,
        ),
        child: Slider(
          value: currentValue,
          max: maxMs.toDouble(),
          activeColor: widget.style.cSurfaceBrand,
          inactiveColor: widget.style.cSurfaceLayerElevated,
          onChangeStart: (val) {
            widget.onChangeStart?.call(val);
          },
          onChanged: (value) {
            widget.onChanged?.call(value);
          },
          onChangeEnd: (val) {
            widget.onChangeEnd?.call(val);
          },
        ),
      ),
    );
  }

  /// AB复读模式进度条
  Widget _buildABWidget(){
    final int durationMs = widget.playerConfig.duration?.inMilliseconds??0;
    final int safeDurationMs = durationMs <= 0 ? 1 : durationMs;
    final int abStartMs = widget.playerConfig.abRepeatStartPosition.inMilliseconds;
    final int abEndMs = widget.playerConfig.abRepeatEndPosition.inMilliseconds;

    final double sliderMin = _minToDouble(abStartMs, abEndMs);
    final double sliderMax = _maxToDouble(abStartMs, abEndMs);
    final double currentValue = widget.seekPositionMs.toDouble().clamp(sliderMin, sliderMax);

    return Container(
      height: 44.wMin,
      padding: EdgeInsets.only(
        left: 100.wMin,
        right: 100.wMin,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const double markerLineWidth = 2;
          final double markerTotalWidth = markerLineWidth * 2;
          final double maxTrackWidth = (constraints.maxWidth - markerTotalWidth).clamp(0.0, constraints.maxWidth);

          double activeTrackWidth = 0;
          if (sliderMax > sliderMin && safeDurationMs > 0) {
            final double ratio = (sliderMax - sliderMin) / safeDurationMs;
            activeTrackWidth = (maxTrackWidth * ratio).clamp(0.0, maxTrackWidth);
          }

          double leftOffset = 0;
          if (sliderMax > sliderMin && safeDurationMs > 0) {
            final double startRatio = sliderMin / safeDurationMs;
            leftOffset = maxTrackWidth * startRatio;
            final double groupWidth = activeTrackWidth + markerTotalWidth;
            if (leftOffset + groupWidth > constraints.maxWidth) {
              leftOffset = constraints.maxWidth - groupWidth;
            }
            if (leftOffset < 0) {
              leftOffset = 0;
            }
          }

          return Stack(
            alignment: Alignment.centerLeft,
            clipBehavior: Clip.none,
            children: [
              IgnorePointer(
                child: Container(
                  height: 6.wMin,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: widget.style.cSurfaceLayerElevated,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              if (activeTrackWidth > 0)
                Positioned(
                  left: leftOffset,
                  child: SizedBox(
                    width: activeTrackWidth + markerTotalWidth,
                    height: 44.wMin,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Positioned(
                          left: markerLineWidth,
                          right: markerLineWidth,
                          child: SliderTheme(
                            data: SliderThemeData(
                              trackHeight: 6.wMin,
                              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 14.wMin),
                              overlayShape: SliderComponentShape.noOverlay,
                              tickMarkShape: SliderTickMarkShape.noTickMark,
                            ),
                            child: Slider(
                              value: currentValue,
                              min: sliderMin,
                              max: sliderMax,
                              activeColor: widget.style.cSurfaceBrand,
                              inactiveColor: widget.style.cSurfaceLayerElevated.withValues(alpha: 0.6),
                              onChangeStart: (val) {
                                widget.onChangeStart?.call(val);
                              },
                              onChanged: (value) {
                                widget.onChanged?.call(value);
                              },
                              onChangeEnd: (val) {
                                widget.onChangeEnd?.call(val);
                              },
                            ),
                          ),
                        ),
                        Positioned(
                          left: 5.wMin,
                          child: _buildABMarkerLine(),
                        ),
                        Positioned(
                          right: 5.wMin,
                          child: _buildABMarkerLine(),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// 构建 AB 区间边界竖线标记。
  Widget _buildABMarkerLine() {

    return IgnorePointer(
      child: SizedBox(
        width: 10.wMin,
        height: 26.wMin,
        child: SvgPicture.asset(
          'assets/svg/icon_ab_div.svg',
          package: 'video_player',
          colorFilter: ColorFilter.mode(widget.style.cSurfaceBrand, BlendMode.srcIn),
        ),
      ),
    );
  }

  /// 返回两个整数中较小值（double）。
  double _minToDouble(int a, int b) {
    return (a <= b ? a : b).toDouble();
  }

  /// 返回两个整数中较大值（double）。
  double _maxToDouble(int a, int b) {
    return (a >= b ? a : b).toDouble();
  }


}



/// AB复读模式下的进度条
  // Widget _buildProgressBarAB(){
  //   QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;
  //   return Container(
  //     padding: EdgeInsets.symmetric(horizontal: 60.wMin),
  //     child: LayoutBuilder(
  //       builder: (context, constraints) {
  //         final Duration abStart = widget.abRepeatStartTime ?? Duration.zero;
  //         final Duration abEnd = widget.abRepeatEndTime ?? Duration.zero;
  //         final int totalMs = duration.inMilliseconds;
  
  //         // 保证 Slider 的 min <= max（对 AB 时间排序）
  //         final int abStartMs = abStart.inMilliseconds;
  //         final int abEndMs = abEnd.inMilliseconds;
  //         final double sliderMin = math.min(abStartMs, abEndMs).toDouble();
  //         final double sliderMax = math.max(abStartMs, abEndMs).toDouble();
  
  //         // 计算 A-B 间隙宽度（按有效区间比例），扣除两侧图标宽度
  //         double gapWidth = 0;
  //         if (totalMs > 0 && sliderMax > sliderMin) {
  //           final double iconsTotal = 32.wMin + 32.wMin;
  //           final double maxGap = constraints.maxWidth - iconsTotal;
  //           final double ratio = (sliderMax - sliderMin) / totalMs;
  //           gapWidth = maxGap * ratio;
  //           if (gapWidth < 0) gapWidth = 0;
  //           if (gapWidth > maxGap) gapWidth = maxGap;
  //         }
  
  //         final double current = position.inMilliseconds.toDouble();
  //         final double clampedValue = math.max(sliderMin, math.min(sliderMax, current));
  
  //         // 根据区间起点（较小值）和总时长计算整体控件的左侧偏移
  //         double leftOffset = 0;
  //         if (totalMs > 0 && sliderMax > sliderMin) {
  //           final double iconsTotal = 32.wMin + 32.wMin;
  //           final double maxGap = constraints.maxWidth - iconsTotal;
  //           final double startRatio = sliderMin / totalMs;
  //           leftOffset = maxGap * startRatio;
  
  //           // 边界保护
  //           final double groupWidth = gapWidth + iconsTotal;
  //           if (leftOffset + groupWidth > constraints.maxWidth) {
  //             leftOffset = constraints.maxWidth - groupWidth;
  //           }
  //           if (leftOffset < 0) {
  //             leftOffset = 0;
  //           }
  //         }
  
  //         return Container(
  //           height: 32.wMin,
  //           alignment: Alignment.center,
  //           child: Stack(
  //             alignment: Alignment.centerLeft,
  //             clipBehavior: Clip.none,
  //             children: [
  //               Container(
  //                 height: 8.wMin,
  //                 width: double.infinity,
  //                 decoration: BoxDecoration(
  //                   color: style.cSurfaceQuaternary,
  //                   borderRadius: BorderRadius.circular(4.wMin),
  //                 ),
  //               ),
  //               Visibility(
  //                 visible: gapWidth > 0,
  //                 child: Positioned(
  //                   left: leftOffset - 20,
  //                   child: Stack(
  //                     clipBehavior: Clip.none,
  //                     alignment: Alignment.centerLeft,
  //                     children: [
  //                       SizedBox(
  //                         width: gapWidth,
  //                         child: Visibility(
  //                           visible: gapWidth > 0,
  //                           child: SliderTheme(
  //                             data: SliderThemeData(
  //                               trackHeight: 8.wMin,
  //                               overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
  //                               thumbShape: RoundSliderThumbShape(
  //                                 enabledThumbRadius: 12.wMin,
  //                               ),
  //                             ),
  //                             child: Slider(
  //                               value: clampedValue,
  //                               min: sliderMin,
  //                               max: sliderMax,
  //                               activeColor: style.cBgBrand,
  //                               inactiveColor: style.cInverseTextLight.withValues(alpha: 0.5),
  //                               onChangeStart: (value) {
  //                                 isDragging = true;
  //                                 if(mounted) setState(() {});
  //                               },
  //                               onChanged: (value) {
  //                                 final int v = value.toInt();
  //                                 final int clamped = v < sliderMin ? sliderMin.toInt() : (v > sliderMax ? sliderMax.toInt() : v);
  //                                 position = Duration(milliseconds: clamped);
  //                                 if(mounted) setState(() {});
  //                               },
  //                               onChangeEnd: (value) {
  //                                 final int v = value.toInt();
  //                                 final int clamped = v < sliderMin ? sliderMin.toInt() : (v > sliderMax ? sliderMax.toInt() : v);
  //                                 position = Duration(milliseconds: clamped);
  //                                 seekTo(position);
  //                                 isDragging = false;
  //                                 if(mounted) setState(() {});
  //                               },
  //                             ),
  //                           ),
  //                         ),
  //                       ),
  //                       Positioned(
  //                         left: -18.wMin,
  //                         child: IgnorePointer(
  //                           child: Image.asset(
  //                             "assets/images/icon_repeat_a.png",
  //                             package: "quiz_play",
  //                             width: 32.wMin,
  //                             height: 32.wMin,
  //                           ),
  //                         ),
  //                       ),
  //                       Positioned(
  //                         right: -18.wMin,
  //                         child: IgnorePointer(
  //                           child: Image.asset(
  //                             "assets/images/icon_repeat_b.png",
  //                             package: "quiz_play",
  //                             width: 32.wMin,
  //                             height: 32.wMin,
  //                           ),
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ),
  //             ],
  //           ),
  //         );
  //       },
  //     ),
  //   );
  // }
