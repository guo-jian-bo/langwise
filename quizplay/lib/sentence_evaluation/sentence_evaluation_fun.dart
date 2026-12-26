

import 'package:quiz_play/utils/karaoke_subtitles_utils.dart';

import '../models/eval_words_request_parameter_model.dart';
import '../models/eval_words_result_model.dart';
import '../models/sheng_tong_response_model.dart';
import '../utils/oral_evaluation_utils.dart';
import 'sentence_evaluation.dart';

class SentenceEvaluationFun{

  static String _normalizeEvalContent(String word) {
    String normalized = word.trim();
    while (normalized.isNotEmpty &&
        KaraokeSubtitlesUtils.symbolRegex.hasMatch(normalized[0])) {
      normalized = normalized.substring(1);
    }
    while (normalized.isNotEmpty &&
        KaraokeSubtitlesUtils.symbolRegex.hasMatch(
          normalized[normalized.length - 1],
        )) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized.isEmpty ? word.trim() : normalized;
  }

  /// * 组装数据
  /// * wordList 原始数据
  /// * sentence 句子文本 
  /// * 评测的结果
  static List<SentenceEvaluationWordModel> settingData(
    List<SentenceEvaluationWordModel> wordList,
    ShengTongResponseModel? data,
    double passScore,
    String refText,
    {bool isLast = false}
  ){
    // 复制原始单词列表
    List<SentenceEvaluationWordModel> respList = [];
    for (var word in wordList) {
      respList.add(SentenceEvaluationWordModel(
        word: word.word,
        subtitle: word.subtitle,
      ));
    }
    
    String sentence = refText;
    
    // 获取评测结果中的单词列表
    List<ShengTongResponseModelResultWords?> resultWords = data?.result?.words ?? [];
    
    /// 已经使用的单词
    List<int> usedWords = [];

    // 处理评测结果
    for (int i = 0; i < resultWords.length; i++) {
      if (resultWords[i] == null) continue;
      
      // 获取单词部分信息
      List<ShengTongResponseModelResultWordsWordParts?> wordParts = resultWords[i]?.wordParts ?? [];
      if (wordParts.isEmpty) continue;
      
      // 合并所有word_parts组成完整单词
      String completeWord = "";
      int? beginIndex;
      int? endIndex;
      
      // 从所有word_parts中提取完整单词和索引范围
      for (var part in wordParts) {
        if (part == null || part.thePart == null) continue;
        completeWord += part.thePart!;
        
        // 记录第一个部分的beginIndex
        beginIndex ??= part.beginIndex;
        // 更新最后一个部分的endIndex
        endIndex = part.endIndex;
      }
      
      // 如果无法构建完整单词，尝试使用API返回的word字段
      if (completeWord.isEmpty && resultWords[i]?.word != null) {
        completeWord = resultWords[i]!.word!;
      }
      
      // 如果仍然无法获取单词，则跳过
      if (completeWord.isEmpty) continue;
      
      // 从句子中提取单词（如果beginIndex和endIndex有效）
      String extractedWord = "";
      if (beginIndex != null && endIndex != null && sentence.isNotEmpty) {
        if (beginIndex >= 0 && endIndex < sentence.length && beginIndex <= endIndex) {
          extractedWord = sentence.substring(beginIndex, endIndex + 1);
        }
      }
      
      
      
      // 在原始单词列表中查找匹配的单词
      int wordIndex = -1;
      
      // 尝试多种匹配策略
      for (int j = 0; j < respList.length; j++) {
        String originalWord = respList[j].word.trim().toLowerCase();
        
        // 策略1: 使用从句子中提取的单词进行精确匹配
        if (extractedWord.isNotEmpty) {
          String extracted = extractedWord.trim().toLowerCase();
          if (originalWord == extracted && !usedWords.contains(j)) {
            wordIndex = j;
            usedWords.add(j);
            break;
          }
        }
        
        // 策略2: 使用合并后的单词进行精确匹配
        String evalWord = completeWord.trim().toLowerCase();
        if (originalWord == evalWord && !usedWords.contains(j)) {
          wordIndex = j;
          usedWords.add(j);
          break;
        }
        
      }
      
      // 如果找到对应单词，更新其评测结果
      if (wordIndex >= 0 && wordIndex < respList.length) {
        //如果是字母
        bool containsLetter = RegExp(r'[a-zA-Z]').hasMatch(extractedWord);
        respList[wordIndex].type = OralEvaluationUtils.getJudgmentStr(
          resultWords[i]?.scores?.pronunciation?.toDouble(), 
          passScore, 
          containsLetter ? resultWords[i]?.readType : 0,
        );

        
        respList[wordIndex].score = resultWords[i]?.scores?.overall;
        respList[wordIndex].isScored = true;
        respList[wordIndex].wordData = resultWords[i];
      }
    }
    
    return respList;
  }


