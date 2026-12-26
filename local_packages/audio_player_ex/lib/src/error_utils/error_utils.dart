// error_utils 库的 barrel export
//
// 集中导出音频错误 / 成功 / 资源类型相关的所有类，外部只需一行：
//   import 'package:audio_player_ex/src/error_utils/error_utils.dart';
//
// 或更常用的，通过插件主入口直接使用：
//   import 'package:audio_player_ex/audio_player_ex.dart';
//   (因为 audio_player_ex.dart 里已 export 此 barrel)

export 'audio_source_type.dart';       // 资源类型枚举 + helper
export 'audio_error_type.dart';
export 'audio_error_event.dart';
export 'audio_error_monitor.dart';

// 成功事件相关类，与错误类对称
export 'audio_play_success_type.dart';
export 'audio_play_success_event.dart';
