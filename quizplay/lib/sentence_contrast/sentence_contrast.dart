
import 'package:flutter/material.dart';

import '../quiz_play.dart';
import 'sentence_contrast_gradual.dart';
import 'sentence_contrast_oppose.dart';
import 'sentence_contrast_synonym.dart';

class SentenceContrast extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 句子对照
  const SentenceContrast({super.key, this.data, this.listener});

  @override
  State<SentenceContrast> createState() => _SentenceContrastState();
}

class _SentenceContrastState extends State<SentenceContrast> {
  @override
  Widget build(BuildContext context) {
    if(widget.data == null) return Container();

    if(widget.data?.contrastTypeNid == "progression"){
      return SentenceContrastGradual(
        data: widget.data,
        listener: widget.listener,
      );
    }else if(widget.data?.contrastTypeNid == "paraphrase"){
      return SentenceContrastSynonym(
        data: widget.data,
        listener: widget.listener,
      );
    }

    // if(widget.data?.contrastTypeNid == "oppose" || widget.data?.contrastTypeNid == "alternatives" || widget.data?.contrastTypeNid == "nuance"){

    return SentenceContrastOppose(
      data: widget.data,
      listener: widget.listener,
    );

  }
}
