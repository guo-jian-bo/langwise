import 'package:flutter/material.dart';
import 'package:quiz_play/component/component.dart';
import 'package:ui_essentials/ui_essentials.dart';

class VtMatchSuccessfulPage extends StatefulWidget {
  const VtMatchSuccessfulPage({super.key});

  @override
  State<VtMatchSuccessfulPage> createState() => _VtMatchSuccessfulPageState();
}

class _VtMatchSuccessfulPageState extends State<VtMatchSuccessfulPage> with TickerProviderStateMixin {
  late AnimationController _controller;

  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      lowerBound: 0,
      upperBound: 1,
      vsync: this,
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.fastOutSlowIn,
    );

    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.center,
        child: ScaleTransition(
          scale: _animation,
          child: SuccessfulTipWidget(
            key: const ValueKey('succeed'),
            width: 374.wMin,
            height: 374.wMin,
            borderRadius: Dimens.dn_73.wMin,
            scale: true,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
