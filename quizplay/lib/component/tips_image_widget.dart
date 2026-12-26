
import 'dart:math';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:lib_common/utils/optimize_utils.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:quiz_play/component/cached_image/cached_image.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../handwritten_letters/svg_info_data.dart';
import '../models/quiz_model.dart';
import '../utils/language_text_utils.dart';
import '../utils/svg_path_utils.dart';
import 'glow_container.dart';
import 'play_icon_button.dart';



class TipsImageWidget extends StatefulWidget {
  /// 图片背景色。
  final Color backColor;

  /// 图片边框。
  final BoxBorder? border;

  /// 图片地址。
  final String path;

  /// 本地文件地址。
  final String? filePath;

  /// 图片宽度。
  final double width;

  /// 图片高度。
  final double height;

  /// 圆角大小。
  final double? borderRadius;

  /// 是否显示呼吸灯。
  final bool showLight;
  /// 背景呼吸光效
  final bool lightEffect;
  /// 边缘亮起
  final bool borderLight;
  /// 是否显示右下角喇叭
  final bool showTrumpet;
  /// 如果child不为空 则优先显示child
  final Widget? child;

  /// 是否正在播放。
  final bool playing;

  /// 播放按钮点击回调。
  final void Function()? onPlay;

  /// 图片主区域点击回调。
  final void Function()? onTap;

  /// 释义列表。
  final List<QuizModelGloss?>? glossList;

  /// 图片主区域测试 id。
  final String? testId;

  /// 图片主区域测试语义文案。
  final String? testLabel;

  /// 播放按钮测试 id。
  final String? playTestId;

  /// 播放按钮测试语义文案。
  final String? playTestLabel;

  /// 释义入口测试 id。
  final String? glossTestId;

  /// 释义入口测试语义文案。
  final String? glossTestLabel;

  /// 释义关闭按钮测试 id。
  final String? glossCloseTestId;

  /// 释义关闭按钮测试语义文案。
  final String? glossCloseTestLabel;

  /// 创建提示图片组件。
  const TipsImageWidget({
    super.key, 
    required this.path, 
    this.filePath,
    this.width = double.infinity, 
    this.height = double.infinity, 
    this.backColor = Colors.transparent,
    this.border,
    this.borderRadius, 
    this.lightEffect = false,
    this.borderLight = false, 
    this.showLight = true,
    this.playing = false,
    this.onPlay,
    this.onTap,
    this.glossList,
    this.testId,
    this.playTestId,
    this.glossTestId,
    this.glossCloseTestId,
    this.testLabel,
    this.playTestLabel,
    this.glossTestLabel,
    this.glossCloseTestLabel,
    
    this.showTrumpet = true, 
    this.child,
  });

  @override
  State<TipsImageWidget> createState() => _TipsImageWidgetState();
}

class _TipsImageWidgetState extends State<TipsImageWidget> with TickerProviderStateMixin, WidgetsBindingObserver{

  final List<Color> colors = [
    const Color(0xffFF702C),
    const Color(0xffFF702C),
    const Color(0xff009FFF),
    const Color(0xff009FFF),
    const Color(0xffFF3A2F),
    const Color(0xffFF3A2F),
    const Color(0xFFDE3BFF),
  ];

   Function? cancelFunc;

  @override
  void dispose() {
    cancelFunc?.call();
    super.dispose();
  }


