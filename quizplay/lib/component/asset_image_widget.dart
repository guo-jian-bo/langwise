import 'package:flutter/material.dart';

Widget buildGif(String name,
    {VoidCallback? callback,
    double? width,
    double? height,
    int repeatCount = 0,
    ImageRepeat repeat = ImageRepeat.noRepeat}) {
  return Image.asset(
    "packages/quiz_play/assets/images/gifs/$name.gif",
    width: width,
    repeat: repeat,
    height: height,
  );
}

Widget buildImage(String name,
    {VoidCallback? callback,
    double? width,
    double? height,
    int repeatCount = 0,
    ImageRepeat repeat = ImageRepeat.noRepeat,
    fit = BoxFit.fill}) {
  return Image.asset(
    "packages/quiz_play/assets/images/$name.png",
    width: width,
    repeat: repeat,
    height: height,
    fit: fit,
  );
}

AssetImage buildAssetImage(
  String name, {
  AssetBundle? bundle,
  String? package,
}) {
  return AssetImage("packages/quiz_play/assets/images/$name.png", bundle: bundle, package: package);
}
