import 'dart:math';

import 'package:flutter/widgets.dart';

class GlowContainer extends StatefulWidget {
  
  GlowContainer({
    required this.gradientColors,
    required this.child,
    this.glowRadius = 4.0,
    this.showAnimatedBorder = true,
    this.rotationDuration = const Duration(seconds: 2),
    this.transitionDuration = const Duration(milliseconds: 300),
    this.containerOptions = const ContainerOptions(),
    this.glowLocation = GlowLocation.both,
    super.key,
  })  : assert(
          gradientColors.isNotEmpty,
          'gradientColors must have at least 1 color',
        ),
        assert(
          glowRadius >= 0,
          'glowRadius must be a positive number',
        ),
        assert(
          rotationDuration > Duration.zero,
          'rotationDuration must be greater than 0',
        ),
        assert(
          transitionDuration > Duration.zero,
          'transitionDuration must be greater than 0',
        );

  /// The list of colors used to create the glowing effect
  ///
  /// This list is used to create the [glowColors] variable that is used in the
  /// [AnimatedBorderPainter] to control the glow effect.
  ///
  /// If the [gradientColors] list has only one color, the [glowColors] will be
  /// created by duplicating the single color. Otherwise, the [glowColors] will
  /// be populated with the same colors as the [gradientColors] list, with the
  /// last color duplicated to create a continuous glow effect.
  final List<Color> gradientColors;

  /// Whether the animated border should be shown
  ///
  /// This variable is used to control whether to render the animated border or
  /// the the static color passed inside the [containerOptions.borderColor].
  final bool showAnimatedBorder;

  /// The glow radius
  ///
  /// This will effect the size of the glow. By design the glow will be rendered
  /// outside of the widget borders.
  ///
  /// This value must be greater than or equal to 0. If [glowRadius] is 0, the
  /// glow will not be rendered.
  final double glowRadius;

  /// The duration one one rotation animation of the [gradientColors] along the
  /// container borders
  final Duration rotationDuration;

  /// The duration for the transition animation between the animated border and
  /// the static color.
  final Duration transitionDuration;

  /// The [child] contained by the container.
  ///
  /// If null, and if the [constraints] are unbounded or also null, the
  /// container will expand to fill all available space in its parent, unless
  /// the parent provides unbounded constraints, in which case the container
  /// will attempt to be as small as possible.
  ///
  /// {@macro flutter.widgets.ProxyWidgets.child}
  final Widget? child;

  /// The options for the container
  final ContainerOptions containerOptions;

  /// The location of the glow in the container
  ///
  /// See [GlowLocation] for more information
  final GlowLocation glowLocation;

  @override
  State<GlowContainer> createState() => _GlowContainerState();
}

