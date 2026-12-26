import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;

import '../models/oral_evaluation_config.dart';
import '../models/sheng_tong_response_model.dart';
import '../quiz_play.dart';
import 'log_data_utils.dart';
import 'toast_utils.dart';

/// 口语评测
class OralEvaluationHttpService {

  String appkey = "";
  String secretkey = "";
  String userid = ""; //自定义，必填
  // --------- 以上参数 必须抽离出去 由服务端下发 ----------------

  String wordCoreType = "";

  String url = "";

  String sentCoreType = "";

  String wsUrl = "";

  factory OralEvaluationHttpService() => _getInstance();

  static OralEvaluationHttpService get instance => _getInstance();

  static OralEvaluationHttpService? _instance;

  static OralEvaluationHttpService _getInstance() {
    _instance ??= OralEvaluationHttpService._internal();
    return _instance!;
  }

  OralEvaluationHttpService._internal(){
    _dio = Dio();
  }

  // 创建dio实例
  Dio? _dio;

  WebSocketChannel? _webSocketChannel;
  StreamSubscription? _webSocketStreamSubscription;
  Timer? _reconnectTimer;
  void Function(dynamic data)? _defaultOnLog;
  bool _manuallyClosed = false;
  bool _isReconnecting = false;
  int _sessionGeneration = 0;
  Object? _activeOwnerToken;

  /// 重连计数器
  static int _reconnectAttempts = 0;
  /// 最大重连次数
  static const int _maxReconnectAttempts = 100;

  StreamController<ShengTongResponseModel>? websocketStreamController;

  /// 初始化评测参数
  void initOralEvaluation(OralEvaluationConfig config){
    appkey = config.appkey;
    secretkey = config.secretkey;
    userid = config.userid;
    wordCoreType = config.wordCoreType;
    url = config.url;
    sentCoreType = config.sentCoreType;
    wsUrl = config.wsUrl;
  }
  
  /// 连接websocket
  /// 返回 true 表示连接成功，false 表示连接失败
  Future<bool> connectWebSocket({
    required Object ownerToken,
    void Function(dynamic data)? onLog,
  }) async{
    _defaultOnLog = onLog;
    await _resetForNewOwnerSession(ownerToken: ownerToken, onLog: onLog);
    _activeOwnerToken = ownerToken;
    _manuallyClosed = false;
    _isReconnecting = false;
    _reconnectAttempts = 0;
    final int sessionGeneration = ++_sessionGeneration;
    onLog?.call("quiz---- connectWebSocket start connect websocket generation=$sessionGeneration");
    return _connectWebSocketForCurrentSession(
      ownerToken: ownerToken,
      sessionGeneration: sessionGeneration,
      onLog: onLog,
    );
  }

  bool _isCurrentSession({
    required Object ownerToken,
    required int sessionGeneration,
  }) {
    return _activeOwnerToken == ownerToken && _sessionGeneration == sessionGeneration;
  }

  Future<void> _resetForNewOwnerSession({
    required Object ownerToken,
    void Function(dynamic data)? onLog,
  }) async {
    _cancelReconnectTimer();
    _manuallyClosed = true;
    _isReconnecting = false;
    _reconnectAttempts = 0;
    _sessionGeneration++;
    _activeOwnerToken = null;
    await _disposeSocket(closeStreamController: true);
    websocketStreamController = StreamController<ShengTongResponseModel>.broadcast();
    onLog?.call("quiz---- reset websocket session owner=${ownerToken.hashCode}");
  }

  Future<bool> _connectWebSocketForCurrentSession({
    required Object ownerToken,
    required int sessionGeneration,
    void Function(dynamic data)? onLog,
  }) async {
    if (!_isCurrentSession(ownerToken: ownerToken, sessionGeneration: sessionGeneration)) {
      onLog?.call("quiz---- connectWebSocket ignored stale session generation=$sessionGeneration");
      return false;
    }
    final Uri uri = Uri.parse(wsUrl + sentCoreType);
    final WebSocketChannel channel = IOWebSocketChannel.connect(
      uri,
      pingInterval: const Duration(seconds: 10),
    );

    try{
      await channel.ready;
      if (!_isCurrentSession(ownerToken: ownerToken, sessionGeneration: sessionGeneration)) {
        await channel.sink.close(status.normalClosure);
        onLog?.call("quiz---- connectWebSocket abort stale ready session generation=$sessionGeneration");
        return false;
      }
      _webSocketChannel = channel;
      onLog?.call("quiz---- connectWebSocket connect websocket success generation=$sessionGeneration");
    } on SocketException catch (e) {
      onLog?.call("quiz---- connectWebSocket connect websocket failed SocketException: $e");
      return false;
    } on WebSocketChannelException catch (e) {
      onLog?.call("quiz---- connectWebSocket connect websocket failed WebSocketChannelException: $e");
      return false;
    } catch (e) {
      onLog?.call("quiz---- connectWebSocket connect websocket failed unknown error: $e");
      return false;
    }

    _reconnectAttempts = 0; // 重置重连计数器
    await _webSocketStreamSubscription?.cancel();
    _webSocketStreamSubscription = _webSocketChannel?.stream.listen(
      (message) {
        if (!_isCurrentSession(ownerToken: ownerToken, sessionGeneration: sessionGeneration)) return;
        final controller = websocketStreamController;
        if (controller == null || controller.isClosed) return;
        controller.add(ShengTongResponseModel.fromJson(jsonDecode(message)));
      },
      onError: (error) {
        if (_manuallyClosed) return;
        _scheduleReconnect(
          ownerToken: ownerToken,
          sessionGeneration: sessionGeneration,
          onLog: _defaultOnLog,
        );
      },
      onDone: () {
        if (_manuallyClosed) return;
        _scheduleReconnect(
          ownerToken: ownerToken,
          sessionGeneration: sessionGeneration,
          onLog: _defaultOnLog,
        );
      },
      cancelOnError: false,
    );

    return true;
  }

