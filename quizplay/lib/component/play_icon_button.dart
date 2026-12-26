import 'package:flutter/widgets.dart';
import 'dart:ui' as ui;

import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:lottie/lottie.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../handwritten_letters/svg_info_data.dart';
import '../utils/config.dart';
import '../utils/svg_path_utils.dart';

class PlayIconButton extends StatefulWidget {
  /// 按钮尺寸。
  final double? size;

  /// 点击缩放比例。
  final double scale;

  /// 是否正在播放。
  final bool playing;

  /// 点击回调。
  final void Function()? onTap;

  /// 是否显示边框。
  final bool showBorder;

  /// 边框颜色。
  final Color? borderColor;

  /// 边框宽度。
  final double borderWidth;

  /// 当前播放按钮的测试 id。
  final String? testId;

  /// 当前播放按钮的测试语义文案。
  final String? testLabel;

  /// 创建播放按钮组件。
  const PlayIconButton({
    super.key, 
    this.size, 
    this.playing = false, 
    this.scale = 1.05,
    this.onTap,
    this.showBorder = true,
    this.borderColor,
    this.borderWidth = 1,
    this.testId,
    this.testLabel,
  });

  @override
  State<PlayIconButton> createState() => _PlayIconButtonState();
}

class _PlayIconButtonState extends State<PlayIconButton> with SingleTickerProviderStateMixin {
  late final AnimationController _lottieController;
  Duration? _lottieDuration;
  static final Future<SvgInfoData?> _blackSvg =
      SvgPathUtils.getSvgPaths('packages/quiz_play/assets/letter_svg/Black.svg');

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
  }

  @override
  void didUpdateWidget(covariant PlayIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing) {
      _syncLottiePlaying();
    }
  }

  @override
  void dispose() {
    _lottieController.dispose();
    super.dispose();
  }

  void _syncLottiePlaying() {
    if (!mounted) return;
    if (widget.playing) {
      if (_lottieDuration == null) return;
      _lottieController
        ..duration = _lottieDuration
        ..repeat();
    } else {
      _lottieController
        ..stop()
        ..value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    final color = quizPlayStyle.cTextPrimary;
    final lottie = ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      child: Lottie.asset(
        'assets/lottie/FreePlaysoundAnimation.json',
        package: 'quiz_play',
        fit: BoxFit.contain,
        controller: _lottieController,
        animate: false,
        onLoaded: (composition) {
          _lottieDuration ??= composition.duration;
          _syncLottiePlaying();
        },
      ),
    );

    final overlay = FutureBuilder<SvgInfoData?>(
      future: _blackSvg,
      builder: (context, snapshot) {
        final svg = snapshot.data;
        if (svg == null || (svg.paths?.isEmpty ?? true)) {
          return const SizedBox.shrink();
        }
        return Align(
          alignment: Alignment.center,
          child: FractionallySizedBox(
            widthFactor: 0.78,
            heightFactor: 0.78,
            child: CustomPaint(
              painter: _SvgPainter(
                svg,
                color: quizPlayStyle.cTextPrimary,
              ),
            ),
          ),
        );
      },
    );

    return ClipOval(
      child: Container(
        padding: EdgeInsets.only(left: 5.wMin, right: 5.wMin, top: 5.wMin, bottom: 5.wMin),
          width: widget.size ?? 56.wMin,
          height: widget.size ?? 56.wMin,
          alignment: Alignment.center,
          decoration: widget.showBorder
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.borderColor ?? color,
                    width: widget.borderWidth,
                  ),
                )
              : null,
          child: TapScaleWidget(
            onTap: widget.playing ? null : widget.onTap,
            scale: widget.playing ? 1 : widget.scale,
            testId: widget.testId,
            testLabel: widget.testLabel,
            child: Stack(
              fit: StackFit.expand,
              children: [
                lottie,
                AnimatedOpacity(
                  opacity: widget.playing ? 0 : 1,
                  duration: const Duration(milliseconds: 120),
                  child: overlay,
                ),
              ],
            ),
          ),
      ),
    );
  }
}

class _SvgPainter extends CustomPainter {
  final SvgInfoData svg;
  final ui.Color color;
  _SvgPainter(this.svg, {required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = svg.width ?? 0;
    final h = svg.height ?? 0;
    if (w <= 0 || h <= 0) return;

    final scale = (size.width / w).isFinite && (size.height / h).isFinite
        ? (size.width / w) < (size.height / h)
            ? (size.width / w)
            : (size.height / h)
        : 1.0;

    final dx = (size.width - w * scale) / 2;
    final dy = (size.height - h * scale) / 2;
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final paths = svg.paths;
    if (paths == null) return;
    for (final p in paths) {
      final paint = ui.Paint()
        ..isAntiAlias = true
        ..color = color;
      canvas.drawPath(p.path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SvgPainter oldDelegate) => false;
}

class PlayAudioWaveWidget extends StatefulWidget {
  final bool playing;
  final Duration? audioDuration;
  final double? height;
  final double? width;
  const PlayAudioWaveWidget({
    super.key, 
    this.playing = false, 
    this.height, 
    this.width, 
    this.audioDuration, 
  });

  @override
  State<PlayAudioWaveWidget> createState() => _PlayAudioWaveWidgetState();
}

class _PlayAudioWaveWidgetState extends State<PlayAudioWaveWidget> with TickerProviderStateMixin {
  AnimationController? _controller;


  @override
  void initState() {
    super.initState();
    Duration duration = widget.audioDuration ?? const Duration(seconds: 1);
    if(widget.audioDuration == null || (widget.audioDuration?.inMilliseconds??0) <= 0){
      duration = const Duration(seconds: 1);
    }
    _controller = AnimationController(
      vsync: this,
      duration: duration,
    );
    if(widget.playing) {
      _controller?.forward();
    } else {
      _controller?.reset();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      child: Lottie.asset(
        'assets/lottie/wave_blue.json',
        package: "quiz_play",
        height: widget.height ?? 50.wMin,
        width: widget.width,
        repeat: false,
        reverse: false,
        controller: _controller,
        fit: BoxFit.fill,
      ),
    );
  }
}
