

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'dart:math' as math;
import '../models/quiz_play_style.dart';
import '../utils/date_format_util.dart';

class AudioControlWidget extends StatefulWidget {
  final AudioPlayerEx audioPlayerEx;
  final double initSpeed;
  /// 倍速按钮测试 id。
  final String? speedButtonTestId;
  /// 播放暂停按钮测试 id。
  final String? playPauseButtonTestId;
  /// 快退按钮测试 id。
  final String? rewindButtonTestId;
  /// 快进按钮测试 id。
  final String? fastForwardButtonTestId;
  /// 倍速项测试 id 前缀。
  final String? speedItemTestIdPrefix;
  
  /// AB复读开始时间
  final Duration? abRepeatStartTime;

  /// AB复读结束时间
  final Duration? abRepeatEndTime;

  /// 音频播放控制
  const AudioControlWidget({
    super.key, 
    required this.audioPlayerEx, 
    this.initSpeed = 1.0,
    this.abRepeatStartTime,
    this.abRepeatEndTime,
    this.speedButtonTestId,
    this.playPauseButtonTestId,
    this.rewindButtonTestId,
    this.fastForwardButtonTestId,
    this.speedItemTestIdPrefix,
  });

  @override
  State<AudioControlWidget> createState() => _AudioControlWidgetState();
}

class _AudioControlWidgetState extends State<AudioControlWidget> {
  /// 当前倍速
  double speed = 1.0;

  /// 音频总时长
  Duration duration = Duration.zero;

  /// 音频当前播放进度
  Duration position = Duration.zero;

  /// 播放状态
  bool isPlaying = false;

  /// 是否显示倍速列表
  bool showSpeedList = false;

  /// 是否正在拖动进度条
  bool isDragging = false;

  @override
  void initState() {
    super.initState();
    speed = widget.initSpeed;
    _initAudio();
  }


  Future<void> _initAudio() async {
    widget.audioPlayerEx.onPositionChanged.listen((event) {
      if(!isDragging){
        position = event;
      }
      
      if(duration.inMilliseconds == 0){
        widget.audioPlayerEx.getDuration().then((value) {
          duration = value??Duration.zero;
          if(mounted) setState(() {});
        });
      }
      if(mounted) setState(() {});
    });

    widget.audioPlayerEx.onPlayerStateChanged.listen((event) {
      isPlaying = event == PlayerState.playing;
      if(mounted) setState(() {});
    });
  }

  /// 跳转进度
  Future<void> seekTo(Duration duration) async{
    if(duration.inMilliseconds < 0){
      duration = Duration.zero;
    }
    if(duration.inMilliseconds > duration.inMilliseconds){
      duration = duration;
    }
    await widget.audioPlayerEx.seek(duration);
  }


