




import 'package:audio_player_ex/audio_player_ex.dart';

import 'utils.dart';

class PlayAudioUtils {
  
  /// 获取音频时长
  static Future<Duration?> getAudioDuration({
    required double initSpeed,
    String? audioFileUrl,
    String? audioUrl,
  }) async {
    try {
      AudioPlayerEx audioPlayerEx = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
      Duration? duration;
      if(audioFileUrl != null){
        await audioPlayerEx.setSource(DeviceFileSource(audioFileUrl));
        duration = await audioPlayerEx.getDuration();
      }else if(audioUrl != null){
        await audioPlayerEx.setSource(UrlSource(audioUrl));
        duration = await audioPlayerEx.getDuration();
      }

      if(duration != null){
        // 实际播放时长 = 原始时长 / 播放倍速
        final actualMilliseconds = (duration.inMilliseconds / initSpeed).round();
        duration = Duration(milliseconds: actualMilliseconds);
      }
      audioPlayerEx.dispose();
      return duration;
    } catch (e) {
      return null;
    }
  }

  /// 获取播放器内的音频时长 
  static Future<Duration?> getPlayerAudioDuration({
    required AudioPlayerEx audioPlayerEx,
    required double initSpeed,
  }) async {
    Duration? duration = await audioPlayerEx.getDuration();
    if(duration != null){
      // 实际播放时长 = 原始时长 / 播放倍速
      final actualMilliseconds = (duration.inMilliseconds / initSpeed).round();
      duration = Duration(milliseconds: actualMilliseconds);
    }
    return duration;
  }

}