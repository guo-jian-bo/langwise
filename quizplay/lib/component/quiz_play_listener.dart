import 'package:flutter/widgets.dart';

import '../models/eval_words_request_parameter_model.dart';
import '../models/eval_words_result_model.dart';
import '../models/quiz_operation_steps_model.dart';
import '../utils/quiz_audio_error_monitor.dart';

class QuizPlayListener {

  /// 点击播放器“页面类型”按钮（用于外层弹出页面类型选择器）
  final void Function(BuildContext context)? onPageTypeTap;

  /// 做完题目
  final void Function(QuizLogModel log)? onFinish;

  /// 中途的完整步骤结果 部分题目中途可能要求上报
  final void Function(QuizLogModel log)? onLogMidwayReport;

  /// 每一个步骤的回调 即每一个步骤结束的时候触发
  final void Function(QuizLogModel step)? onStep;

  /// 错误次数 即时触发 只有错误的时候触发 返回为false就可以不继续执行下面的操作
  final Future<bool> Function(int errorCount)? onErrorCount;

  /// 评测后获取单词的信息
  final Future<EvalWordsResultModel?> Function(EvalWordsRequestParameterModel reqData)? onEvalObtainWordData;

  /// 日志回调
  final void Function(dynamic data)? onLog;

  /// 加载网络音频状态回调 加载/播放成功返回true 加载/播放失败返回false
  final void Function(bool success, AudioErrorEvent? errorEvent, AudioPlaySuccessEvent? successEvent)? onAudioSourceStatus;

  QuizPlayListener({
    this.onPageTypeTap,
    this.onFinish,
    this.onLogMidwayReport,
    this.onErrorCount,
    this.onStep,
    this.onEvalObtainWordData,
    this.onLog,
    this.onAudioSourceStatus,
  });
}
