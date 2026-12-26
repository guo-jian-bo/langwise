
import 'package:eval/eval.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

typedef OnLongOrClickListener = void Function(String word);

class EvalResultUtils {
  static var STAR_ONE = 40.0;
  static var STAR_TWO = 50.0;
  static var STAR_THREE = 60.0;
  static var STAR_FOUR = 75.0;
  static var STAR_FIVE = 85.0;

  //英语评测保留
  static List<String> SYMBOL = [
    'A',
    'a',
    'B',
    'b',
    'C',
    'c',
    'D',
    'd',
    'E',
    'e',
    'F',
    'f',
    'G',
    'g',
    'H',
    'h',
    'I',
    'i',
    'J',
    'j',
    'K',
    'k',
    'L',
    'l',
    'M',
    'm',
    'N',
    'n',
    'O',
    'o',
    'P',
    'p',
    'Q',
    'q',
    'R',
    'r',
    'S',
    's',
    'T',
    't',
    'U',
    'u',
    'V',
    'v',
    'W',
    'w',
    'X',
    'x',
    'Y',
    'y',
    'Z',
    'z',
    '\'',
    ' ',
    'ˈ',
    'ː',
    'ˌ',
    '0',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    'æ',
    'ɪ',
    'ɜ',
    'ɑ',
    'ə',
    'ɔ',
    'ʊ',
    'ʃ',
    'ʒ',
    'ð',
    'ŋ',
    'ʌ',
    'θ',
    'ɒ',
    '/',
    '’',
  ];

  static TextStyle _defaultTextStyle = const TextStyle();

  static OnLongOrClickListener? _onClickListener;
  static OnLongOrClickListener? _onLongListener;

  /// 获取总分
  static double getScore(dynamic entity) {
    if (entity is ApiEvalVoiceResultEntity) {
      return (entity.overall ?? 0).toDouble();
    } else if (entity is ApiEvalStreamResultEntity) {
      return (entity.result?.pronunciation ?? 0).toDouble();
    }
    return 0;
  }

  /// 获取流畅度评分
  static double getFluencyScore(dynamic entity) {
    if (entity is ApiEvalVoiceResultEntity) {
      return (entity.fluency ?? 0).toDouble();
    } else if (entity is ApiEvalStreamResultEntity) {
      return (entity.result?.pronunciation ?? 0).toDouble();
    }
    return 0;
  }

  /// 获取完整度评分
  double getIntegrityScore(dynamic entity) {
    if (entity is ApiEvalVoiceResultEntity) {
      return (entity.integrity ?? 0).toDouble();
    } else if (entity is ApiEvalStreamResultEntity) {
      return (entity.result?.integrity ?? 0).toDouble();
    }
    return 0;
  }

  /// 获取准确度评分
  static double getAccuracyScore(dynamic entity) {
    if (entity is ApiEvalVoiceResultEntity) {
      return (entity.pronunciation ?? 0).toDouble();
    } else if (entity is ApiEvalStreamResultEntity) {
      return (entity.result?.pronunciation ?? 0).toDouble();
    }
    return 0;
  }

  /// 获取评分标准
  static List<double> get getEvalScoreStandard => [STAR_ONE, STAR_TWO, STAR_THREE, STAR_FOUR, STAR_FIVE];

  static String setupIndex(String? text, String? type, Map<int, int> indexMap) {
    indexMap.clear();
    if (text == null) {
      return "";
    }

    // [PS]空格是音标标记，不参与打分
    String textA = text.replaceAll("[PS] ", "");

    StringBuffer textB = StringBuffer();

    if (type == EvalType.TYPE_ZH) {
      // 汉字正则
      RegExp regex = RegExp(r'[\u4e00-\u9fa5]');

      for (int i = 0; i < textA.length; i++) {
        String c = textA[i];
        if (regex.hasMatch(c)) {
          textB.write(c);
        } else {
          textB.write(' ');
        }
      }

      // 多个空格相邻合并成一个空格
      String textC = textB.toString().replaceAll(RegExp(r' +'), '');

      int preI = 0;
      for (int index = 0; index < textC.length; index++) {
        String s = textC[index];
        int i = text.indexOf(s, preI);
        if (i >= 0) {
          indexMap[index] = i;
          preI = i + 1;
        }
      }
      return textC;
    } else {
      // 过滤字符串，属于symbol里面的保留
      for (int i = 0; i < textA.length; i++) {
        String c = textA[i];
        if (SYMBOL.contains(c)) {
          // SYMBOL 应该是一个包含符号的集合
          textB.write(c);
        } else {
          textB.write(' ');
        }
      }
      // 多个空格相邻合并成一个空格
      String textC = textB.toString().replaceAll(RegExp(r' +'), ' ').trim();

      List<String> split = textC.split(' ');

      int preI = 0;
      for (int index = 0; index < split.length; index++) {
        String s = split[index];
        int i = text.indexOf(s, preI);
        if (i >= 0) {
          indexMap[index] = i;
          preI = i + s.length;
        }
      }
      return textC;
    }
  }

