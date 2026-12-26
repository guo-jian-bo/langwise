export 'src/audio_play_ex.dart';
export 'src/single_play.dart';

/// 暴露错误监听 & 超时相关的所有类，业务层只需 import 主入口即可使用：
/// - AudioErrorType      : 错误类型枚举
/// - AudioErrorEvent     : 错误事件完整上下文
/// - AudioErrorMonitor   : 单例监听器 (按 businessKey 分发)
export 'src/error_utils/error_utils.dart';

export 'package:audioplayers/audioplayers.dart';