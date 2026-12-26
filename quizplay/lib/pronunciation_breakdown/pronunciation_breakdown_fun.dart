import '../models/quiz_model.dart';
import '../models/sheng_tong_response_model.dart';
import '../utils/oral_evaluation_utils.dart';
import 'pronunciation_breakdown.dart';
import 'pronunciation_breakdown_result_widget.dart';

class PronunciationBreakdownFun{

  /// 设置评测结果数据
  static List<PronunciationBreakdownResultTableModel> getTableList(
    ShengTongResponseModel? shengTongResponse,
    String breakdownLevel,
    double passScore,
    List<BreakdownOptionModel> optionList,
    List<BreakdownOptionLetterModel> stemLetterList,
  ){
    List<ShengTongResponseModelResultWords?>? words = shengTongResponse?.result?.words??[];
    if(words.isEmpty) return [];

    List<PronunciationBreakdownResultTableModel> resultTableList = [];

    if(breakdownLevel == QuizModelConfigBreakdownLevelEnum.phoneme){ // 音素

    List<ShengTongResponseModelResultWordsPhonemes?> phonemes = words.first?.phonemes??[];
    List<ShengTongResponseModelResultWordsPhonics?> phonics = words.first?.phonics??[];
    if(phonics.isEmpty) return resultTableList;

    List<BreakdownOptionModel> phonemeOptionList = [];

    for(int i = 0; i < optionList.length; i++){
      if(optionList[i].phonetic == null || optionList[i].phonetic == "") continue;
      phonemeOptionList.add(optionList[i]);
    }

    for(int i = 0; i < phonemeOptionList.length; i++){
      ShengTongResponseModelResultWordsPhonemes? phonemesItem;

      if(i < phonemes.length){
        phonemesItem = phonemes[i];
      }
    

      phonemeOptionList[i].type = OralEvaluationUtils.getWordJudgmentStr(
        phonemesItem?.pronunciation?.toDouble(), 
        passScore,
      );

      for(int j = 0; j < stemLetterList.length; j++){
        if(phonemeOptionList[i].positions.contains(j)){
          stemLetterList[j].type = phonemeOptionList[i].type;
        }
        if(stemLetterList[j].type == ""){
          stemLetterList[j].type = OralEvaluationResultPronunciationEnum.correct;
        }
      }

      resultTableList.add(PronunciationBreakdownResultTableModel(
        phonetic: phonemeOptionList[i].phonetic,
        sysAudioUrl: phonemeOptionList[i].audio,
        sysAudioFilePath: phonemeOptionList[i].audioFile,
        actual: phonemeOptionList[i].phonetic,
        judgment: OralEvaluationUtils.getWordJudgmentStr(
          phonemesItem?.pronunciation?.toDouble(), 
          passScore,
        ),
        score: phonemesItem?.pronunciation,
        start: phonemesItem?.span?.start,
        end: phonemesItem?.span?.end,
      ));


      }
    }else{
      // 音节
      // 根据optionList中的phonetic对齐shengTongResponse中的result.words.phonemes 
      // 按照optionList为准 result.words.phonemes 中的开始和结束时间 要准确
      List<ShengTongResponseModelResultWordsScoresStress?> syllables = words.first?.scores?.stress??[];
      int allOverall = syllables.isEmpty ? 0 : syllables.first?.overall??0;
      for(int i = 0; i < optionList.length; i++){
        ShengTongResponseModelResultWordsScoresStress? syllablesItem;
        if(i < syllables.length){
          syllablesItem = syllables[i];
        }

        allOverall = syllablesItem?.overall??allOverall;

        optionList[i].type = OralEvaluationUtils.getWordJudgmentStr(
          allOverall.toDouble(), 
          passScore,
        );

        for(int j = 0; j < stemLetterList.length; j++){
          if(optionList[i].positions.contains(j)){
            stemLetterList[j].type = optionList[i].type;
          }
        }
      
        int startOffset = 0;
        for(int j = 0; j < i; j++){
          startOffset += optionList[j].text.length;
        }

        Map<String, int>? time = setSyllablesTime(
          optionList[i].phonetic??"",
          startOffset, 
          optionList[i].text.length,
          shengTongResponse,
        );

        resultTableList.add(PronunciationBreakdownResultTableModel(
          phonetic: optionList[i].phonetic,
          sysAudioUrl: optionList[i].audio,
          sysAudioFilePath: optionList[i].audioFile,
          actual: optionList[i].phonetic,
          judgment: OralEvaluationUtils.getWordJudgmentStr(allOverall.toDouble(), passScore),
          score: allOverall,
          start: time?["start"],
          end: time?["end"],
        ));

      }

      if(resultTableList.length != optionList.length) return [];

    }

    

    return resultTableList;
  }


  /// 音节的时候 去查找开始和结束时间拼起来
  static Map<String, int>? setSyllablesTime(String standard, int phonemeOffset, int textLength, ShengTongResponseModel? shengTongResponse){
    List<ShengTongResponseModelResultWords?>? words = shengTongResponse?.result?.words??[];
    if(words.isEmpty) return null;
    ShengTongResponseModelResultWords? wordsItem = words.first;
    if(wordsItem == null) return null;
    List<ShengTongResponseModelResultWordsPhonemes?> phonemes = wordsItem.phonemes??[];
    if(phonemes.isEmpty) return null;
    
    // 确保phonemeOffset不超出phonemes长度
    if(phonemeOffset >= phonemes.length) return null;
    
    // 计算结束索引，确保不超出phonemes长度
    int endIndex = phonemeOffset + textLength;
    if(endIndex > phonemes.length) {
      endIndex = phonemes.length;
    }
    
    // 获取指定范围内的phonemes
    List<ShengTongResponseModelResultWordsPhonemes?> targetPhonemes = phonemes.sublist(phonemeOffset, endIndex);
    if(targetPhonemes.isEmpty) return null;
    
    // 获取开始和结束时间
    int start = targetPhonemes.first?.span?.start ?? 0;
    int end = targetPhonemes.last?.span?.end ?? 0;
    
    // 如果有standard参数，尝试在targetPhonemes中找到更精确的匹配
    // if(standard.isNotEmpty) {
    //   String normalizedStandard = standard.replaceAll('ˈ', '').replaceAll('ˌ', '').trim();
      
    //   // 尝试在targetPhonemes中找到与standard匹配的phonemes
    //   List<int> matchedIndices = [];
    //   for(int i = 0; i < targetPhonemes.length; i++) {
    //     String phonemeText = targetPhonemes[i]?.phoneme ?? "";
    //     if(phonemeText.isNotEmpty && 
    //        (normalizedStandard.contains(phonemeText) || phonemeText.contains(normalizedStandard))) {
    //       matchedIndices.add(i);
    //     }
    //   }
      
    //   // 如果找到匹配的phonemes，使用它们的时间信息
    //   if(matchedIndices.isNotEmpty) {
    //     start = targetPhonemes[matchedIndices.first]?.span?.start ?? start;
    //     end = targetPhonemes[matchedIndices.last]?.span?.end ?? end;
    //   }
    // }
    
    return {
      "start": start,
      "end": end,
    };
  }


}