  static List<dynamic> parseResult(dynamic entity, String? originText, String type) {
    double overall = 0.0;
    List<InlineSpan> textSpans = [];

    if (entity is ApiEvalStreamResultEntity && entity.result != null && originText != null) {
      try {
        var result = entity.result!;
        overall = (result.overall ?? 0).toDouble();

        String? refText = result.refText;

        if (refText != null) {
          Map<int, int> indexMap = {};
          setupIndex(refText, type, indexMap);

          // textSpans.add(TextSpan(text: refText)); // 添加原始文本

          int prePosition = 0;

          int lastIndex = 0;
          if (result.words != null) {
            for (int i = 0; i < result.words!.length; i++) {
              var wordObj = result.words![i];
              double score = (wordObj.pronunciation ?? 0).toDouble();
              String word = wordObj.word ?? "";
              int position = (wordObj.index ?? 0).toInt();

              if (word.isEmpty) continue;

              int? index = indexMap[position];

              /// 单词在原文中的位置
              int originWordIndex = originText.indexOf(word, lastIndex);

              if (i == 0 && originWordIndex != 0) {
                textSpans.add(setSan(originText, 0, originWordIndex, const Color(0xff40423E)));
              }

              debugPrint("当前单词$word ;在原文中的位置：$originWordIndex, 上次单词结束位置下标：$lastIndex , 得分：$score");
              if (index != null && lastIndex + 1 <= originWordIndex) {
                // 加入符号
                textSpans.add(setSan(originText, lastIndex, originWordIndex, const Color(0xff40423E)));
              }
              lastIndex = originWordIndex + word.length;

              // 如果 indexMap 中有该单词，index 开始查找
              index ??= refText.indexOf(word, position);

              // 如果上面都没找到，那就从 prePosition 位置查找
              if (index < 0) {
                index = refText.indexOf(word, prePosition);
                if (index >= 0) {
                  prePosition = index;
                }
              }

              // 如果最后上面都没找到，那就从 0 位置查找吧
              if (index < 0) {
                index = refText.indexOf(word);
              }

              if (index >= 0) {
                Color color;
                if (score >= STAR_FOUR) {
                  color = const Color(0xFF74D95F); // 示例颜色
                } else if (score >= STAR_ONE) {
                  color = const Color(0xFFFFB604); // 示例颜色
                } else {
                  color = const Color(0xFFFF7040); // 示例颜色
                }

                // 使用 setSan 函数创建带有颜色的 TextSpan
                textSpans.add(setSan(refText, index, index + word.length, color));

                // 判断是否为最后一次循环
                if (i == result.words!.length - 1) {
                  debugPrint("进入最后一次循环了！ $lastIndex , $word "
                      ",总长度 ${originText.length} ，"
                      "长度：${lastIndex + word.length},"
                      "截取后：${originText.substring(lastIndex)}");
                  if (lastIndex < originText.length) {
                    textSpans.add(setSan(originText, lastIndex, null, const Color(0xff40423E)));
                  }
                }
              }
            }
          }
        }
      } catch (_) {}
    } else if (entity is ApiEvalVoiceResultEntity && originText != null) {
      try {
        overall = (entity.overall ?? 0.0).toDouble();

        String? refText = entity.refText;

        if (refText != null) {
          Map<int, int> indexMap = {};
          setupIndex(refText, type, indexMap);

          // textSpans.add(TextSpan(text: refText)); // 添加原始文本

          int prePosition = 0;

          int lastIndex = 0;
          if (entity.words != null) {
            for (int i = 0; i < entity.words!.length; i++) {
              var wordObj = entity.words![i];
              double score = (wordObj.pronunciation ?? 0).toDouble();
              String word = wordObj.word ?? "";
              // int position = wordObj.index ?? 0;

              if (word.isEmpty) continue;

              int? index = indexMap[i];

              /// 单词在原文中的位置
              // int originWordIndex = originText.indexOf(word, lastIndex);

              // if (i == 0 && originWordIndex != 0) {
              //   textSpans.add(setSan(
              //       originText, 0, originWordIndex, const Color(0xff40423E)));
              // } else if (index != null && lastIndex + 1 <= originWordIndex) {
              //   // 加入符号
              //   textSpans.add(setSan(originText, lastIndex, originWordIndex,
              //       const Color(0xff40423E)));
              // }

              // 如果 indexMap 中有该单词，index 开始查找
              index ??= refText.indexOf(word, index ?? 0);

              // 如果上面都没找到，那就从 prePosition 位置查找
              if (index < 0) {
                index = refText.indexOf(word, prePosition);
                if (index >= 0) {
                  prePosition = index;
                }
              }

              // 如果最后上面都没找到，那就从 0 位置查找吧
              if (index < 0) {
                index = refText.indexOf(word);
              }

              debugPrint("当前单词是$word ; 在原文中的位置：$index, 上次单词结束位置下标：$lastIndex , 得分：$score");
              // 加入符号
              textSpans.add(setSan(originText, lastIndex, index, const Color(0xff40423E)));
              lastIndex = index + word.length;

              if (index >= 0) {
                Color color;
                if (score >= STAR_FOUR) {
                  color = const Color(0xFF74D95F); // 示例颜色
                } else if (score >= STAR_ONE) {
                  color = const Color(0xFFFFB604); // 示例颜色
                } else {
                  color = const Color(0xFFFF7040); // 示例颜色
                }

                // 使用 setSan 函数创建带有颜色的 TextSpan
                textSpans.add(setSan(refText, index, index + word.length, color));

                // 判断是否为最后一次循环
                if (i == entity.words!.length - 1) {
                  debugPrint("进入最后一次循环了！ $lastIndex , $word "
                      ",总长度 ${originText.length} ，"
                      "长度：${lastIndex + word.length},"
                      "截取后：${originText.substring(lastIndex)}");
                  if (lastIndex < originText.length) {
                    textSpans.add(setSan(originText, lastIndex, null, const Color(0xff40423E)));
                  }
                }
              }
            }
          }
        }
      } catch (_) {}
    }

    return [overall, textSpans]; // 返回包含所有 TextSpan 的列表
  }