  @override
  Widget build(BuildContext context) {
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.bottomCenter,
      child: Column(
        children: [
          _buildSpeedList(),
          Row(
            children: [
              Text(
               DateFormatUtil.convertSecondsToMinSec(position.inSeconds),
                style: TextStyle(
                  color: style.cTextSecondary,
                  fontSize: 22.wMin,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Expanded(
                child: widget.abRepeatStartTime != null && widget.abRepeatEndTime != null ? _buildProgressBarAB() : _buildProgressBar(),
              ),
              // Expanded(
              //   child: _buildProgressBar(),
              // ),
              Text(
               DateFormatUtil.convertSecondsToMinSec(duration.inSeconds),
                style: TextStyle(
                  color: style.cTextSecondary,
                  fontSize: 22.wMin,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.wMin),
          Row(
            children: [
              _buildSpeedButton(),
              Expanded(child: _buildPlayPauseButton()),
              SizedBox(width: 48.wMin),
            ],
          ),
      
        ],
      ),
    );
  }

  /// AB复读模式下的进度条
  Widget _buildProgressBarAB(){
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 60.wMin),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final Duration abStart = widget.abRepeatStartTime ?? Duration.zero;
          final Duration abEnd = widget.abRepeatEndTime ?? Duration.zero;
          final int totalMs = duration.inMilliseconds;
  
          // 保证 Slider 的 min <= max（对 AB 时间排序）
          final int abStartMs = abStart.inMilliseconds;
          final int abEndMs = abEnd.inMilliseconds;
          final double sliderMin = math.min(abStartMs, abEndMs).toDouble();
          final double sliderMax = math.max(abStartMs, abEndMs).toDouble();
  
          // 计算 A-B 间隙宽度（按有效区间比例），扣除两侧图标宽度
          double gapWidth = 0;
          if (totalMs > 0 && sliderMax > sliderMin) {
            final double iconsTotal = 32.wMin + 32.wMin;
            final double maxGap = constraints.maxWidth - iconsTotal;
            final double ratio = (sliderMax - sliderMin) / totalMs;
            gapWidth = maxGap * ratio;
            if (gapWidth < 0) gapWidth = 0;
            if (gapWidth > maxGap) gapWidth = maxGap;
          }
  
          final double current = position.inMilliseconds.toDouble();
          final double clampedValue = math.max(sliderMin, math.min(sliderMax, current));
  
          // 根据区间起点（较小值）和总时长计算整体控件的左侧偏移
          double leftOffset = 0;
          if (totalMs > 0 && sliderMax > sliderMin) {
            final double iconsTotal = 32.wMin + 32.wMin;
            final double maxGap = constraints.maxWidth - iconsTotal;
            final double startRatio = sliderMin / totalMs;
            leftOffset = maxGap * startRatio;
  
            // 边界保护
            final double groupWidth = gapWidth + iconsTotal;
            if (leftOffset + groupWidth > constraints.maxWidth) {
              leftOffset = constraints.maxWidth - groupWidth;
            }
            if (leftOffset < 0) {
              leftOffset = 0;
            }
          }
  
          return Container(
            height: 32.wMin,
            alignment: Alignment.center,
            child: Stack(
              alignment: Alignment.centerLeft,
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 8.wMin,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: style.cSurfaceQuaternary,
                    borderRadius: BorderRadius.circular(4.wMin),
                  ),
                ),
                Visibility(
                  visible: gapWidth > 0,
                  child: Positioned(
                    left: leftOffset - 20,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        SizedBox(
                          width: gapWidth,
                          child: Visibility(
                            visible: gapWidth > 0,
                            child: SliderTheme(
                              data: SliderThemeData(
                                trackHeight: 8.wMin,
                                overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
                                thumbShape: RoundSliderThumbShape(
                                  enabledThumbRadius: 12.wMin,
                                ),
                              ),
                              child: Slider(
                                value: clampedValue,
                                min: sliderMin,
                                max: sliderMax,
                                activeColor: style.cBgBrand,
                                inactiveColor: style.cInverseTextLight.withValues(alpha: 0.5),
                                onChangeStart: (value) {
                                  isDragging = true;
                                  if(mounted) setState(() {});
                                },
                                onChanged: (value) {
                                  final int v = value.toInt();
                                  final int clamped = v < sliderMin ? sliderMin.toInt() : (v > sliderMax ? sliderMax.toInt() : v);
                                  position = Duration(milliseconds: clamped);
                                  if(mounted) setState(() {});
                                },
                                onChangeEnd: (value) {
                                  final int v = value.toInt();
                                  final int clamped = v < sliderMin ? sliderMin.toInt() : (v > sliderMax ? sliderMax.toInt() : v);
                                  position = Duration(milliseconds: clamped);
                                  seekTo(position);
                                  isDragging = false;
                                  if(mounted) setState(() {});
                                },
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -18.wMin,
                          child: IgnorePointer(
                            child: Image.asset(
                              "assets/images/icon_repeat_a.png",
                              package: "quiz_play",
                              width: 32.wMin,
                              height: 32.wMin,
                            ),
                          ),
                        ),
                        Positioned(
                          right: -18.wMin,
                          child: IgnorePointer(
                            child: Image.asset(
                              "assets/images/icon_repeat_b.png",
                              package: "quiz_play",
                              width: 32.wMin,
                              height: 32.wMin,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// 进度条
  Widget _buildProgressBar() {
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;
    
    return Container(
      height: 32.wMin,
      width: double.infinity,
      alignment: Alignment.center,
      child: SliderTheme(
        data: SliderThemeData(
          trackHeight: 8.wMin,
          thumbShape: RoundSliderThumbShape(
            enabledThumbRadius: 12.wMin,
          ),
        ),
        child: Slider(
          value: position.inMilliseconds.toDouble(),
          min: 0,
          max: duration.inMilliseconds.toDouble(),
          activeColor: style.cBgBrand,
          inactiveColor: style.cSurfaceQuaternary,
          onChangeStart: (value) {
            isDragging = true;
            if(mounted) setState(() {});
          },
          onChanged: (value) {
            position = Duration(milliseconds: value.toInt());
            if(mounted) setState(() {});
          },
          onChangeEnd: (value) {
            seekTo(position);
            isDragging = false;
            if(mounted) setState(() {});
          },
        ),
      ),
    );
  }

  /// 倍速按钮
  Widget _buildSpeedButton() {
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;

    return TapScaleWidget(
      onTap: (){
        setState(() {
          showSpeedList = !showSpeedList;
        });
      },
      testId: widget.speedButtonTestId,
      testLabel: '${speed}x',
      scale: 1.01,
      child: Container(
        alignment: Alignment.center,
        width: 54.wMin,
        height: 54.wMin,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: style.cSurfaceQuaternary,
        ),
        child: AutoSizeText(
          "${speed}x",
          maxLines: 1,
          minFontSize: 6,
          style: TextStyle(
            color: style.cTextPrimary,
            fontSize: 20.wMin,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }
  
  /// 倍速列表
  Widget _buildSpeedList() {
    if(!showSpeedList) return Container();

    final List<double> speedList = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;

    return Container(
      margin: EdgeInsets.only(bottom: 16.wMin),
      height: 68.wMin,
      padding: EdgeInsets.symmetric(horizontal: 12.wMin, vertical: 8.wMin),
      decoration: BoxDecoration(
        color: style.cSurfacePrimary,
        borderRadius: BorderRadius.circular(12.wMin),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(speedList.length, (index){
          return AspectRatio(
            aspectRatio: 1,
            child: TapScaleWidget(
              onTap: () async{
                speed = speedList[index];
                if(mounted) setState(() {});
                await widget.audioPlayerEx.setPlaybackRate(speed);
                await Future.delayed(const Duration(milliseconds: 500));
                if(mounted) setState(() {});
              },
              testId: widget.speedItemTestIdPrefix == null || widget.speedItemTestIdPrefix!.isEmpty ? null : "${widget.speedItemTestIdPrefix!}_${speedList[index]}",
              testLabel: '${speedList[index]}x',
              scale: 1.01,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                alignment: Alignment.center,
                height: double.infinity,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: style.cBgBrand.withValues(alpha: speed == speedList[index] ? 1 : 0),
                ),
                child: AutoSizeText(
                  "${speedList[index]}",
                  style: TextStyle(
                    color: speed == speedList[index] ? Colors.white : style.cTextPrimary,
                    fontSize: 22.wMin,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// 播放暂停按钮
  Widget _buildPlayPauseButton() {
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;

    return Row(
      spacing: 48.wMin,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildFastForwardButton(0, 5),
        TapScaleWidget(
          onTap: () async{

            // 如果是ab复读模式 点击播放应该在ab复读时间范围内
            Duration? abStart = widget.abRepeatStartTime;
            Duration? abEnd = widget.abRepeatEndTime;
        
            if(isPlaying){
              await widget.audioPlayerEx.pause();
            }else{
              // 暂停时必然在AB区间内；如果用户拖动到区间外，回到A点
              Duration target = position - const Duration(milliseconds: 10);
              if(abStart != null && abEnd != null){
                // 不在AB区间（例如拖动）则直接跳到A点
                Duration positionR = position + const Duration(milliseconds: 100);
                if(position < abStart || positionR > abEnd){
                  target = abStart;
                  position = abStart; // 同步本地状态
                }else{
                  // 在区间内，只需避免越过A点
                  if(target < abStart){
                    target = abStart;
                  }
                }
              }
              await widget.audioPlayerEx.seek(target);
              await widget.audioPlayerEx.resume();
            }
          },
          testId: widget.playPauseButtonTestId,
          testLabel: isPlaying ? '暂停' : '播放',
          child: Container(
            alignment: Alignment.center,
            width: 64.wMin,
            height: 64.wMin,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: style.cBgBrand,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 100),
              transitionBuilder: (child, animation) {
                return ScaleTransition(
                  scale: animation,
                  child: child,
                );
              },
              child: Icon(
                isPlaying ? Icons.pause : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 38.wMin,
                key: ValueKey(isPlaying),
              ),
            ),
          ),
        ),
        _buildFastForwardButton(1, 5),
      ],
    );
  }

  /// 快进快退按钮
  Widget _buildFastForwardButton(int direction, int seconds) {
    QuizPlayStyle style = QuizPlayConfig.of(context).quizPlayStyle;
    String image = "assets/images/icon_left_load.png";
    if(direction == 1){
      image = "assets/images/icon_right_load.png";
    }

    return TapScaleWidget(
      onTap: (){
        // 如果是ab复读模式 点击快进快退应该在ab复读时间范围内
        Duration? abStart = widget.abRepeatStartTime;
        Duration? abEnd = widget.abRepeatEndTime;

        if(abStart != null && abEnd != null){
          // 快进快退时必然在AB区间内；如果用户拖动到区间外，回到A点
          Duration target = position;
          if(direction == 0){
            target = position - Duration(seconds: seconds);
          }else{
            target = position + Duration(seconds: seconds);
          }
          if(target < abStart){
            target = abStart;
          }else if(target > abEnd){
            target = abEnd;
          }
          seekTo(target);
        }else{
          // 不是ab复读模式 直接快进快退
          if(direction == 0){
            seekTo(position - Duration(seconds: seconds));
          }else{
            seekTo(position + Duration(seconds: seconds));
          }
        }
      },
      child: Container(
        alignment: Alignment.center,
        width: 64.wMin,
        height: 64.wMin,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.transparent
        ),
        child: Container(
          width: 38.wMin,
          height: 38.wMin,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(image, package: "quiz_play"),
              fit: BoxFit.contain,
              colorFilter: ColorFilter.mode(style.cTextPrimary, BlendMode.srcIn),
            ),
          ),
          child: AutoSizeText(
            "$seconds",
            minFontSize: 6,
            style: TextStyle(
              color: style.cTextPrimary,
              fontSize: 16.wMin,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

}
