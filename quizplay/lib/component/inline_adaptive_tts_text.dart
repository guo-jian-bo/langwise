import 'dart:math';

import 'package:flutter/material.dart';
import 'package:quiz_play/component/play_icon_button.dart';
import 'package:ui_essentials/ui_essentials.dart';
import 'dart:io';


class InlineAdaptiveTtsText extends StatelessWidget {
  final String text;
  final bool showAudioPlayButton;
  final bool playing;
  final int maxLines;
  final double minFontSize;
  final double maxFontSize;
  final TextStyle style;
  final TextAlign textAlign;
  final double? fallbackWidth;
  final bool autoAlignSingleLine;
  final TextAlign singleLineTextAlign;
  final TextAlign multiLineTextAlign;
  final bool showBorder;





  const InlineAdaptiveTtsText({
    super.key,
    required this.text,
    required this.showAudioPlayButton,
    required this.playing,
    required this.maxLines,
    required this.minFontSize,
    required this.maxFontSize,
    required this.style,
    this.textAlign = TextAlign.center,
    this.fallbackWidth,
    this.autoAlignSingleLine = false,
    this.singleLineTextAlign = TextAlign.center,
    this.multiLineTextAlign = TextAlign.left,
    this.showBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        
        final direction = Directionality.of(context);
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : (fallbackWidth ?? 320.wMin);
        final availableHeight =
            constraints.hasBoundedHeight ? constraints.maxHeight : double.infinity;
        final platformTightenFactor = Platform.isAndroid ? 0.8 : 1.0;
        final baseFontSize =
            _resolveFontSize(availableWidth, availableHeight, direction);
        final fontSize = max(minFontSize, baseFontSize * platformTightenFactor);
        final iconSize = showAudioPlayButton
            ? fontSize.clamp(12.0, 56.wMin).toDouble()
            : 0.0;
        final iconGap = showAudioPlayButton ? max(6.wMin, fontSize * 0.18) : 0.0;
        final effectiveStyle = style.copyWith(fontSize: fontSize, height: 1.15);
        final resolvedTextAlign = autoAlignSingleLine
            ? (_isSingleLine(
                    fontSize, availableWidth, availableHeight, direction)
                ? singleLineTextAlign
                : multiLineTextAlign)
            : textAlign;

        if (!showAudioPlayButton) {
          return SizedBox(
            width: availableWidth,
            child: Text(
              text,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              textAlign: resolvedTextAlign,
              style: effectiveStyle,
            ),
          );
        }

        return SizedBox(
          width: availableWidth,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: text),
                WidgetSpan(
                  child: Padding(
                    padding: EdgeInsets.only(left: iconGap),
                    child: IgnorePointer(
                      ignoring: true,
                      child: PlayIconButton(
                        showBorder: showBorder,
                        size: iconSize,
                        playing: playing,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            textAlign: resolvedTextAlign,
            style: effectiveStyle,
          ),
        );
      },
    );
  }

  double _resolveFontSize(
      double maxWidth, double maxHeight, TextDirection direction) {
    double low = minFontSize;
    double high = maxFontSize;
    double best = minFontSize;
    for (int i = 0; i < 18; i++) {
      final mid = (low + high) / 2;
      if (_fits(mid, maxWidth, maxHeight, direction)) {
        best = mid;
        low = mid;
      } else {
        high = mid;
      }
    }
    return best;
  }

  bool _fits(
      double fontSize, double maxWidth, double maxHeight, TextDirection direction) {
    final painter = _buildPainter(fontSize, direction);
    painter.layout(maxWidth: maxWidth);
    final heightFits = maxHeight.isInfinite || painter.height <= maxHeight;
    return !painter.didExceedMaxLines && heightFits;
  }

  bool _isSingleLine(
      double fontSize, double maxWidth, double maxHeight, TextDirection direction) {
    final painter = _buildPainter(fontSize, direction);
    painter.layout(maxWidth: maxWidth);
    final heightFits = maxHeight.isInfinite || painter.height <= maxHeight;
    if (painter.didExceedMaxLines || !heightFits) return false;
    return painter.computeLineMetrics().length <= 1;
  }

  TextPainter _buildPainter(double fontSize, TextDirection direction) {
    final effectiveStyle = style.copyWith(fontSize: fontSize, height: 1.15);
    final iconSize = showAudioPlayButton
        ? fontSize.clamp(12.0, 56.wMin).toDouble()
        : 0.0;
    final iconGap = showAudioPlayButton ? max(6.wMin, fontSize * 0.18) : 0.0;

    final spans = <InlineSpan>[TextSpan(text: text)];
    final placeholders = <PlaceholderDimensions>[];
    if (showAudioPlayButton) {
      spans.add(const WidgetSpan(child: SizedBox.shrink()));
      placeholders.add(
        PlaceholderDimensions(
          size: Size(iconSize + iconGap, iconSize),
          alignment: PlaceholderAlignment.middle,
        ),
      );
    }

    final painter = TextPainter(
      text: TextSpan(style: effectiveStyle, children: spans),
      textAlign: textAlign,
      textDirection: direction,
      maxLines: maxLines,
      ellipsis: '…',
    );
    if (placeholders.isNotEmpty) {
      painter.setPlaceholderDimensions(placeholders);
    }
    return painter;
  }
}
