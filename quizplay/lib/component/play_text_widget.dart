
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:quiz_play/component/test_box_widget.dart';
import 'package:ui_essentials/ui_essentials.dart';

class PlayTextWidget extends StatefulWidget {
  /// EdgeInsets.only(left: 40.wMin, top: 18.wMin, right: 68.wMin, bottom: 18.wMin),
  final EdgeInsets? padding;

  /// 文本内容。
  final String text;

  /// 文本对齐方式。
  final Alignment textAlignment;

  /// 是否正在播放。
  final bool isPlay;
  /// 32.wMin
  final double? borderRadius;

  /// 是否选中。
  final bool isSelected;

  /// 是否显示音波。
  final bool showWave;

  /// 音频时长。
  final Duration? audioDuration;

  /// 是否隐藏音频按钮。
  final bool hideAudio;
  // final String? audio;

  /// 外层点击回调。
  final Function()? onTap;

  /// 播放按钮点击回调。
  final Function()? onTapPlay;

  /// 字号。
  final double? fontSize;

  /// 字体颜色。
  final Color fontColor;

  /// 是否隐藏背景。
  final bool hideBack;

  /// 边框颜色列表。
  final List<Color>? borders;

  /// 边框宽度。
  final double? borderWidth;

  /// 背景渐变颜色。
  final List<Color>? backColor;

  /// 外层宽度。
  final double? width;

  /// 外层高度。
  final double? height;

  /// 播放图标尺寸。
  final double? iconSize;

  /// 字体包名。
  final String? packageFont;

  /// 外层点击区域测试 id。
  final String? testId;

  /// 外层点击区域测试语义文案。
  final String? testLabel;

  /// 播放按钮测试 id。
  final String? playTestId;

  /// 播放按钮测试语义文案。
  final String? playTestLabel;

  /// 创建播放文本组件。
  const PlayTextWidget({
    super.key, 
    required this.text, 
    this.textAlignment = Alignment.centerLeft,
    this.padding, 
    this.isPlay = false,
    this.isSelected = false,
    this.showWave = false,
    this.audioDuration,
    this.hideAudio = false,
    this.hideBack = false,
    this.borderRadius,
    this.onTap,
    this.onTapPlay,
    this.fontSize,
    this.fontColor = Colors.white,
    this.borders,
    this.borderWidth,
    this.backColor,
    this.width,
    this.height,
    this.iconSize,
    this.packageFont,
    this.testId,
    this.playTestId,
    this.testLabel,
    this.playTestLabel,
    // this.audio,
  });

  @override
  State<PlayTextWidget> createState() => _PlayTextWidgetState();
}

class _PlayTextWidgetState extends State<PlayTextWidget> {
  GlobalKey mainKey = GlobalKey();
  Size mainSize = Size(20.wMin, 20.wMin);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      getSize();
    });

  }

  void getSize(){
    RenderBox? con = mainKey.currentContext?.findRenderObject() as RenderBox?;
    if(con == null) return;
    mainSize = Size(con.size.width <= 0 ? 100.wMin : con.size.width, con.size.height);
    if(mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant PlayTextWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    getSize();
  }

  @override
  Widget build(BuildContext context) {

      Widget buildBodyContent() {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Visibility(
              visible: !widget.hideAudio,
              child: Container(
                margin: EdgeInsets.only(right: 28.wMin),
                child: PlayIconButton(
                  size: widget.iconSize,
                  onTap: widget.onTapPlay,
                  playing: widget.isPlay,
                  testId: widget.playTestId,
                  testLabel: widget.playTestLabel,
                ),
              ),
            ),
            Visibility(
              visible: !widget.showWave && widget.width != null,
              child: Expanded(
                child: Container(
                  alignment: widget.textAlignment,
                  margin: EdgeInsets.only(right: widget.hideAudio ? 0 : widget.iconSize??56.wMin),
                  child: AutoSizeText(
                    widget.text,
                    maxLines: 1,
                    minFontSize: 6,
                    style: TextStyle(
                      fontSize: widget.fontSize??48.wMin,
                      color: widget.fontColor,
                      fontWeight: FontWeight.w600,
                      fontFamily: widget.packageFont,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
            Visibility(
              visible: !widget.showWave && widget.width == null,
              child: Theme(
                data: Theme.of(context),
                child: AutoSizeText(
                  widget.text,
                  minFontSize: 6,
                  style: TextStyle(
                    fontSize: widget.fontSize??48.wMin,
                    color: widget.fontColor,
                    fontWeight: FontWeight.w600,
                    fontFamily: widget.packageFont,
                    height: 1.25,
                  ),
                ),
              ),
            ),
            Visibility(
              visible: widget.showWave,
              child: PlayAudioWaveWidget(
                key: ValueKey(widget.isPlay),
                playing: widget.isPlay,
                audioDuration: widget.audioDuration,
                height: 50.wMin,
                width: 150.wMin,
              ),
            ),
          ],
        ),
      );
    }

      if(widget.hideBack){
        final Widget tapBodyWidget = GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 200),
          scale: widget.isSelected ? 1.05 : 1,
            child: buildBodyContent(),
        ),
      );
        if (widget.testId == null || widget.testId!.isEmpty) return tapBodyWidget;
        return TestBoxWidget(id: widget.testId!, label: widget.testLabel, child: tapBodyWidget);
    }

      final Widget tapBodyWidget = GestureDetector(
      onTap: widget.onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        scale: widget.isSelected ? 1.05 : 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius??16.wMin),
          child: Container(
            padding: EdgeInsets.all(1.wMin),
            key: mainKey,
            child: Container(
              padding: widget.padding??EdgeInsets.only(
                left: 30.wMin, 
                top: 10.wMin, 
                right: 30.wMin, 
                bottom: 10.wMin,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius??16.wMin),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.6),
                  width: widget.borderWidth??1.wMin,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: widget.backColor??[
                    const Color.fromRGBO(236, 236, 236, 0.4),
                    const Color.fromRGBO(178, 178, 178, 0.3),
                  ],
                ),
              ),
                child: buildBodyContent(),
            ),
          ),
        ),
      ),
    );
      if (widget.testId == null || widget.testId!.isEmpty) return tapBodyWidget;
      return TestBoxWidget(id: widget.testId!, label: widget.testLabel, child: tapBodyWidget);
  }
}
