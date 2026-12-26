import 'package:eval/eval.dart';

class AudioEvalUtil {
  static final AudioEvalUtil _instance = AudioEvalUtil._internal();

  EvalConfig _evalConfig =
      const EvalConfig(appKey: '506841ae29853ad5', appSecret: 'jO5pC6NHNiOOdQkviKdozkofj1Aaq6nr');

  late Eval _eval;

  factory AudioEvalUtil({EvalConfig? evalConfig}) {
    if (evalConfig != null) {
      _instance._evalConfig = evalConfig;
    }
    return _instance;
  }

  AudioEvalUtil._internal() {
    _eval = Eval(evalConfig: _evalConfig);
  }

  // 评测
  void start(EvalEntity entity, {required OnResultListener listener, int sampleRate = 16000}) {
    _eval.setResultListener(listener);
    _eval.start(entity, rate: sampleRate.toString());
  }

  void removeResultListener() {
    _eval.removeResultListener();
  }
}
