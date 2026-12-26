import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quiz_play/component/test_box_widget.dart';
import 'package:ui_essentials/ui_essentials.dart';

class LightBulbWidget extends StatefulWidget {
  /// 112.wMin
  final double? width;
  final double? height;
  /// start=0停止 start=1时间过后闪烁 start=2立即闪烁
  final int start;
  final int flashCount;
  /// 开始闪烁
  final Function()? onTap;
  /// 当前灯泡按钮的测试 id。
  final String? testId;

  /// 当前灯泡按钮的测试语义文案。
  final String? testLabel;
  const LightBulbWidget({
    super.key, 
    this.width, 
    this.height,
    this.start = 1,
    this.flashCount = 10,
    this.onTap,
    this.testId,
    this.testLabel,
  });

  @override
  State<LightBulbWidget> createState() => _LightBulbWidgetState();
}

class _LightBulbWidgetState extends State<LightBulbWidget> with TickerProviderStateMixin{
  late AnimationController tipsAnimationController;
  Timer? tipsTimer;

  int tipsCount = 2;

  bool tapFlag = false;

  bool tapBigFlag = false;

  @override
  void initState() {
    super.initState();
    tipsAnimationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));

    tipsAnimationController.addStatusListener((state){
      if (tipsCount <= 0) {
        tipsAnimationController.reverse();
        initTipsTimer(); 
      }else{
        if(state == AnimationStatus.completed) {
          tipsCount--;
          tipsAnimationController.reverse();
        }else if(state == AnimationStatus.dismissed){
          tipsAnimationController.forward();
        }
      }
      
    });
    initTipsTimer();

  }

  void initTipsTimer(){
    if(widget.start == 0) return;
    tipsTimer?.cancel();
    tipsTimer = null;
    tipsTimer = Timer.periodic(const Duration(seconds: 15), (t){
      tipsCount = widget.flashCount;
      t.cancel();
      tipsAnimationController.forward(from: 0);
      tapFlag = true;
      if(mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant LightBulbWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(widget.start != oldWidget.start){
      if(widget.start == 1){
        tapFlag = false;
        initTipsTimer();
      }else if(widget.start == 2){
        tapFlag = true;
        tipsCount = widget.flashCount;
        tipsAnimationController.forward(from: 0);
      }else{
        tipsTimer?.cancel();
        tipsTimer = null;
        tipsCount = 0;
        tapFlag = false;
        tipsAnimationController.reverse();
      }
      if(mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    tipsTimer?.cancel();
    tipsAnimationController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    final Widget bodyWidget = AnimatedOpacity(
      duration: const Duration(milliseconds: 100),
      opacity: tapFlag ? 1 : 0,
      child: GestureDetector(
        onTapDown: (details) {
          if(!tapFlag) return;
          setState(() {
            tapBigFlag = true;
          });
        },
        onTapCancel: () {
          setState(() {
            tapBigFlag = false;
          });
        },
        onTapUp: (details) {
          if(!tapFlag) return;
          setState(() {
            tapBigFlag = false;
          });
          widget.onTap?.call();
        },
        child: AnimatedScale(
          duration: const Duration(milliseconds: 100),
          scale: tapBigFlag ? 1.1 : 1,
          child: SizedBox(
            width: widget.width??(112.wMin),
            height: widget.height??(112.wMin),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Image.asset(
                  "assets/images/light_bulb_dark.png",
                  package: "quiz_play",
                  width: widget.width??(112.wMin),
                  height: widget.height??(112.wMin),
                ),
                AnimatedBuilder(
                  animation: tipsAnimationController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: tipsAnimationController.value,
                      child: Image.asset(
                        "assets/images/light_bulb_light.png",
                        package: "quiz_play",
                        width: widget.width??(112.wMin) - 15.wMin,
                        height: widget.height??(112.wMin) - 15.wMin,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (widget.testId == null || widget.testId!.isEmpty) return bodyWidget;
    return TestBoxWidget(id: widget.testId!, label: widget.testLabel, child: bodyWidget);
  }
}
