import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';

class FullScreenUtils{

 factory FullScreenUtils() => _getInstance();

  static FullScreenUtils get instance => _getInstance();

  static FullScreenUtils? _instance;

  static FullScreenUtils _getInstance() {
    _instance ??= FullScreenUtils._internal();
    return _instance!;
  }

  FullScreenUtils._internal();

  bool _isFullScreen = false;

  bool get isFullScreen => _isFullScreen;

  final StreamController<bool> _fullScreenStream = StreamController<bool>.broadcast();

  Stream<bool> get fullScreenStream => _fullScreenStream.stream;


  Future<void> exit(BuildContext context) async{
    await exitFullscreen(context);
    _isFullScreen = false;
    _fullScreenStream.add(false);

  }

  Future<void> enter(BuildContext context) async{
    await enterFullscreen(context);
    _isFullScreen = true;
    _fullScreenStream.add(true);
  }
  

  Future<void> dispose() async{
    _fullScreenStream.close();
    _instance = null;
  }
}