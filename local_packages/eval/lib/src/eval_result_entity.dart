import 'eval_type.dart';

/// 评测结果实体
class EvalResultEntity {
  /// 录音文件路径
  String path;

  /// 评测结果 xml 格式
  String result;

  /// 评测结果 转换后的 两种类型 ApiEvalVoiceResultEntity 与 ApiEvalStreamResultEntity
  /// 分别对应 语音评测与流式语音评测
  dynamic resultEntity;

  /// 转换前的base64字符
  String? resultBase64;

  /// 当前事件类型
  EvalEventType type;

  /// toast 文本
  String? toastText;

  /// 原文
  String? originText;

  /// 错误码
  String? errorCode;

  /// 评测语言类型
  String langType;

  EvalResultEntity({
    required this.path,
    required this.result,
    required this.type,
    this.resultEntity,
    this.toastText,
    this.originText,
    this.errorCode,
    this.resultBase64,
    this.langType = EvalType.TYPE_EN,
  });

  Map<String, dynamic> toJson() => {
        'path': path,
        'result': result,
        'resultEntity': resultEntity,
        'resultBase64': resultBase64,
        'type': type,
        'toastText': toastText,
        'originText': originText,
        'errorCode': errorCode,
        'langType': langType
      };
}

/// 当前事件类型
enum EvalEventType {
  /// 等待评测结果
  waitResult,

  /// 评测结果
  evalResult,

  /// 评测进度
  evalProgress,

  /// 错误情况
  error,

  /// toast
  toast,

  /// 没有检测到说话 超时 前置超时
  timeout,

  /// 取消
  close,
}
