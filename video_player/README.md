

```yaml
dependencies:
  video_player: 
```

```dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  VideoPlayer.ensureInitialized();
  runApp(
    const MaterialApp(
      home: MyScreen(),
    ),
  );
}
```

## Permissions

根据平台，您可能需要声明并请求互联网访问或文件系统权限。

### Android

编辑 `android/app/src/main/AndroidManifest.xml`，在 `<manifest>` 标签内添加以下权限：

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.example.app">
    <application
      <activity android:name="VideoActivity"
        android:supportsPictureInPicture="true"
        android:configChanges=
            "screenSize|smallestScreenSize|screenLayout|orientation"
      ...
      />
    </application>
    <!-- 互联网访问权限。 -->
    <uses-permission android:name="android.permission.INTERNET" />
    <!--
      媒体访问权限。
      Android 13 或更高版本。
      https://developer.android.com/about/versions/13/behavior-changes-13#granular-media-permissions
      -->
    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO" />
    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
    <!--
      存储访问权限。
      Android 12 或更低版本。
      -->
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
</manifest>
```

使用 [`package:permission_handler`](https://pub.dev/packages/permission_handler) 在运行时请求访问权限：

```dart
if (/* Android 13 或更高版本。 */) {
  // 视频权限。
  if (await Permission.videos.isDenied || await Permission.videos.isPermanentlyDenied) {
    final state = await Permission.videos.request();
    if (!state.isGranted) {
      await SystemNavigator.pop();
    }
  }
  // 音频权限。
  if (await Permission.audio.isDenied || await Permission.audio.isPermanentlyDenied) {
    final state = await Permission.audio.request();
    if (!state.isGranted) {
      await SystemNavigator.pop();
    }
  }
} else {
  if (await Permission.storage.isDenied || await Permission.storage.isPermanentlyDenied) {
    final state = await Permission.storage.request();
    if (!state.isGranted) {
      await SystemNavigator.pop();
    }
  }
}
```

### iOS

编辑 `ios/Runner/Info-Release.plist`, `ios/Runner/Info-Profile.plist`, `ios/Runner/Info-Debug.plist`:

**启用互联网访问**

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

### Windows

N/A

### macOS

编辑 `macos/Runner/Release.entitlements` & `macos/Runner/DebugProfile.entitlements`:

**启用互联网访问**

```xml
<key>com.apple.security.network.client</key>
<true/>
```

**禁用沙盒访问文件**

```xml
<key>com.apple.security.app-sandbox</key>
<false/>
```