  bool _safeSinkAdd(
    dynamic data, {
    void Function(dynamic data)? onLog,
    String? action,
  }) {
    final channel = _webSocketChannel;
    if (channel == null) {
      _scheduleReconnectForActiveSession(onLog: onLog ?? _defaultOnLog);
      return false;
    }
    if (_isReconnecting) return false;
    try {
      channel.sink.add(data);
      return true;
    } on StateError catch (e) {
      onLog?.call(
        "quiz---- websocket sink.add failed${action == null ? "" : " ($action)"}: $e",
      );
      _scheduleReconnectForActiveSession(onLog: onLog ?? _defaultOnLog);
      return false;
    } catch (e) {
      onLog?.call(
        "quiz---- websocket sink.add unknown error${action == null ? "" : " ($action)"}: $e",
      );
      _scheduleReconnectForActiveSession(onLog: onLog ?? _defaultOnLog);
      return false;
    }
  }

  /// 发送数据
  void sendData(dynamic data, {void Function(dynamic data)? onLog}){
    _safeSinkAdd(data, onLog: onLog, action: "sendData");
    // onLog?.call("quiz---- send data length:${data.length}");
  }

  /// 发送初始化数据
  void sendInitData({void Function(dynamic data)? onLog}){
    final timeInt = DateTime.now().millisecondsSinceEpoch;
    final timeStr = timeInt.toString();

    var connectstr = utf8.encode(appkey + timeStr + secretkey);
    final connectsig = sha1.convert(connectstr).toString();

    Map<String, dynamic> reqParams = {
      "cmd": "connect",
      "param": {
        "sdk": {
            "version": 16777472,
            "source": 4,
            "protocol": 1
        },
        "app": {
            "applicationId": appkey,
            "sig": connectsig,                 // 初始化校验码
            "timestamp": timeStr          // 初始化时间戳
        }
      }
    };
    onLog?.call("quiz---- sendInitData data:${LogDataUtils.toSingleLineJsonSafe(reqParams)}");
    _safeSinkAdd(jsonEncode(reqParams), onLog: onLog, action: "sendInitData");
  }

  /// 发送开始评测数据
  void sendStartOralData({
    required String word,
    required int sampleRate,
    required int channel,
    required String dictDialect,
    required int age,
    required List<QuizModelOptions> optionList,
    void Function(dynamic data)? onLog,
  }){
    final reqParams = getWebSocketReqParams(
      word: word,
      sampleRate: sampleRate,
      channel: channel,
      audioType: "wav",
      dictDialect: dictDialect,
      agegroup: getAgegroup(age),
      coreType: sentCoreType,
      optionList: optionList,
    );
    onLog?.call("quiz---- sendStartOralData data:${LogDataUtils.toSingleLineJsonSafe(reqParams)}");
    _safeSinkAdd(jsonEncode(reqParams), onLog: onLog, action: "sendStartOralData");
  }

  /// 重连
  void _scheduleReconnectForActiveSession({void Function(dynamic data)? onLog}) {
    final ownerToken = _activeOwnerToken;
    if (ownerToken == null) return;
    _scheduleReconnect(
      ownerToken: ownerToken,
      sessionGeneration: _sessionGeneration,
      onLog: onLog,
    );
  }