  /// 组装请求参数
  static EvalWordsRequestParameterModel buildRequestParam({
    required String? content,
    required int? exerciseId,
    required List<SentenceEvaluationWordModel> wordList,
  }){
    List<EvalWordsRequestParameterModelContents> contents = [];

    for(int i = 0; i < wordList.length; i++){

      List<ShengTongResponseModelResultWordsPhonemes?> phonemes = wordList[i].wordData?.phonemes??[];

      List<EvalWordsRequestParameterModelContentsPhonics?> reqPhonics = [];

      for(int j = 0; j < phonemes.length; j++){
        reqPhonics.add(EvalWordsRequestParameterModelContentsPhonics(
          ipa: phonemes[j]?.phoneme,
        ));
      }

      String word = _normalizeEvalContent(wordList[i].word);

      List<ShengTongResponseModelResultWordsScoresStress?> stress = wordList[i].wordData?.scores?.stress??[];
      String ipaStr = "";
      for(int j = 0; j < stress.length; j++){
        ipaStr += stress[j]?.phonetic??"";
      }

      contents.add(EvalWordsRequestParameterModelContents(
        content: word,
        ipa: ipaStr,
        phonics: reqPhonics,
      ));
    }

    return EvalWordsRequestParameterModel(
      content: content,
      exerciseId: exerciseId,
      contents: contents,
    );
  }


  /// 处理请求结果到单词模型
  static List<SentenceEvaluationWordModel> handleEvalWordsResult(
    EvalWordsResultModel data,
    List<SentenceEvaluationWordModel> wordList,
  ){
    List<EvalWordsResultModelList?> list = data.list ?? [];
    if(list.isEmpty) return wordList;
    for(int i = 0; i < wordList.length; i++){
      if(i > list.length - 1) break;
      if(list[i] == null) continue;
      wordList[i].standardData = list[i];
    }
    return wordList;
  }


}


