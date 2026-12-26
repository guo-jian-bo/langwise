# Audio Player Ex

一个基于 [audioplayers](https://pub.dev/packages/audioplayers) 的Flutter音频播放器扩展插件，提供更简洁易用的API和丰富的功能。

## 特性

- 🎵 **多种音频源支持**: 支持本地文件、网络URL、资源文件和字节数据播放
- 🎛️ **完整的播放控制**: 播放、暂停、停止、跳转、音量控制、播放速度调节
- 🔊 **音频效果**: 支持音频平衡调节、播放速度控制(0.5x-2.0x)
- ⚡ **单次播放**: 提供便捷的单次播放API，无需管理播放器实例
- 🎯 **片段播放**: 支持播放指定时间段的音频内容
- 📱 **跨平台**: 支持Android、iOS、Web、Windows、macOS、Linux
- 🎧 **音频焦点**: 自动处理音频焦点和上下文配置
- 📊 **状态监听**: 提供丰富的播放状态和进度监听

## 快速开始

### 安装

在 `pubspec.yaml` 中添加依赖：

```yaml
dependencies:
  audio_player_ex: ^0.0.1
```

### 基本用法

#### 1. 单次播放（推荐用于音效、提示音等）

```dart
import 'package:audio_player_ex/audio_player_ex.dart';

// 播放资源文件
await SinglePlay.playAsset(
  assetPath: 'sounds/success.wav',
  volume: 0.8,
);

// 播放网络音频
await SinglePlay.playNetwork(
  url: 'https://example.com/audio.mp3',
  volume: 0.5,
);

// 播放本地文件
await SinglePlay.playFile(
  filePath: '/path/to/audio.mp3',
  volume: 1.0,
);
```

#### 2. 完整播放器控制

```dart
// 创建播放器实例
final player = AudioPlayerEx();

// 设置音频上下文（可选）
await player.setAudioContext();

// 播放音频
await player.playFromAsset(
  assetPath: 'music/background.mp3',
  volume: 0.7,
  playbackRate: 1.2, // 1.2倍速播放
);

// 控制播放
await player.pause();     // 暂停
await player.resume();    // 恢复
await player.stop();      // 停止

// 跳转到指定位置
await player.seek(Duration(seconds: 30));

// 调节音量和播放速度
await player.setVolume(0.5);
await player.setPlaybackRate(1.5);

// 设置音频平衡（左右声道）
await player.setBalance(-0.5); // 偏向左声道

// 释放资源
await player.dispose();
```

#### 3. 监听播放状态

```dart
final player = AudioPlayerEx();

// 监听播放状态变化
player.onPlayerStateChanged.listen((PlayerState state) {
  switch (state) {
    case PlayerState.playing:
      print('正在播放');
      break;
    case PlayerState.paused:
      print('已暂停');
      break;
    case PlayerState.stopped:
      print('已停止');
      break;
    case PlayerState.completed:
      print('播放完成');
      break;
  }
});

// 监听播放进度
player.onPositionChanged.listen((Duration position) {
  print('当前位置: ${position.inSeconds}秒');
});

// 监听音频时长
player.onDurationChanged.listen((Duration duration) {
  print('音频总时长: ${duration.inSeconds}秒');
});
```

#### 4. 片段播放

```dart
// 播放音频的指定片段（比如预览效果）
await player.playSegment(
  source: AssetSource('music/song.mp3'),
  startTime: Duration(seconds: 30),
  endTime: Duration(seconds: 60),
  volume: 0.8,
);
```

## API 参考

### AudioPlayerEx 类

#### 播放方法
- `play()` - 通用播放方法
- `playFromFile()` - 播放本地文件
- `playFromUrl()` - 播放网络音频
- `playFromAsset()` - 播放资源文件
- `playFromBytes()` - 播放字节数据
- `playSegment()` - 播放指定片段

#### 控制方法
- `pause()` - 暂停播放
- `resume()` - 恢复播放
- `stop()` - 停止播放
- `seek()` - 跳转到指定位置

#### 设置方法
- `setVolume()` - 设置音量 (0.0-1.0)
- `setPlaybackRate()` - 设置播放速度 (0.5-2.0)
- `setBalance()` - 设置音频平衡 (-1.0到1.0)
- `setAudioContext()` - 设置音频上下文

#### 状态属性
- `state` - 当前播放状态
- `volume` - 当前音量
- `playbackRate` - 当前播放速度
- `isPlaying` - 是否正在播放
- `isPaused` - 是否已暂停
- `isStopped` - 是否已停止
- `isCompleted` - 是否播放完成

### SinglePlay 类

#### 静态方法
- `playAsset()` - 播放资源文件
- `playNetwork()` - 播放网络音频
- `playFile()` - 播放本地文件

## 配置音频资源

在 `pubspec.yaml` 中添加音频资源：

```yaml
flutter:
  assets:
    - assets/sounds/
    - assets/music/
```

## 平台配置

### Android

在 `android/app/src/main/AndroidManifest.xml` 中添加权限：

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
```

### iOS

在 `ios/Runner/Info.plist` 中添加配置：

```xml
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

## 注意事项

1. **资源管理**: 使用完播放器后记得调用 `dispose()` 释放资源
2. **异常处理**: 播放网络音频时建议添加异常处理
3. **音频格式**: 支持常见的音频格式如 MP3、WAV、AAC 等
4. **性能优化**: 对于短音效建议使用 `SinglePlay`，长音频使用 `AudioPlayerEx`

## 示例项目

查看 [example](example/) 目录获取完整的示例代码。

## 依赖

- [audioplayers](https://pub.dev/packages/audioplayers) ^6.5.0
- Flutter SDK >=1.17.0

## 许可证

本项目采用 MIT 许可证。详见 [LICENSE](LICENSE) 文件。

## 贡献

欢迎提交 Issue 和 Pull Request 来改进这个项目！
