import 'package:flutter/material.dart';
import 'package:quiz_play/utils/config.dart';

import '../quiz_play.dart';

class LanguageTextUtils{

  static QuizModelOptionsExplanation? getExplanation(BuildContext context, List<QuizModelOptionsExplanation?>? explanation){
    if(explanation == null) return null;
    if(explanation.isEmpty) return null;
    
    String localLanguageCode = QuizPlayConfig.of(context).languageConfig.localLang;

    for(int i = 0; i < explanation.length; i++){
      if(explanation[i] == null) continue;

      if(explanation[i]?.lang == localLanguageCode){
        return explanation[i];
      }
    }

    return null;

  }


  /// 排序- 本地语言在前
  static List<QuizModelOptionsExplanation?> sortLocalLangFirst(BuildContext context, List<QuizModelOptionsExplanation?>? gloss){
    if(gloss == null) return [];
    
    String localLang = QuizPlayConfig.of(context).languageConfig.localLang;
    gloss.sort((a, b){
      if(a?.lang == localLang){
        return -1;
      }
      return 1;
    });

    return gloss;
  }

  /// 获取学习语言的文本 双语两种都返回 本地语言返回本地语言 学习语言返回学习语言
  static List<QuizModelGloss> getLearningLangText(BuildContext context, List<QuizModelGloss?>? gloss){
    
    final QuizPlayConfig config = QuizPlayConfig.of(context);
    String learningLangShowSetting = config.languageConfig.learningLangShowSetting;
    if(gloss == null) return [];
    List<QuizModelGloss> glossText = [];
    for(int i = 0; i < gloss.length; i++){
      if(gloss[i] == null) continue;
      if(learningLangShowSetting.isEmpty || learningLangShowSetting == gloss[i]!.lang){
        glossText.add(gloss[i]!);
      }
    }
    return glossText;
  }

}