// {
//   "recordId": "68c676cccb0c6e200001a2ac",
//   "eof": 1,
//   "errId": null,
//   "error": null,
//   "tokenId": "684683b47872855f6c000001",
//   "audioUrl": "records.stkouyu.com/68c676cccb0c6e200001a2ac",
//   "refText": "The boy is walking.",
//   "dtLastResponse": "2025-09-14 16:03:29:536",
//   "result": {
//     "resource_version": "5.4.7",
//     "stress": null,
//     "pause_count": 2,
//     "fluency": 87,
//     "warning": [
//       {
//         "message": "Audio noisy!",
//         "code": 1004
//       }
//     ],
//     "words": [
//       {
//         "charType": 0,
//         "readType": 4, // 代表多读
//         "scores": {
//           "overall": 93,
//           "pronunciation": 93
//         },
//         "word": "boy"
//       },
//       {
//         "charType": 0,
//         "pause": {
//           "type": 1,
//           "duration": 19
//         },
//         "readType": 3, //代表漏读
//         "phonemes": [
//           {
//             "pronunciation": 0,
//             "span": {
//               "end": 223,
//               "start": 220
//             },
//             "phoneme": "ð",
//             "stress_mark": 0
//           },
//           {
//             "pronunciation": 61,
//             "span": {
//               "end": 229,
//               "start": 223
//             },
//             "phoneme": "ə",
//             "stress_mark": 0
//           }
//         ],
//         "span": {
//           "end": 229,
//           "start": 220
//         },
//         "phonics": [
//           {
//             "overall": 0,
//             "spell": "Th",
//             "phoneme": [
//               "ð"
//             ]
//           },
//           {
//             "overall": 61,
//             "spell": "e",
//             "phoneme": [
//               "ə"
//             ]
//           }
//         ],
//         "scores": {
//           "overall": 21,
//           "stress": [
//             {
//               "ref_stress": 1,
//               "stress": 0,
//               "overall": 31,
//               "spell": "The",
//               "phoneme_offset": 0,
//               "phonetic": "ðə"
//             }
//           ],
//           "pronunciation": 21
//         },
//         "word_parts": [
//           {
//             "charType": 0,
//             "part": "The",
//             "beginIndex": 0, // 代表单词字符串的起始位置
//             "endIndex": 2 // 代表单词字符串的结束位置
//           }
//         ],
//         "word": "The"
//       },
//       {
//         "charType": 0, 
//         "pause": {
//           "type": 1,
//           "duration": 44
//         },
//         "readType": 0,//代表正常
//         "phonemes": [
//           {
//             "pronunciation": 80,
//             "span": {
//               "end": 253,
//               "start": 248
//             },
//             "phoneme": "b",
//             "stress_mark": 0
//           },
//           {
//             "pronunciation": 98,
//             "span": {
//               "end": 280,
//               "start": 253
//             },
//             "phoneme": "ɔɪ",
//             "stress_mark": 0
//           }
//         ],
//         "span": {
//           "end": 280,
//           "start": 248
//         },
//         "phonics": [
//           {
//             "overall": 80,
//             "spell": "b",
//             "phoneme": [
//               "b"
//             ]
//           },
//           {
//             "overall": 98,
//             "spell": "oy",
//             "phoneme": [
//               "ɔɪ"
//             ]
//           }
//         ],
//         "scores": {
//           "overall": 93,
//           "stress": [
//             {
//               "ref_stress": 1,
//               "stress": 1,
//               "overall": 89,
//               "spell": "boy",
//               "phoneme_offset": 0,
//               "phonetic": "bɔɪ"
//             }
//           ],
//           "pronunciation": 93
//         },
//         "word_parts": [
//           {
//             "charType": 0,
//             "part": "boy",
//             "beginIndex": 4,
//             "endIndex": 6
//           }
//         ],
//         "word": "boy"
//       },
//       {
//         "charType": 0,
//         "pause": {
//           "type": 0,
//           "duration": 0
//         },
//         "readType": 3,
//         "phonemes": [
//           {
//             "pronunciation": 0,
//             "span": {
//               "end": 327,
//               "start": 324
//             },
//             "phoneme": "ɪ",
//             "stress_mark": 0
//           },
//           {
//             "pronunciation": 0,
//             "span": {
//               "end": 330,
//               "start": 327
//             },
//             "phoneme": "z",
//             "stress_mark": 0
//           }
//         ],
//         "span": {
//           "end": 330,
//           "start": 324
//         },
//         "phonics": [
//           {
//             "overall": 0,
//             "spell": "i",
//             "phoneme": [
//               "ɪ"
//             ]
//           },
//           {
//             "overall": 0,
//             "spell": "s",
//             "phoneme": [
//               "z"
//             ]
//           }
//         ],
//         "scores": {
//           "overall": 0,
//           "stress": [
//             {
//               "ref_stress": 1,
//               "stress": 0,
//               "overall": 0,
//               "spell": "is",
//               "phoneme_offset": 0,
//               "phonetic": "ɪz"
//             }
//           ],
//           "pronunciation": 0
//         },
//         "word_parts": [
//           {
//             "charType": 0,
//             "part": "is",
//             "beginIndex": 8,
//             "endIndex": 9
//           }
//         ],
//         "word": "is"
//       },
//       {
//         "charType": 0,
//         "pause": {
//           "type": 0,
//           "duration": 0
//         },
//         "readType": 0,
//         "phonemes": [
//           {
//             "pronunciation": 63,
//             "span": {
//               "end": 337,
//               "start": 330
//             },
//             "phoneme": "w",
//             "stress_mark": 1
//           },
//           {
//             "pronunciation": 100,
//             "span": {
//               "end": 347,
//               "start": 337
//             },
//             "phoneme": "ɔː",
//             "stress_mark": 0
//           },
//           {
//             "pronunciation": 100,
//             "span": {
//               "end": 361,
//               "start": 347
//             },
//             "phoneme": "k",
//             "stress_mark": 0
//           },
//           {
//             "pronunciation": 72,
//             "span": {
//               "end": 365,
//               "start": 361
//             },
//             "phoneme": "ɪ",
//             "stress_mark": 0
//           },
//           {
//             "pronunciation": 0,
//             "span": {
//               "end": 368,
//               "start": 365
//             },
//             "phoneme": "ŋ",
//             "stress_mark": 0
//           }
//         ],
//         "span": {
//           "end": 368,
//           "start": 330
//         },
//         "phonics": [
//           {
//             "overall": 63,
//             "spell": "w",
//             "phoneme": [
//               "w"
//             ]
//           },
//           {
//             "overall": 100,
//             "spell": "al",
//             "phoneme": [
//               "ɔː"
//             ]
//           },
//           {
//             "overall": 100,
//             "spell": "k",
//             "phoneme": [
//               "k"
//             ]
//           },
//           {
//             "overall": 72,
//             "spell": "i",
//             "phoneme": [
//               "ɪ"
//             ]
//           },
//           {
//             "overall": 0,
//             "spell": "ng",
//             "phoneme": [
//               "ŋ"
//             ]
//           }
//         ],
//         "scores": {
//           "overall": 72,
//           "stress": [
//             {
//               "ref_stress": 1,
//               "stress": 1,
//               "overall": 82,
//               "spell": "wal",
//               "phoneme_offset": 0,
//               "phonetic": "wɔː"
//             },
//             {
//               "ref_stress": 0,
//               "stress": 0,
//               "overall": 57,
//               "spell": "king",
//               "phoneme_offset": 2,
//               "phonetic": "kɪŋ"
//             }
//           ],
//           "pronunciation": 72
//         },
//         "word_parts": [
//           {
//             "charType": 0,
//             "part": "walking",
//             "beginIndex": 11,
//             "endIndex": 17
//           },
//           {
//             "charType": 1,
//             "part": ".",
//             "beginIndex": 18,
//             "endIndex": 18
//           }
//         ],
//         "word": "walking."
//       }
//     ],
//     "duration": "4.800",
//     "numeric_duration": 4.8,
//     "overall": 50,
//     "kernel_version": "7.7.3",
//     "pronunciation": 83,
//     "integrity": 75,
//     "speed": 150
//   },
//   "params": {
//     "audio": {
//       "audioType": "wav",
//       "sampleBytes": 2,
//       "sampleRate": 16000,
//       "channel": 1
//     },
//     "app": {
//       "userId": "TimelyWise",
//       "timestamp": "1757837004635",
//       "applicationId": "1755676414000573",
//       "sig": "38766f19ae2939d5e2c4c17a3370bcde9917194c"
//     },
//     "request": {
//       "attachAudioUrl": 1,
//       "dict_type": "IPA88",
//       "coreType": "sent.eval",
//       "tokenId": "684683b47872855f6c000001",
//       "refText": "The boy is walking."
//     }
//   },
//   "applicationId": "1755676414000573"
// }
