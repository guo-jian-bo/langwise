import 'package:flutter/material.dart';
import 'package:quiz_play/utils/config.dart';

import '../quiz_play.dart';

class QuizLettersUtils{

  static QuizLettersModel? getLetter(BuildContext context, String? letter) {
    if(letter == null || letter == "") return null;
    letter = letter.toLowerCase();
    List<QuizLettersModel> letters = QuizPlayConfig.of(context).letters??[];
    if(letters.isEmpty) return null;
    for(int i = 0; i < letters.length; i++){
      if(letters[i].letter == null || letters[i].letter == "") continue;
      if(letters[i].letter?.toLowerCase() == letter.toLowerCase()){
        return letters[i];
      }
    }
    return null;
  }  

}