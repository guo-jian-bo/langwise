import 'package:flutter/material.dart';
import 'package:flutter_confetti/flutter_confetti.dart';
import 'package:ui_essentials/ui_essentials.dart';

import 'config.dart';

class AnimationUtils{

  static AnimationController? toOffset({
    required Offset begin, 
    required Offset end, 
    required TickerProvider that,
    int milliseconds = 200,
    Curve curve = Curves.linear,
    bool Function(Offset, double)? onUpdate, 
    void Function()? onCompleted,
  }){
    try {
      final AnimationController matchController = AnimationController(
        vsync: that,
        duration: Duration(milliseconds: milliseconds), 
      );

      final Animation<Offset> animation = Tween<Offset>(
        begin: begin,
        end: end,
      ).animate(CurvedAnimation(
        parent: matchController,
        curve: curve,
      ));

      matchController.addListener(() {
        bool isUpdate = onUpdate?.call(animation.value, matchController.value)??false;
        if(!isUpdate) {
          matchController.dispose();
          onCompleted?.call();
          return;
        }
      });

      matchController.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          matchController.dispose();
          onCompleted?.call();
        }
      });
      matchController.forward();
      return matchController;
    } catch (_) {
      return null;   
    }
   
  }

    static void toAnimation({
      required double begin, 
      required double end, 
      required TickerProvider that,
      int milliseconds = 200,
      Curve curve = Curves.linear,
      void Function(double, double)? onUpdate, 
      void Function()? onCompleted,
    }){
      final AnimationController matchController = AnimationController(
        vsync: that,
        duration: Duration(milliseconds: milliseconds), 
      );

      final Animation<double> animation = Tween<double>(
        begin: begin,
        end: end,
      ).animate(CurvedAnimation(
        parent: matchController,
        curve: curve,
      ));

      matchController.addListener(() {
        onUpdate?.call(animation.value, matchController.value);
      });

      matchController.addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          matchController.dispose();
          onCompleted?.call();
        }
      });
      matchController.forward();
    }
  

  /// * 展示成功动画 （爆炸动画）
  /// * key: widget的key 爆炸动画在key位置的中心点爆炸
  static void showSuccessfulAnimation(GlobalKey key, BuildContext context){
    try {
      if(QuizPlayConfig.of(context).isDemo) return;
    } catch (e) {
      return;
    }
    RenderBox? ren = key.currentContext?.findRenderObject() as RenderBox?;
    if(ren == null) return;
    Offset topLeftOffset = ren.localToGlobal(Offset.zero);
    Size renSize = ren.size;
    Offset centerOffset = topLeftOffset + Offset(renSize.width / 2, renSize.height / 2);

    // 如果需要相对屏幕的比例
    Size screenSize = MediaQuery.of(context).size;
    double relativeX = centerOffset.dx / screenSize.width;
    double relativeY = centerOffset.dy / screenSize.height;

    ConfettiOptions options = ConfettiOptions(
      spread: 360,
      ticks: 20,
      gravity: 0,
      decay: 0.9,
      startVelocity: 25.wMin,
      x: relativeX,
      y: relativeY,
      particleCount: 10,
      colors: [
        const Color(0xffFFE400), 
        const Color(0xffFFBD00), 
        const Color(0xffE89400), 
        const Color(0xffFFCA6C),
        const Color(0xffFDFFB8),
      ],
    );
    Confetti.launch(
      context,
      options: options.copyWith(particleCount: 40, scalar: 1.2),
      particleBuilder: (index) => Star(),
    );
    Confetti.launch(context,
      options: options.copyWith(particleCount: 10, scalar: 0.75),
      particleBuilder: (index) => Star(),
    );
  }

}