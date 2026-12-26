import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quiz_play/component/component.dart';
import 'package:quiz_play/component/inline_adaptive_tts_text.dart';
import 'package:ui_essentials/ui_essentials.dart';
import '../utils/config.dart';
import 'tips_audio_widget.dart';
import 'vt_image_audio_text_match_data.dart';

class VtImageAudioTextMatchWidget extends StatefulWidget {
  final int index;
  final double width;
  final double height;
  final String? testType;
  final VtImageAudioTextMatchData imageMatchData;
  final Function(int, VtImageAudioTextMatchData)? onTap;
  final FutureOr<void> Function(VtImageAudioTextMatchData data)? onPlay;
  final FutureOr<void> Function()? onWillPlay;
  final ValueChanged<bool>? onPlayingChanged;

  const VtImageAudioTextMatchWidget(
      {super.key,
      required this.index,
      required this.width,
      required this.height,
      this.testType,
      required this.imageMatchData,
      this.onTap,
      this.onPlay,
      this.onWillPlay,
      this.onPlayingChanged});

  @override
  State<VtImageAudioTextMatchWidget> createState() => _VtImageAudioTextMatchWidgetState();
}

class _VtImageAudioTextMatchWidgetState extends State<VtImageAudioTextMatchWidget> with SafeSetStateMixin {
  // 缩放
  double _scale = 1.0;
  final _minScale = 1.0, _maxScale = 1.1;

  // 是否选中
  bool _isSelected = false, _isShakeAnimation = false;

  late double _width, _height;

