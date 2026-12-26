
import 'dart:math';

import 'package:flutter/material.dart';


class Word {
  late String word;
  late Point<int> point;
  int direction = 0;
  String audio = '';
  String audioFile = '';
  List<Char> chars = [];
  int state = 0; //1:错误，2:正确
  bool init = false;

  Word();

  Map<String, dynamic> toJson() {
    return {
      "word": word,
      "pointX": point.x,
      "pointY": point.y,
      "direction": direction,
      "audio": audio,
      "audioFile": audioFile,
      "chars": List.from(chars).map((e) => (e as Char).toJson()).toList(),
      "state": state,
      "init": init,
    };
  }

  Word.fromJson(Map<String, dynamic> json) {
    word = json['word'];
    point = Point(json['pointX'], json['pointY']);
    direction = json['direction'];
    audio = json['audio'];
    audioFile = json['audioFile'];
    chars = List.from(json['chars']).map((e) => Char.fromJson(e)).toList();
    state = json['state'];
    init = json['init'];
  }
}

class Char {
  late Point<int> point;
  late String char;
  late String inputChar = '';
  bool fix = true;
  int state = 0;
  String key = "";

  GlobalKey? globalKey;

  /// 是否重叠
  bool isOverlap = false;

  /// 重叠的单词列表
  List<String> overlapWords = [];

  Char();

  Map<String, dynamic> toJson() {
    return {
      "pointX": point.x,
      "pointY": point.y,
      "char": char,
      "inputChar": inputChar,
      "fix": fix,
      "state": state,
      "key": key,
      "isOverlap": isOverlap,
      "overlapWords": overlapWords,
    };
  }

  Char.fromJson(Map<String, dynamic> json) {
    point = Point(json['pointX'], json['pointY']);
    char = json['char'];
    inputChar = json['inputChar'];
    fix = json['fix'];
    state = json['state'];
    key = json['key'];
    isOverlap = json['isOverlap'];
    overlapWords =
        List.from(json['overlapWords']).map((e) => e.toString()).toList();
  }
}

class MatchInfo {
  late Word w0;
  late Word w1;
  late int i;
  late int j;
  late List<List<int>> points;
}