  void _scheduleReconnect({
    required Object ownerToken,
    required int sessionGeneration,
    void Function(dynamic data)? onLog,
  }) {
    if (!_isCurrentSession(ownerToken: ownerToken, sessionGeneration: sessionGeneration)) return;
    if (_manuallyClosed) return;
    if (_isReconnecting) return;
    if (_reconnectAttempts >= _maxReconnectAttempts) return;
    _isReconnecting = true;
    _cancelReconnectTimer();
    unawaited(_disposeSocket(closeStreamController: false));

    _reconnectAttempts++;
    onLog?.call("quiz---- reconnect websocket ($_reconnectAttempts/$_maxReconnectAttempts) generation=$sessionGeneration...");

    _reconnectTimer = Timer(const Duration(seconds: 3), () async{
      bool connected = false;
      try {
        if (!_isCurrentSession(ownerToken: ownerToken, sessionGeneration: sessionGeneration) || _manuallyClosed) {
          return;
        }
        connected = await _connectWebSocketForCurrentSession(
          ownerToken: ownerToken,
          sessionGeneration: sessionGeneration,
          onLog: onLog,
        );
        if (connected && _isCurrentSession(ownerToken: ownerToken, sessionGeneration: sessionGeneration)) {
          sendInitData(onLog: onLog);
        }
      } finally {
        if (_isCurrentSession(ownerToken: ownerToken, sessionGeneration: sessionGeneration)) {
          _isReconnecting = false;
        }
      }
      if (!connected &&
          !_manuallyClosed &&
          _isCurrentSession(ownerToken: ownerToken, sessionGeneration: sessionGeneration)) {
        _scheduleReconnect(
          ownerToken: ownerToken,
          sessionGeneration: sessionGeneration,
          onLog: onLog,
        );
      }
    });
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  /// websocket 结束本次发送
  void stopThisTimeSend({void Function(dynamic data)? onLog}){
    var params = {"cmd": "stop"};
    try {
      _safeSinkAdd(jsonEncode(params), onLog: onLog, action: "stopThisTimeSend");
      onLog?.call("quiz---- send stop data ${LogDataUtils.toSingleLineJsonSafe(params)}");
    } catch (_) {}
  }


  /// * 开始评测
  /// * [word] 评测的单词
  /// * [phonetic] 评测的单词的音标
  /// * [audioFilePath] 评测的音频文件路径
  /// * [sampleRate] 评测的音频文件采样率
  /// * [channel] 评测的音频文件通道数
  /// * [audioType] 评测的音频文件类型
  /// * [dictDialect] 评测的音频文件方言 en_br就是我们的UK en_us就是我们的US
  /// * [age] 评测的音频文件年龄
  Future<ShengTongResponseModel?> evaluate({
    required String word,
    required String phonetic,
    required String audioFilePath,
    required int sampleRate,
    int channel = 1,
    String audioType = "wav",
    String dictDialect = "en_us",
    int age = 3,
    void Function(dynamic data)? onLog,
  }) async {
    final reqParams = getReqParams(
      word: word,
      phonetic: phonetic,
      sampleRate: sampleRate,
      channel: channel,
      audioType: audioType,
      dictDialect: dictDialect,
      agegroup: getAgegroup(age),
      coreType: wordCoreType,
    );

    onLog?.call("quiz---- evaluate data:${LogDataUtils.toSingleLineJsonSafe(reqParams)}");

    File reqFile = File(audioFilePath);
    if (!await reqFile.exists()) {
      return null;
    }
    
    // 创建FormData
    final formData = FormData.fromMap({
      'text': jsonEncode(reqParams),
      'audio': await MultipartFile.fromFile(
        audioFilePath,
        contentType: DioMediaType('audio', 'wav'),
      ),
    });
    
    // 设置请求头
    final options = Options(
      headers: {'Request-Index': '0'},
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    );
    
    try {
      // 发送请求
      final response = await _dio?.post(
        url + wordCoreType,
        data: formData,
        options: options,
      );

      if(response?.statusCode != 200) return null;
      if(response?.data == null) return null;

      ShengTongResponseModel shengTongResponseModel = ShengTongResponseModel.fromJson(response?.data);

      onLog?.call("quiz---- evaluate result:${LogDataUtils.toSingleLineJsonSafe(shengTongResponseModel.toJson())}");

      return shengTongResponseModel;
    } on TimeoutException catch (e) {
      onLog?.call("quiz---- evaluate timeout:$e");
      ToastUtils.showToast("评测提交超时，请重试");
      return null;
    } on DioException catch (e) {
      onLog?.call("quiz---- evaluate dio error:$e");
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        ToastUtils.showToast("评测提交超时，请重试");
      } else {
        ToastUtils.showToast("评测提交失败，请重试");
      }
      return null;
    } catch (e) {
      onLog?.call("quiz---- evaluate error:$e");
      ToastUtils.showToast("评测提交失败，请重试");
      return null;
    }
  }

  /// 根据年龄获取agegroup参数
  /// 年龄段支持可选值：1、2、3
  /// 1：3-6 years old
  /// 2：6-12 years old
  /// 3：>12 years old
  int getAgegroup(int age) {
    if (age < 6) {
      return 1;
    } else if (age < 12) {
      return 2;
    } else {
      return 3;
    }
  }


