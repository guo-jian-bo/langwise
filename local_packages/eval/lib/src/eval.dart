import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:wise_http/wise_http.dart';
import 'api_eval_voice_result_entity.dart';
import 'eval_config.dart';
import 'eval_entity.dart';
import 'eval_result_entity.dart';
import 'eval_type.dart';
import 'eval_util.dart';

typedef OnResultListener = void Function(EvalResultEntity result);

class Eval {
  final EvalConfig evalConfig;

  OnResultListener? _listener;

  Eval({required this.evalConfig});

  // 开始评测
  void start(EvalEntity entity, {
    String rate = "16000",
    String channel = "1",
    String format = "wav",
    String docType = "json",
    String type = "1",
    String signType = "v2",
  }) async {
    // UUID
    var salt = const Uuid().v1();
    debugPrint("开始编码 准备发起请求 当前时间:${DateTime.now()}");
    // 要评测的音频文件的Base64编码字符串
    assert(entity.audioFilePath.isNotEmpty, 'audioFilePath cannot be empty.');
    assert(entity.audioFilePath.contains(format), 'audioFilePath must be in $format format.');

    String? q;
    if (entity.audioFilePath.isNotEmpty && entity.audioFilePath.contains(format)) {
      q = await EvalUtil.loadAsBase64(entity.audioFilePath) ?? "";
    }
    debugPrint("准备发起请求 当前时间:${DateTime.now()}");
    final int curTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final String signStr = "${evalConfig.appKey}${EvalUtil.truncate(q) ?? ''}$salt$curTime${evalConfig.appSecret}";

    final FormData formData = entity.phoneSeq == null || entity.phoneSeq!.isEmpty
        ? FormData.fromMap({
            "text": entity.txt,
            "langType": entity.langType,
            "appKey": evalConfig.appKey,
            "format": format,
            "rate": rate,
            "channel": channel,
            "docType": docType,
            "type": type,
            "salt": salt,
            "curtime": curTime,
            "signType": signType,
            "q": q,
            "sign": EvalUtil.getDigest(signStr),
          })
        : FormData.fromMap({
            "text": entity.txt,
            "langType": entity.langType,
            "appKey": evalConfig.appKey,
            "format": format,
            "rate": rate,
            "channel": channel,
            "docType": docType,
            "type": type,
            "salt": salt,
            "curtime": curTime,
            "signType": signType,
            "q": q,
            "phoneSeq": entity.phoneSeq,
            "sign": EvalUtil.getDigest(signStr),
          });

    debugPrint("上传参数：${formData.boundary}");
    _listener?.call(
      EvalResultEntity(
        path: entity.audioFilePath,
        result: "",
        type: EvalEventType.waitResult,
        originText: entity.txt,
        langType: entity.langType,
      ),
    );
    try {
      var response = await AssistHttp().request(EvalType.URL, Method.post, data: formData);
      final data = response.data;

      if (response.statusCode == HttpStatus.ok) {
        if (data is Map<String, dynamic>) {
          debugPrint("当前返回错误码errorCode: ${data["errorCode"]}, data：$data");
          if (data["errorCode"] == 0 || data["errorCode"] == '0') {
            /// 成功,将数据抛出给业务处理
            _listener?.call(EvalResultEntity(
              path: entity.audioFilePath,
              result: data.toString(),
              resultEntity: ApiEvalVoiceResultEntity.fromJson(data),
              type: EvalEventType.evalResult,
              originText: entity.txt,
              langType: entity.langType,
            ));
          } else {
            _listener?.call(EvalResultEntity(
              path: entity.audioFilePath,
              result: data.toString(),
              resultEntity: null,
              errorCode: data["errorCode"].toString(),
              type: EvalEventType.error,
              originText: entity.txt,
              langType: entity.langType,
            ));
          }
        }
      } else {
        _listener?.call(EvalResultEntity(
          path: entity.audioFilePath,
          result: data.toString(),
          resultEntity: null,
          type: EvalEventType.error,
          originText: entity.txt,
          langType: entity.langType,
        ));
      }
    } catch (e) {
      debugPrint("评测结果异常e：${e}");
      _listener?.call(EvalResultEntity(
        path: entity.audioFilePath,
        result: '',
        resultEntity: null,
        type: EvalEventType.error,
        originText: entity.txt,
        langType: entity.langType,
      ));
    }
  }

  void setResultListener(OnResultListener listener) {
    _listener = listener;
  }

  void removeResultListener() {
    _listener = null;
  }
}
