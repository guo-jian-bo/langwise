import 'eval_api_type.dart';
import 'eval_type.dart';

class EvalEntity {
  /// 评测语言类型
  final String langType;

  /// 评测类型
  final EvalApiType apiType;

  /// 评测内容(传给有道的是下面的txt)
  final String content;

  /// 录音文件
  final String audioFilePath;

  /// 评测的音标 不要 /
  final String? phoneSeq;

  /// 评测的句子、单词音频
  final String? voice;

  /// 是否需要先播放评测的音频
  final bool isPlayVoice = false;

  /// 音频的跳过时间
  final double? startAt;

  final double? endAt;

  /// 扩展字段
  final dynamic ext;

  // 传给有道的真正文本
  String get txt => content.replaceAll(' ', ' ');

  EvalEntity({
    this.langType = EvalType.TYPE_EN,
    required this.content,
    required this.apiType,
    required this.audioFilePath,
    this.voice,
    this.startAt,
    this.endAt,
    this.ext,
    this.phoneSeq,
  });
}

enum YDEvalApiType {
  /// 实时语音评测
  typeRealTimeEval,

  /// 语音评测
  typeVoiceEval,
}
