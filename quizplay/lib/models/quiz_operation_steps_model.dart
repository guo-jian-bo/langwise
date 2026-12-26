


class QuizLogModel{
  /// 是否上报
  bool isReport = true;
  /// 题目id
  int? exerciseId;
  /// 题目开始时间
  DateTime? startTime;
  /// 题目结束时间
  DateTime? endTime;
  /// 状态 跳过的话是[QuizLogStatus.skipping]
  String? status;
  /// 类型 [QuizLogMode]
  String? mode;
  /// 操作步骤
  List<QuizLogStepModel> steps = [];

  /// 时长
  Duration get duration{
    if(startTime == null || endTime == null) return Duration.zero;
    return endTime!.difference(startTime!);
  }

  /// 时长 utc
  Duration get durationUtc{
    if(startTime == null || endTime == null) return Duration.zero;
    return endTime!.toUtc().difference(startTime!.toUtc());
  }

  QuizLogModel({
    this.exerciseId,
    this.startTime,
    this.endTime,
    this.status = QuizLogStatus.completed,
    this.mode = QuizLogMode.match,
  });

}

class QuizLogStepModel{
  /// 开始时间
  DateTime? startTime;
  /// 结束时间
  DateTime? endTime;
  /// 类型 [QuizLogMode]
  String? mode;
  /// 触发方式 [QuizLogTrigger]
  String? trigger;
  /// 
  QuizLogStepDetails? details;

  /// 时长
  Duration get duration{
    if(startTime == null || endTime == null) return Duration.zero;
    return endTime!.difference(startTime!);
  }

  /// 时长 utc
  Duration get durationUtc{
    if(startTime == null || endTime == null) return Duration.zero;
    return endTime!.toUtc().difference(startTime!.toUtc());
  }

  QuizLogStepModel({
    this.startTime,
    this.endTime,
    this.mode = QuizLogMode.match,
    this.trigger,
    this.details,
  });

  QuizLogStepModel copyWith(){
    return QuizLogStepModel(
      startTime: startTime,
      endTime: endTime,
      mode: mode,
      trigger: trigger,
      details: QuizLogStepDetails(
        target: details?.target,
        match: details?.match,
        similarity: details?.similarity,
        pool: details?.pool,
      ),
    );
  }

  @override
  String toString() {
    return '{"startTime": "${startTime?.toIso8601String()}", "endTime": "${endTime?.toIso8601String()}", "mode": "$mode", "trigger": "$trigger", "details": $details}';
  }

}

class QuizLogStepDetails{
  /// String
  String? recordId;
  /// 目标
  String? target;
  /// 匹配内容
  String? match;
  /// 相似度 0 - 100
  double? similarity;
  /// 选项池
  List<String>? pool;

  QuizLogStepDetails({
    this.recordId,
    this.target,
    this.match,
    this.similarity,
    this.pool,
  });
}


class QuizLogMode{
  /// 匹配
  static const String match = 'match';
  /// 相似度
  static const String similarity = 'similarity';
}

/// "click", "drag", "keyboard", "voice", "swipe", "double_click", "long_press"
class QuizLogTrigger{
  /// 点击
  static const String click = 'click';
  /// 拖动
  static const String drag = 'drag';
  /// 键盘
  static const String keyboard = 'keyboard';
  /// 语音
  static const String voice = 'voice';
  /// 滑动
  static const String swipe = 'swipe';
  /// 双击
  static const String doubleClick = 'double_click';
  /// 长按
  static const String longPress = 'long_press';
}

class QuizLogStatus{
  /// 成功
  static const String completed = 'completed';
  /// 失败
  static const String failed = 'failed';
  /// 跳过
  static const String skipping = 'skipping';
}


// ```json
// [
//   {
//     "teamId": Long("3633"),
//     "memberId": Long("380096440"),
//     "exerciseId": Long("187987"),
//     "startTime": ISODate("2025-08-27T08:35:27.324Z"),
//     "duration": 9,
//     "score": Int32("100"),
//     "steps": [
//       {
//         "startTime": ISODate("2025-08-27T08:35:27.324Z"),
//         "duration": 2,
//         "mode": "match",
//         "trigger": "click",//"drag", "keyboard", "voice", "swipe", "double_click", "long_press"
//         "details": {
//             "target": "0",
//             "match": "rabbit",
//             "pair":["girl" ,"boy"],
//             "similarity": null
//         }
//     }],
//   },
//     {
//     "teamId": Long("3633"),
//     "memberId": Long("380096440"),
//     "exerciseId": Long("187987"),
//     "startTime": ISODate("2025-08-27T08:35:27.324Z"),
//     "duration": 9,
//     "status":"completed",//"failed" "skipping"
//     "score": Int32("100"),
//     "steps": [
//       {
//         "startTime": ISODate("2025-08-27T08:35:27.324Z"),
//         "duration": 2,
//         "mode": "similarity",
//         "trigger": "click",//"drag", "keyboard", "voice", "swipe", "double_click", "long_press"
//         "details": {
//             "target": "r",
//             "similarity": 0.11,
//             "match": null
//         }
//     }],
//   }
// ]
// ```