class _GlowContainerState extends State<GlowContainer>
    with TickerProviderStateMixin {
  // The maximum alpha value
  static const int _maxAlpha = 255;

  // The glow colors actually used in the Painter
  late List<Color> _glowColors;

  // The rotation controller
  late AnimationController _rotationController;
  late Animation<double> _angleAnimation;

  // The transition controller
  late AnimationController _transitionController;
  late Animation<double> _transitionAnimation;

  @override
  void initState() {
    super.initState();

    _glowColors = List<Color>.from(
      <Color>[...widget.gradientColors, widget.gradientColors.first],
    );

    _rotationController = AnimationController(
      vsync: this,
      duration: widget.rotationDuration,
    );

    _angleAnimation =
        Tween<double>(begin: 0, end: 2 * pi).animate(_rotationController);

    _transitionController = AnimationController(
      vsync: this,
      duration: widget.transitionDuration,
    );

    _transitionAnimation = Tween<double>(
      begin: 0,
      end: _maxAlpha.toDouble(),
    ).animate(_transitionController);

    if (widget.showAnimatedBorder && widget.gradientColors.length > 1) {
      _rotationController.repeat();
    }

    // If the widget's showAnimatedBorder is false, the transition animation
    // should be set to the maximum alpha value since the colors are not visible
    if (!widget.showAnimatedBorder) {
      _transitionController.value = _maxAlpha.toDouble();
    }
  }

  @override
  void didUpdateWidget(covariant final GlowContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The rotation animation should start when this conditions are met:
    // 1. The controller is not animating
    // 2. The Widget's colors list has more than 1 color
    // 3. The Widget's showAnimatedBorder is true
    //
    // If the rotationController duration as changed the controller should call
    // `repeat()` even if the controller is already animating.
    final bool shouldBeRotating =
        widget.showAnimatedBorder && widget.gradientColors.length > 1;

    // The transition animation should start when this conditions are met:
    // 1. The Widget's showAnimatedBorder has changed its value to `true` or
    // `false`
    //
    // The direction of the transition it's controlled by the Widget's
    // showAnimatedBorder value
    final bool shouldStartTransitionAnimation =
        oldWidget.showAnimatedBorder != widget.showAnimatedBorder;

    if (oldWidget.gradientColors != widget.gradientColors) {
      _glowColors = List<Color>.from(
        <Color>[...widget.gradientColors, widget.gradientColors.first],
      );
    }

    if (oldWidget.rotationDuration != widget.rotationDuration) {
      _rotationController.duration = widget.rotationDuration;
    }

    if (oldWidget.transitionDuration != widget.transitionDuration) {
      _transitionController.duration = widget.transitionDuration;
    }

    // Updating the rotation animation
    if (!shouldBeRotating && _rotationController.isAnimating) {
      if (!shouldStartTransitionAnimation) {
        _rotationController.stop();
      }
    }
    if (shouldBeRotating &&
        (!_rotationController.isAnimating ||
            oldWidget.rotationDuration != widget.rotationDuration)) {
      _rotationController.repeat();
    }

    // Updating the transition animation
    if (shouldStartTransitionAnimation) {
      if (widget.showAnimatedBorder) {
        _transitionController.reverse();
      } else {
        _transitionController.forward().whenComplete(
          () {
            _rotationController.stop();
          },
        );
      }
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _transitionController.dispose();
    super.dispose();
  }

  @override
  Widget build(final BuildContext context) => AnimatedBuilder(
        animation: _transitionAnimation,
        builder: (final BuildContext context, final Widget? child) =>
            AnimatedBuilder(
          animation: _rotationController,
          builder: (final BuildContext context, final Widget? child) =>
              CustomPaint(
            painter: AnimatedBorderPainter(
              angle: _angleAnimation.value,
              radius: widget.containerOptions.borderRadius,
              margin: widget.containerOptions.margin,
              glowLocation: widget.glowLocation,
              textDirection:
                  Directionality.maybeOf(context) ?? TextDirection.ltr,
              glowRadius: widget.glowRadius,
              gradientColors: _glowColors
                  .map(
                    (final Color c) => c.withAlpha(
                      _maxAlpha - _transitionAnimation.value.toInt(),
                    ),
                  )
                  .toList(),
              borderSide: widget.containerOptions.borderSide,
            ),
            child: Container(
              margin: widget.containerOptions.margin,
              padding: widget.containerOptions.padding,
              width: widget.containerOptions.width,
              height: widget.containerOptions.height,
              alignment: widget.containerOptions.alignment,
              clipBehavior: widget.containerOptions.clipBehavior,
              constraints: widget.containerOptions.constraints,
              decoration: BoxDecoration(
                border: Border.all(
                  width: widget.containerOptions.borderSide.width,
                  color: widget.containerOptions.borderSide.color.withAlpha(
                    widget.glowLocation == GlowLocation.outerOnly
                        ? _maxAlpha
                        : _transitionAnimation.value.toInt(),
                  ),
                  strokeAlign: widget.containerOptions.borderSide.strokeAlign,
                  style: widget.containerOptions.borderSide.style,
                ),
                borderRadius: BorderRadius.circular(
                  widget.containerOptions.borderRadius,
                ),
                color: widget.containerOptions.backgroundColor,
              ),
              child: widget.child,
            ),
          ),
        ),
      );
}


class ContainerOptions {
  /// Creates options for customizing the appearance and behavior of a
  /// rectangular container used in the [GlowContainer].
  const ContainerOptions({
    this.width,
    this.height,
    this.borderRadius = 0.0,
    this.padding,
    this.margin,
    this.clipBehavior = Clip.none,
    this.alignment,
    this.backgroundColor,
    this.constraints,
    this.borderSide = const BorderSide(),
  });

  /// The width of the container.
  ///
  /// If null, the container default behavior will be used
  final double? width;

  /// The height of the container.
  ///
  /// If null, the container default behavior will be used
  final double? height;

  /// The border radius of the container.
  ///
  /// This value will be used in `BorderRadius.circular(borderRadius)`, by
  /// default the value will be 0.0
  final double borderRadius;

  /// The padding of the container.
  ///
  /// If null, the container default behavior will be used
  final EdgeInsetsGeometry? padding;

  /// The margin of the container.
  ///
  /// If null, the container default behavior will be used
  final EdgeInsetsGeometry? margin;

  /// The clip behavior of the container.
  ///
  /// The default value is [Clip.none]
  final Clip clipBehavior;

  /// The alignment of the container.
  ///
  /// If null, the container default behavior will be used
  final AlignmentGeometry? alignment;

  /// The background color of the container.
  ///
  /// If null, the container default behavior will be used
  final Color? backgroundColor;

  /// The constraints of the container.
  ///
  /// If null, the container default behavior will be used
  final BoxConstraints? constraints;

  /// The characteristics of the border of the container.
  final BorderSide borderSide;
}

/// A custom painter used to draw a rotating gradient border around a
/// rectangular container.
class AnimatedBorderPainter extends CustomPainter {
  /// The constructor for the [AnimatedBorderPainter] class.
  ///
  /// Inside it uses the provided [angle], [radius], [thickness], [glowRadius],
  /// and [gradientColors] to draw a rotating gradient border around a
  /// rectangular container. In the specific it uses [SweepGradient] to create a
  /// gradient along the border of the container, and uses [MaskFilter.blur] to
  /// apply a blur effect to the gradient to create a glowing effect.
  AnimatedBorderPainter({
    required this.angle,
    required this.gradientColors,
    this.margin,
    this.radius = 0,
    this.glowRadius = 2.0,
    this.textDirection = TextDirection.ltr,
    this.borderSide,
    this.glowLocation = GlowLocation.both,
  })  : assert(
          gradientColors.length > 1,
          'AnimatedBorderPainter requires at least two colors to create a gradient',
        ),
        assert(
          glowRadius >= 0,
          'AnimatedBorderPainter glowRadius must be greater than or equal to 0',
        ),
        assert(
          radius >= 0,
          'AnimatedBorderPainter radius must be greater than or equal to 0',
        ),
        assert(
          margin == null ||
              margin is EdgeInsets ||
              margin is EdgeInsetsDirectional ||
              margin.isNonNegative,
          'margin must be null or of type EdgeInsets or EdgeInsetsDirectional. '
          'If margin is not null, it must be non-negative.',
        ),
        _hiddenBorderSide = borderSide ?? const BorderSide();

  /// The radius of the border.
  ///
  /// Defaults to 0.
  final double radius;

  /// The angle of the gradient.
  ///
  /// Is it uses to determine the position of the colors along the border and
  /// the glowing effect.
  final double angle;

  /// The radius of the glowing effect.
  ///
  /// Defaults to 2.
  final double glowRadius;

  /// The colors of the gradient.
  ///
  /// The length of the list should be at least 2.
  ///
  /// The gradient is created using [SweepGradient] and is rotated by the
  /// provided [angle] to create a rotating gradient.
  final List<Color> gradientColors;

  /// The margin of the container.
  ///
  /// This variable MUST be of type [EdgeInsets] or
  /// [EdgeInsetsDirectional] in order to be used. In this way is possibile to
  /// add correctly the margin of a container.
  ///
  /// This will modify where the gradient is drawn
  final EdgeInsetsGeometry? margin;

  /// The text direction used in the app.
  ///
  /// Is used to resolve the correct direction of the margin in the glowing
  /// effect.
  final TextDirection textDirection;

  /// The border side used to correct render the border.
  final BorderSide? borderSide;

  /// The correct computed border side.
  final BorderSide _hiddenBorderSide;

  /// The glow location.
  ///
  /// It allows the user to decide where the effect is located.
  final GlowLocation glowLocation;

  @override
  void paint(final Canvas canvas, final Size size) {
    late ({
      double left,
      double top,
      double right,
      double bottom,
    }) marginRecord;

    switch (margin?.runtimeType) {
      case == EdgeInsets:
        final EdgeInsets localMargin = margin! as EdgeInsets;
        marginRecord = (
          left: localMargin.left,
          top: localMargin.top,
          right: localMargin.right,
          bottom: localMargin.bottom
        );
      case == EdgeInsetsDirectional when textDirection == TextDirection.ltr:
        final EdgeInsetsDirectional localMargin =
            margin! as EdgeInsetsDirectional;
        marginRecord = (
          left: localMargin.start,
          top: localMargin.top,
          right: localMargin.end,
          bottom: localMargin.bottom,
        );
      case == EdgeInsetsDirectional when textDirection == TextDirection.rtl:
        final EdgeInsetsDirectional localMargin =
            margin! as EdgeInsetsDirectional;
        marginRecord = (
          left: localMargin.end,
          top: localMargin.top,
          right: localMargin.start,
          bottom: localMargin.bottom,
        );
      default:
        marginRecord = (
          left: 0,
          top: 0,
          right: 0,
          bottom: 0,
        );
    }

    final Rect rect = Rect.fromLTWH(
      marginRecord.left,
      marginRecord.top,
      size.width - marginRecord.left - marginRecord.right,
      size.height - marginRecord.top - marginRecord.bottom,
    );

    final RRect borderRect = BorderRadius.circular(radius).toRRect(rect);

    final Shader shader = SweepGradient(
      colors: gradientColors,
      transform: GradientRotation(angle),
    ).createShader(rect);

    final Paint gradientPaint = Paint()..shader = shader;

    // Draw the border effect if it's not outer only
    if (glowLocation.shouldPaintBorder) {
      if (_hiddenBorderSide.width == 0.0) {
        gradientPaint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.0;
        canvas.drawRRect(borderRect, gradientPaint);
      } else {
        gradientPaint
          ..style = PaintingStyle.fill
          ..color = gradientColors[0];
        final RRect inner = borderRect.deflate(_hiddenBorderSide.strokeInset);
        final RRect outer = borderRect.inflate(_hiddenBorderSide.strokeOutset);
        canvas.drawDRRect(outer, inner, gradientPaint);
      }
    }

    // final RRect inner = testRect.deflate(strokeInset);
    // final RRect outer = testRect.inflate(strokeOutset);
    // Early return if border only since there is no need to draw the glow
    if (!glowLocation.shouldPaintGlow) {
      return;
    }

    final RRect glowRrect = borderRect.inflate(_hiddenBorderSide.strokeOutset);

    gradientPaint
      ..style = PaintingStyle.fill
      ..strokeWidth = glowRadius
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowRadius);

    canvas.drawRRect(glowRrect, gradientPaint);
  }

  @override
  bool shouldRepaint(covariant final AnimatedBorderPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.angle != angle ||
      oldDelegate.glowRadius != glowRadius ||
      oldDelegate.gradientColors != gradientColors ||
      oldDelegate.margin != margin ||
      oldDelegate.textDirection != textDirection ||
      oldDelegate.borderSide != borderSide;
}

/// {@template gl_glow_location}
/// Enum that defines where the glow is located on the container.
///
/// * `both` - The glow is located on both the border and the outer part of the container.
/// * `borderOnly` - The glow is located only on the border of the container.
/// * `outerOnly` - The glow is located only on the outer part of the container.
/// {@endtemplate}
enum GlowLocation {
  /// The glow is located on both the border and the outer part of the container.
  both,

  /// The glow is located only on the border of the container.
  borderOnly,

  /// The glow is located only on the outer part of the container.
  outerOnly;

  /// Whether the border should be painted.
  bool get shouldPaintBorder => this != GlowLocation.outerOnly;

  /// Whether the glow should be painted.
  bool get shouldPaintGlow => this != GlowLocation.borderOnly;
}