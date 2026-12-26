
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:like_button/like_button.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../models/quiz_play_style.dart';

enum MicrophoneEnum {
  
  /// 禁用
  disabled,
  /// 录音
  recording,
  /// 加载
  loading,
  /// 正确
  success,
  /// 重新开始
  reStart,
}

/// 控制器
class MicrophoneController {
  
  _MicrophoneWidgetState? _state;

  void setType(MicrophoneEnum type) {
    _state?.setType(type);
  }

}

class MicrophoneWidget extends StatefulWidget {
  /// 控制器。
  final MicrophoneController? controller;

  /// 录音点击回调。
  final void Function()? onTapRecord;

  /// 重录点击回调。
  final void Function()? onTapReStart;

  /// 扩散尺寸。
  final double? spread;

  /// 主按钮尺寸。
  final double mainBoxSize;

  /// 图标尺寸。
  final double iconSize;

  /// 录音按钮测试 id。
  final String? recordTestId;

  /// 重录按钮测试 id。
  final String? restartTestId;

  /// 录音按钮测试语义文案。
  final String? recordTestLabel;

  /// 重录按钮测试语义文案。
  final String? restartTestLabel;

  /// 话筒
  const MicrophoneWidget({
    super.key, 
    this.controller, 
    this.onTapRecord, 
    this.onTapReStart, 
    this.spread,
    required this.mainBoxSize,
    required this.iconSize,
    this.recordTestId,
    this.restartTestId,
    this.recordTestLabel,
    this.restartTestLabel,
  });

  @override
  State<MicrophoneWidget> createState() => _MicrophoneWidgetState();
}

class _MicrophoneWidgetState extends State<MicrophoneWidget> {

  bool _tapFlag = true;

  /// 状态
  MicrophoneEnum microphoneEnum = MicrophoneEnum.disabled;

  /// 
  final GlobalKey<LikeButtonState> _globalKey = GlobalKey();

  StreamSubscription<Object>? recordProgressListener;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }


  /// 设置类型
  void setType(MicrophoneEnum type) {
    microphoneEnum = type;
    if(type != MicrophoneEnum.success){
      _globalKey.currentState?.controller?.reset();
    }else if(type == MicrophoneEnum.success){
      _globalKey.currentState?.controller?.reset();
      _globalKey.currentState?.controller?.forward();
    }
    if(mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    Color bgColor = Colors.transparent;
    if(microphoneEnum == MicrophoneEnum.disabled){
      bgColor = quizPlayStyle.cBgDisabled;
    }else if(microphoneEnum == MicrophoneEnum.recording){
      bgColor = quizPlayStyle.cFeedbackInfoBackground;
    }else if(microphoneEnum == MicrophoneEnum.loading){
      bgColor = quizPlayStyle.cBgDisabled;
    }else if(microphoneEnum == MicrophoneEnum.reStart){
      bgColor = quizPlayStyle.cFeedbackInfoBackground;
    }else if(microphoneEnum == MicrophoneEnum.success){
      bgColor = quizPlayStyle.cFeedbackSuccessBorder;
    }

    bool enable = microphoneEnum == MicrophoneEnum.recording || microphoneEnum == MicrophoneEnum.reStart;
    final String? currentTestId = microphoneEnum == MicrophoneEnum.reStart ? widget.restartTestId : widget.recordTestId;
    final String? currentTestLabel = microphoneEnum == MicrophoneEnum.reStart ? widget.restartTestLabel : widget.recordTestLabel;

    return Container(
      width: widget.mainBoxSize,
      height: widget.mainBoxSize,
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: Duration(milliseconds: widget.spread == null ? 50 : 150),
            width: widget.spread,
            height: widget.spread,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.spread == null || microphoneEnum != MicrophoneEnum.recording ?
              Colors.transparent : quizPlayStyle.cFeedbackInfoBackground.withValues(alpha: 0.1),
            ),
          ),
          AnimatedContainer(
            duration: Duration(milliseconds: widget.spread == null ? 100 : 300),
            width: widget.spread,
            height: widget.spread,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.spread == null || microphoneEnum != MicrophoneEnum.recording ?
              Colors.transparent : quizPlayStyle.cFeedbackInfoBackground.withValues(alpha: 0.1),
            ),
          ),
          TapScaleWidget(
            onTap: !enable ? null : () {
              if(!_tapFlag) return;
              _tapFlag = false;
              if(microphoneEnum == MicrophoneEnum.recording) {
                widget.onTapRecord?.call();
              }else if(microphoneEnum == MicrophoneEnum.reStart){
                widget.onTapReStart?.call();
              }
              Future.delayed(const Duration(seconds: 1), (){
                _tapFlag = true;
              });
            },
            testId: currentTestId,
            testLabel: currentTestLabel,
            scale: 1.05,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: widget.iconSize,
              height: widget.iconSize,
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: bgColor,
              ),
              child: IgnorePointer(
                ignoring: true,
                child: LikeButton(
                  key: _globalKey,
                  size: widget.iconSize,
                  isLiked: microphoneEnum == MicrophoneEnum.success,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  likeCountPadding: EdgeInsets.zero,
                  circleColor: CircleColor(start: Colors.transparent, end: bgColor),
                  likeBuilder: (isLiked) {
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) {
                        return ScaleTransition(scale: animation, child: child);
                      },
                      child: SizedBox(
                        key: ValueKey(microphoneEnum),
                        child: _buildBodyIconWidget(),
                      ),
                    );
                  },
                  
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyIconWidget(){
    final QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;

    if(microphoneEnum == MicrophoneEnum.disabled){
      return Image.asset(
        "assets/images/icon_microphone_un.png",
        width: 80.wMin,
        package: "quiz_play",
        color: quizPlayStyle.cTextSecondary,
      );
    }else if(microphoneEnum == MicrophoneEnum.recording){
      return Image.asset(
        "assets/images/icon_microphone.png",
        width: 80.wMin,
        package: "quiz_play",
      );
    }else if(microphoneEnum == MicrophoneEnum.reStart){
      return Image.asset(
        "assets/images/icon_re_start.png",
        width: 80.wMin,
        package: "quiz_play",
        color: quizPlayStyle.cTextSecondary,
      );
    }else if(microphoneEnum == MicrophoneEnum.loading){
      return SizedBox(
        width: 60.wMin,
        height: 60.wMin,
        child: RefreshProgressIndicator(
          color: quizPlayStyle.cBgBrand,
          elevation: 0,
          strokeWidth: 3.wMin,
          backgroundColor: Colors.transparent,
          indicatorPadding: EdgeInsets.zero,
          indicatorMargin: EdgeInsets.zero,
        ),
      );
    }
    return Icon(
      Icons.check,
      size: 80.wMin,
      color: Colors.white,
    );
  }


}
