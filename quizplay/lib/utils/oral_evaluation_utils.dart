

class OralEvaluationUtils{
  
  static String getJudgmentStr(double? score, double passScore, int? readType){
    if(readType == 0 || readType == null){
      if(score == 0){
        return OralEvaluationResultPronunciationEnum.miss;
      }else if((score??0) < passScore){
        return OralEvaluationResultPronunciationEnum.confuse;
      }else{
        return OralEvaluationResultPronunciationEnum.correct;
      }
    }else if(readType == 3){
      return OralEvaluationResultPronunciationEnum.miss;
    }else if(readType == 4){
      return OralEvaluationResultPronunciationEnum.extra;
    }
    return OralEvaluationResultPronunciationEnum.confuse;
  }

  static String getWordJudgmentStr(double? score, double passScore){
    if(score == 0 || score == null){
      return OralEvaluationResultPronunciationEnum.miss;
    }else if(score < passScore){
      return OralEvaluationResultPronunciationEnum.confuse;
    }else{
      return OralEvaluationResultPronunciationEnum.correct;
    }
  }

}


class OralEvaluationResultPronunciationEnum{
  /// 混淆
  static const String confuse = '混淆';
  /// 漏读
  static const String miss = '漏读';
  /// 多读
  static const String extra = '多读';
  /// 正确
  static const String correct = '正确';
}