  late VtImageAudioTextMatchData __vtImageMatchData;

  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _width = widget.width;
    _height = widget.height;
    __vtImageMatchData = widget.imageMatchData;
    _isSelected = __vtImageMatchData.isSelected;
    _isShakeAnimation = __vtImageMatchData.isShakeAnimation;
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
          }
        });
      },
      // 通过围绕中心的旋转来转换其子项。
      child: Transform.rotate(
        // 旋转弧度
        angle: __vtImageMatchData.angle,
        child: AnimatedScale(
            scale: _scale,
            duration: const Duration(milliseconds: 100),
            child: GestureDetector(
              onTap: () {
                if (!__vtImageMatchData.isOpacity) {
                  // 透明度为0的禁止交互
                  return;
                }
                widget.onTap?.call(widget.index, __vtImageMatchData.copyWith(isSelected: !_isSelected));
              },
              child: TestBoxWidget(
                id: '${widget.testType}_match_option_${widget.index}',
                label: __vtImageMatchData.title ?? '',
                child: _buildImageAudioTextWidget(),
              ),
            )),
      ),
    );
  }

  Widget _buildImageAudioTextWidget() {
      if(__vtImageMatchData.display == "IMAGE"){
        return TipsImageWidget(
          path: __vtImageMatchData.contentMediaUrl ?? '',
          filePath: __vtImageMatchData.contentMediaFileUrl,
          glossList: __vtImageMatchData.gloss,
          width: _width,
          height: _height,
          lightEffect: _isSelected,
          borderLight: _isSelected,
          showTrumpet: false,
          border: Border.all(
            width: _isSelected ? Dimens.dn_5 : 1.wMin,
            color:  _isSelected ? Colours.yellow_FF702C : Colors.transparent,
          ),
        );
      }else if(__vtImageMatchData.display == "TEXT"){
        return _buildTextCard();
      }else if(__vtImageMatchData.display == "AUDIO"){
        return TipsAudioWidget(
          title: __vtImageMatchData.title ?? "",
          width: _width,
          height: _height,
          borderRadius: Dimens.dn_36.wMin,
          isBlur: !__vtImageMatchData.isOpacity ? false : _isSelected,
        );
      }else if(__vtImageMatchData.display == "VIDEO"){
        final posterPath = (__vtImageMatchData.contentMediaUrl?.trim().isNotEmpty ?? false)
            ? __vtImageMatchData.contentMediaUrl!.trim()
            : "";
        final videoPath = __vtImageMatchData.video?.videoFileUrl?.trim() ?? __vtImageMatchData.video?.videoUrl?.trim() ?? "";
        if (videoPath.isEmpty) {
          return TipsImageWidget(
            path: posterPath,
            filePath: __vtImageMatchData.contentMediaFileUrl,
            glossList: __vtImageMatchData.gloss,
            width: _width,
            height: _height,
            lightEffect: _isSelected,
            borderLight: _isSelected,
            showTrumpet: _hasPlayableAudioSource(__vtImageMatchData) && __vtImageMatchData.playAudio,
            playing: __vtImageMatchData.playing,
            onPlay: () async {
              await widget.onPlay?.call(__vtImageMatchData);
            },
            border: Border.all(
              width: _isSelected ? Dimens.dn_5 : 1.wMin,
              color: _isSelected ? Colours.yellow_FF702C : Colors.transparent,
            ),
          );
        }
        return TipsVideoWidget(
          key: ValueKey(
            '${__vtImageMatchData.id}_${__vtImageMatchData.flag}_${__vtImageMatchData.video?.videoFileUrl ?? __vtImageMatchData.video?.videoUrl ?? ""}_${__vtImageMatchData.index}',
          ),
          posterPath: posterPath,
          videoPath: videoPath,
          autoPlayMuted: __vtImageMatchData.video?.isMute ?? false,
          width: _width,
          height: _height,
          borderRadius: Dimens.dn_36.wMin,
          border: Border.all(
            width: _isSelected ? Dimens.dn_5 : 1.wMin,
            color: _isSelected ? Colours.yellow_FF702C : Colors.transparent,
          ),
          lightEffect: _isSelected,
          borderLight: _isSelected,
          glossList: __vtImageMatchData.gloss,
          startSeconds: __vtImageMatchData.video?.startSeconds,
          endSeconds: __vtImageMatchData.video?.endSeconds,
          lines: __vtImageMatchData.video?.lines,
          ass: __vtImageMatchData.video?.ass,
          translateAss: __vtImageMatchData.video?.chineseTranslateAss,
          controller: __vtImageMatchData.videoController,
          onWillPlay: () async {
            await widget.onWillPlay?.call();
          },
          onPlayingChanged: widget.onPlayingChanged,
          enableInternalTapToPlay: false,
        );
      }else{
        return _buildTextCard(fontWeight: FontWeight.w700, padding: 10.wMin);
      }
  }

  bool _hasPlayableAudioSource(VtImageAudioTextMatchData data) {
    final url = data.contentAudioUrl?.trim();
    final filePath = data.contentAudioFileUrl?.trim();
    return (url != null && url.isNotEmpty) || (filePath != null && filePath.isNotEmpty);
  }

  Widget _buildTextCard({
    FontWeight fontWeight = FontWeight.w600,
    double padding = 6,
  }) {
    final showAudioPlayButton = __vtImageMatchData.playAudio &&
        ((__vtImageMatchData.contentAudioUrl?.trim().isNotEmpty ?? false) ||
            (__vtImageMatchData.contentAudioFileUrl?.trim().isNotEmpty ?? false));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: _width,
      height: _height,
      alignment: Alignment.center,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimens.dn_36.wMin),
        color: Colors.transparent,
        border: Border.all(
          color: Colours.yellow_FF702C.withValues(alpha: _isSelected ? 1 : 0.1),
          width: 5.wMin,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colours.yellow_FF702C.withOpacity(0.3),
            Colours.yellow_FF702C.withOpacity(0.3),
            Colours.yellow_FF702C.withOpacity(0.3),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colours.yellow_FF6922,
            offset: const Offset(0, 0),
            blurRadius: _isSelected ? Dimens.dn_8 : Dimens.dn_7_5,
            spreadRadius: 0,
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.wMin, vertical: 8.wMin),
          child: InlineAdaptiveTtsText(
            text: __vtImageMatchData.title ?? "",
            showAudioPlayButton: showAudioPlayButton,
            playing: __vtImageMatchData.playing,
            maxLines: 10,
            minFontSize: 10,
            maxFontSize:
                46.wMin * QuizPlayConfig.of(context).quizPlayStyle.fontSizeMultiple,
            autoAlignSingleLine: true,
            multiLineTextAlign: TextAlign.center,
            fallbackWidth: _width - padding * 2 - 24.wMin,
            style: TextStyle(
              color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
              fontWeight: fontWeight,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant VtImageAudioTextMatchWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    __vtImageMatchData = widget.imageMatchData;
    _isSelected = __vtImageMatchData.isSelected;
    _isShakeAnimation = __vtImageMatchData.isShakeAnimation;
    if (!_isSelected) {
      // 缩放到原位置
      _scale = _minScale;
    } else {
      _scale = _maxScale;
    }
    if (_isShakeAnimation) {
      // 抖动动画
      _handleShakeAnimation();
    }
  }

  void _handleShakeAnimation() {
    if (_shakeController.isAnimating) {
      _shakeController.stop();
    } else {
      _shakeController.forward();
    }
  }
}