  /// 显示glossList
  void showGlossList(BuildContext ctx){
    if(widget.glossList == null || widget.glossList!.isEmpty) return;

    final style = QuizPlayConfig.of(ctx).quizPlayStyle;

    List<QuizModelGloss> glossText = LanguageTextUtils.getLearningLangText(ctx, widget.glossList);

    cancelFunc = BotToast.showAttachedWidget(
      targetContext: ctx,
      backgroundColor: Colors.transparent,
      onlyOne: true,
      preferDirection: PreferDirection.bottomCenter,
      verticalOffset: 4.wMin,
      attachedBuilder: (cancelFunc) {
        return Stack(
          children: [
            Container(
              padding: EdgeInsets.only(
                top: 24.wMin,
                bottom: 24.wMin,
                left: 24.wMin,
                right: 48.wMin + 24.wMin,
              ),
              constraints: BoxConstraints(
                minWidth: 500.wMin,
                maxWidth: 500.wMin,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.wMin),
                color: style.cBgTertiary.withValues(alpha: 0.8),
              ),
              child: Column(
                spacing: 16.wMin,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: List.generate(glossText.length, (index) {
                  return Text(
                    glossText[index].text ?? "",
                    style: TextStyle(
                      fontSize: index == 0 ? 28.wMin : 24.wMin,
                      color: style.cTextPrimary,
                      fontWeight: index == 0 ? FontWeight.w500 : FontWeight.w400,
                    ),
                  );
                }),
              ),
            ),
            Positioned(
              right: 4.wMin,
              top: 4.wMin,
              child: TapScaleWidget(
                scale: 1.03,
                testId: widget.glossCloseTestId,
                testLabel: widget.glossCloseTestLabel,
                onTap: () {
                  cancelFunc();
                },
                child: Container(
                  width: 48.wMin,
                  height: 48.wMin,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: style.cSurfaceTertiary,
                  ),
                  child: Icon(
                    Icons.close,
                    color: style.cTextPrimary,
                    size: 24.wMin,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

   
  }



  @override
  Widget build(BuildContext context) {
    double size = min(widget.width, widget.height);

    List<QuizModelGloss> glossText = LanguageTextUtils.getLearningLangText(context, widget.glossList);

    return TapScaleWidget(
      onTap: widget.onTap == null ? null : OptimizeUtils.noneThrottle(() {
        widget.onTap?.call();
      }, 200),
      testId: widget.testId,
      testLabel: widget.testLabel,
      scale: 1.01,
      child: Stack(
        clipBehavior: Clip.none,
        children: [

          Visibility(
            visible: widget.showLight,
            child: GlowContainer(
              gradientColors: colors,
              rotationDuration: Duration(seconds: widget.lightEffect ? 3 : 1000),
              glowLocation: GlowLocation.outerOnly,
              showAnimatedBorder: true,
              containerOptions: ContainerOptions(
                width: size,
                height: size,
                borderRadius: widget.borderRadius ?? 30.wMin,
                backgroundColor: Colors.transparent,
                borderSide: BorderSide(
                  width: 1.wMin,
                  color: Colors.transparent,
                  style: BorderStyle.none,
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
                  color: QuizPlayConfig.of(context).quizPlayStyle.cBgSolid,
                ),
              ),
            ),
          ),
          
          ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.backColor,
                borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
              ),
              child: widget.child??buildImgWidget(),
            ),
          ),

          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
              border: widget.border??Border.all(
                width: 1.8.wMin, 
                color: const Color(0xffC1E8FF).withValues(alpha: widget.borderLight ? 0.3 : 0),
              ),
            ),
          ),
      
          Visibility(
            visible: widget.showTrumpet,
            child: Positioned(
              bottom: 12.wMin,
              right: 12.wMin,
              child: PlayIconButton(
                size: 56.wMin,
                playing: widget.playing,
                onTap: widget.onPlay,
                testId: widget.playTestId,
                testLabel: widget.playTestLabel,
              ),
            ),
          ),

          Visibility(
            visible: QuizPlayConfig.of(context).showConfig.showGloss && glossText.isNotEmpty,      
            child: Positioned(
              top: 0,
              left: 0,
              child: Builder(
                builder: (ctx) {
                  return TapScaleWidget(
                    onTap: () {
                      showGlossList(ctx);
                    },
                    testId: widget.glossTestId,
                    testLabel: widget.glossTestLabel,
                    scale: 1.1,
                    child: Container(
                      width: 64.wMin,
                      height: 64.wMin,
                      alignment: Alignment.center,
                      color: Colors.transparent,
                      child: Container(
                        width: 44.wMin,
                        height: 44.wMin,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xff000000).withValues(alpha: 0.2),
                        ),
                        child: Image.asset(
                          "assets/images/icon_tips.png",
                          package: "quiz_play",
                          width: 28.wMin,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

      
        ],
      ),
    );
  }

  /// 没有网络图片的情况下
    Widget _noNetImgWidget(){
      double size = min(widget.width, widget.height);
      return SizedBox(
        width: size,
        height: size,
        child: Icon(
          Icons.broken_image_outlined, 
          color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
          size: 50.wMin,
        ),
      );
    }

    /// 有网络图片但是加载失败的情况下
    Widget _netImgLoadFailedWidget(){
      double size = min(widget.width, widget.height);
      return SizedBox(
        width: size,
        height: size,
        child: Icon(
          Icons.broken_image_sharp, 
          color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
          size: 50.wMin,
        ),
      );
    }

    Widget buildImgWidget(){
      double size = min(widget.width, widget.height);

      if(widget.path.trim().isEmpty){
        return _noNetImgWidget();
      }

      return ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius ?? 30.wMin),
        child: CachedImage(
          url: widget.path,
          errorWidget: _netImgLoadFailedWidget(),
          placeholder: Container(),
          width: size,
          height: size,
          fit: BoxFit.cover,
          fadeInDuration: Duration.zero,
          
        ),
      );

    }

}






class TrumpetWidget extends StatefulWidget {
  final double width;
  final double height;
  final bool playing;
  final double scale;
  final double borderRadius;
  final bool dragging;
  final bool borderLight;
  final void Function()? onTap;
  const TrumpetWidget({
    super.key, 
    required this.width, 
    required this.height, 
    this.playing = false,
    this.scale = 1.0,
    this.borderRadius = 0,
    this.dragging = false,
    this.borderLight = false,
    this.onTap,
  });

  @override
  State<TrumpetWidget> createState() => _TrumpetWidgetState();
}

class _TrumpetWidgetState extends State<TrumpetWidget> {
  static final Future<SvgInfoData?> _audioPlaySvg = SvgPathUtils.getSvgPaths(
    'packages/quiz_play/assets/letter_svg/AudioPlayIcon.svg',
  );

  @override
  Widget build(BuildContext context) {
    final quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    final dragAlpha = widget.dragging ? 0.8 : 1.0;
    
    final iconColor = quizPlayStyle.cTextBrand;
    final showBorder = widget.dragging || widget.borderLight;
    final borderColor = quizPlayStyle.cTextBrand.withValues(alpha: dragAlpha);
    final iconSize = min(widget.width, widget.height) * 0.68;

    return TapScaleWidget(
      onTap: widget.onTap,
      scale: widget.scale,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: showBorder
                  ? Border.all(color: borderColor, width: 3.wMin)
                  : null,
              borderRadius: BorderRadius.circular(widget.borderRadius)
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: SizedBox(
                width: iconSize,
                height: iconSize,
                child: Opacity(
                  opacity: dragAlpha,
                  child: FutureBuilder<SvgInfoData?>(
                    future: _audioPlaySvg,
                    builder: (context, snapshot) {
                      final svg = snapshot.data;
                      if (svg == null || (svg.paths?.isEmpty ?? true)) {
                        return const SizedBox.shrink();
                      }
                      return CustomPaint(
                        painter: _TintedSvgPainter(svg, iconColor),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        
      ),
    );
  }
}

class _TintedSvgPainter extends CustomPainter {
  final SvgInfoData svg;
  final Color color;
  _TintedSvgPainter(this.svg, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = svg.width ?? 0;
    final h = svg.height ?? 0;
    if (w <= 0 || h <= 0) return;
    if (size.width <= 0 || size.height <= 0) return;

    final sx = size.width / w;
    final sy = size.height / h;
    final scale = sx < sy ? sx : sy;
    final dx = (size.width - w * scale) / 2;
    final dy = (size.height - h * scale) / 2;
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final paths = svg.paths;
    if (paths == null) return;
    final paint = Paint()
      ..isAntiAlias = true
      ..color = color;
    for (final p in paths) {
      final double a = (p.color?.a ?? 1.0).clamp(0.0, 1.0);
      if (a < 0.2) continue;
      canvas.drawPath(p.path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TintedSvgPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.svg != svg;
  }
}