  static TextSpan setSan(String text, int start, int? end, Color? color) {
    debugPrint("截取单词：${text.substring(start, end)},start => $start,end => $end,");

    String word = text.substring(start, end);

    final TapGestureRecognizer tapGestureRecognizer = TapGestureRecognizer()
      ..onTap = () {
        _onClickListener?.call(word);
      };

    final LongPressGestureRecognizer longPressGestureRecognizer = LongPressGestureRecognizer()
      ..onLongPress = () {
        _onLongListener?.call(word);
      };

    // 创建一个 TextSpan，设置指定范围的文本颜色
    return TextSpan(
      text: word,
      style: color != null ? _defaultTextStyle.copyWith(color: color) : _defaultTextStyle,
      recognizer: _onClickListener != null ? tapGestureRecognizer : longPressGestureRecognizer,
    );
  }

  static void setDefaultTextStyle(TextStyle style) {
    _defaultTextStyle = style;
  }

  static void setTextTop(OnLongOrClickListener listener) {
    _onClickListener = listener;
  }

  static void setTextLongTop(OnLongOrClickListener listener) {
    _onLongListener = listener;
  }

  /// 根据分数获取对应的音频文件
  static String getAudioName(double score, {double? passScore}) {
    var s = score;
    if (s >= (passScore??STAR_FIVE)) {
      return "packages/quiz_play/assets/audios/success_audio.wav";
    }
    return "packages/quiz_play/assets/audios/error_audio_0.wav";
  }

  /// 获取评测得分星级
  static int getStarCount(double totalScore) {
    var scoreList = getEvalScoreStandard;
    // var totalScore = getScore();
    var scoreStar = 0;
    if (totalScore >= scoreList[4]) {
      scoreStar = 5;
    } else if (totalScore >= scoreList[3]) {
      scoreStar = 4;
    } else if (totalScore >= scoreList[2]) {
      scoreStar = 3;
    } else if (totalScore >= scoreList[1]) {
      scoreStar = 2;
    } else if (totalScore >= scoreList[0]) {
      scoreStar = 1;
    } else {
      scoreStar = 0;
    }
    return scoreStar;
  }

  static bool needLike(double totalScore, {double? passScore}) {
    if (totalScore >= (passScore??STAR_FOUR)) {
      return true;
    }
    return false;
  }
}