  /// 获取websocket需要的参数
  Map<String, dynamic> getWebSocketReqParams({
    required String word,
    required int channel,
    required String audioType,
    required int sampleRate,
    required String dictDialect,
    required int agegroup,
    required String coreType,
    required List<QuizModelOptions> optionList,
  }){

    Map<String, List<String>> pron = {};
    for(int i = 0; i < optionList.length; i++){
      if(optionList[i].text == null) continue;
      if(optionList[i].altText == null) continue;
      pron[optionList[i].text!] = [optionList[i].altText!];
    }


    final timeInt = DateTime.now().millisecondsSinceEpoch;
    final timeStr = timeInt.toString();

    final startstr = utf8.encode(appkey + timeStr + userid + secretkey);
    final startsig = sha1.convert(startstr).toString();
    return {
      "cmd": "start",
      "param": {
        "app": {
          "userId": userid,
          "applicationId": appkey,
          "timestamp": timeStr,
          "sig": startsig,
        },
        "audio": {
          "audioType": audioType,
          "channel": channel,
          "sampleBytes": 2, //2表示16bit。
          "sampleRate": sampleRate,
        },
        "request": {
          "coreType": coreType,
          "agegroup": agegroup,
          "phoneme_output": 1,
          "dict_type": "IPA88",
          "realtime_feedback": 1,
          "dict_dialect": dictDialect, // en_br就是我们的UK
          "refText": word,
          "attachAudioUrl": 1,
          "blend_phoneme": 1,
          "blend_phonics": 1,
          "readtype_diagnosis": 1, //显示重复读、漏读
          "sentence_need_word_stress": 1, //显示单词重(zhòng)读音节
          "tokenId": "684683b47872855f6c000001",
          "customized_pron": {
            "type": "IPA88",
            "pron": pron,
          },
        }
      }
    };
  }


  /// 获取评测需要的参数
  Map<String, dynamic> getReqParams({
    required String word,
    required String phonetic,
    required int channel,
    required String audioType,
    required int sampleRate,
    required String dictDialect,
    required int agegroup,
    required String coreType,
  }) {
    final timeInt = DateTime.now().millisecondsSinceEpoch;
    final timeStr = timeInt.toString();

    var connectstr = utf8.encode(appkey + timeStr + secretkey);
    final connectsig = sha1.convert(connectstr).toString();

    final startstr = utf8.encode(appkey + timeStr + userid + secretkey);
    final startsig = sha1.convert(startstr).toString();
    return {
      "connect": {
        "cmd": "connect",
        "param": {
          "sdk": {"version": 16777472, "source": 9, "protocol": 2},
          "app": {
            "applicationId": appkey,
            "sig": connectsig,
            "timestamp": timeStr
          }
        }
      },
      "start": {
        "cmd": "start",
        "param": {
          "app": {
            "userId": userid,
            "applicationId": appkey,
            "timestamp": timeStr,
            "sig": startsig,
          },
          "audio": {
            "audioType": audioType,
            "channel": channel,
            "sampleBytes": 2, //2表示16bit。
            "sampleRate": sampleRate,
          },
          "request": {
            "coreType": coreType,
            "agegroup": agegroup,
            "phoneme_output": 1,
            "dict_type": "IPA88",
            "dict_dialect": dictDialect, // en_br就是我们的UK
            "refText": word,
            "attachAudioUrl": 1,
            "blend_phoneme": 1,
            "blend_phonics": 1,
            "customized_pron": {
              "type": "IPA88",
              "pron": {
                word: [
                  phonetic, //"ˈruːlər"
                ],
              },
            },
            "tokenId": "684683b47872855f6c000001"
          }
        }
      }
    };
  }



  Future<void> _disposeSocket({required bool closeStreamController}) async{
    final streamSubscription = _webSocketStreamSubscription;
    final socketChannel = _webSocketChannel;
    final streamController = websocketStreamController;
    _webSocketStreamSubscription = null;
    _webSocketChannel = null;
    if (closeStreamController) {
      websocketStreamController = null;
    }
    try {
      await streamSubscription?.cancel();
    } catch (_) {}
    try {
      await socketChannel?.sink.close(status.normalClosure);
    } catch (_) {}
    if (closeStreamController) {
      try {
        await streamController?.close();
      } catch (_) {}
    }
  }

  Future<void> disposeWebSocket({Object? ownerToken}) async{
    if (ownerToken != null && _activeOwnerToken != ownerToken) {
      return;
    }
    _manuallyClosed = true;
    _isReconnecting = false;
    _reconnectAttempts = 0;
    _sessionGeneration++;
    _activeOwnerToken = null;
    _cancelReconnectTimer();
    await _disposeSocket(closeStreamController: true);
  }

}
