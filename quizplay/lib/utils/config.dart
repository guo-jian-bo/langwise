import 'dart:async';

import 'package:flutter/material.dart';

import '../models/oral_evaluation_config.dart';
import '../models/quiz_play_show_config.dart';
import '../models/quiz_play_style.dart';
import '../quiz_play.dart';
import 'language_config.dart';

class QuizPlayConfig extends InheritedWidget{
  /// 是否是演示 如果是演示 禁止播放音频，禁止录
  final bool isDemo;
  /// 开始演示循环
  final bool playDemo;
  /// 传进来的字母音频数据
  final List<QuizLettersModel>? letters;
  /// 状态控制
  final StreamController<QuizStateType>? stateController;
  /// 播放音频设置倍速
  final double playSpeed;
  /// 播放倍速列表
  final List<double> playSpeedList;
  /// 语言code\
  final LanguageConfig languageConfig;
  /// 评测配置
  final OralEvaluationConfig oralEvaluationConfig;

  final QuizPlayStyle quizPlayStyle;

  /// 显示配置
  final QuizPlayShowConfig showConfig;
  
  final QuizPlayListener? listener;

  const QuizPlayConfig({
    super.key, 
    this.isDemo = true,
    this.playDemo = true,
    this.playSpeed = 1.0,
    this.playSpeedList = const [0.5, 0.8, 0.9, 1.0, 1.1, 1.2, 1.5, 1.75, 2.0],
    this.languageConfig = const LanguageConfig(),
    this.oralEvaluationConfig = const OralEvaluationConfig(),
    this.letters,
    this.stateController,
    this.quizPlayStyle = const QuizPlayStyle(),
    required super.child,
    this.showConfig = const QuizPlayShowConfig(),
    this.listener,
  });

  // 提供一个便捷方法，用于从 BuildContext 获取 QuizPlayConfig
  static QuizPlayConfig of(BuildContext context) {
    try {
      QuizPlayConfig? res = context.dependOnInheritedWidgetOfExactType<QuizPlayConfig>();
      res ??= context.findAncestorWidgetOfExactType<QuizPlayConfig>();
      return res ?? QuizPlayConfig(isDemo: true, child: Container());
    } catch (e) {
      return QuizPlayConfig(isDemo: true, child: Container());
    }
  }

  @override
  bool updateShouldNotify(QuizPlayConfig oldWidget) {
    return oldWidget.isDemo != isDemo || 
    oldWidget.playDemo != playDemo || 
    oldWidget.letters != letters || 
    oldWidget.stateController != stateController || 
    oldWidget.playSpeed != playSpeed ||
    oldWidget.playSpeedList != playSpeedList ||
    oldWidget.quizPlayStyle != quizPlayStyle ||
    oldWidget.listener != listener; // 变化时通知依赖的 widget
  }
} 
