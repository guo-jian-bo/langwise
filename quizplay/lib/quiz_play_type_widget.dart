import 'package:flutter/material.dart';

import 'alphabet_words/alphabet_words.dart';
import 'at_group_words_one/at_group_words_one.dart';
import 'cloze_test_a/cloze_test_a.dart';
import 'cloze_test_b/cloze_test_b.dart';
import 'component/component.dart';
import 'context_choice_a/context_choice_a.dart';
import 'context_choice_b/context_choice_b.dart';
import 'handwritten_letters/handwritten_letters.dart';
import 'image_classification/image_classification.dart';
import 'image_text_matching/image_text_matching.dart';
import 'immersive_chain/immersive_chain.dart';
import 'models/models.dart';
import 'particle_drag_spelling_words/particle_drag_spelling_words.dart';
import 'phrase_dock/phrase_dock.dart';
import 'pronunciation_breakdown/pronunciation_breakdown.dart';
import 'sentence_completion/sentence_completion.dart';
import 'sentence_construction/sentence_construction.dart';
import 'sentence_contrast/sentence_contrast.dart';
import 'sentence_evaluation/sentence_evaluation.dart';
import 'sentence_pair/sentence_pair.dart';
import 'sentence_pair_fork/sentence_pair_fork.dart';
import 'sentence_pyramid/sentence_pyramid.dart';
import 'situational_dialogue/situational_dialogue.dart';
import 'sound_blocks/sound_blocks.dart';
import 'spelling_error_word/spelling_error_word.dart';
import 'utils/utils.dart';
import 'v_fill_words_one/v_fill_words.dart';
import 'vt_image_audio_text_match_page/vt_image_audio_text_match_page.dart';
import 'vt_img_drag_one/vt_img_drag_one.dart';
import 'vt_img_selector_one/vt_img_selector_one.dart';
import 'vt_select_core_words/vt_select_core_words.dart';
import 'vt_spell_random_words/vt_spell_random_words.dart';
import 'word_morph_assemble/word_morph_assemble.dart';
import 'word_morph_swap/word_morph_swap.dart';

class QuizPlayTypeWidget extends StatelessWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  const QuizPlayTypeWidget({super.key, this.data, this.listener});

  @override
  Widget build(BuildContext context) {
    if(data?.type == null) return Container();
    switch(data?.type){
      case ExerciseType.PRONUNCIATION_ASSESSMENT:
        return SentenceEvaluation(listener: listener, data: data);

      case ExerciseType.PRONUNCIATION_BREAKDOWN:
        return PronunciationBreakdown(listener: listener, data: data);

      case ExerciseType.IMMERSIVE_CHAIN:
        return ImmersiveChain(listener: listener, data: data);

      case ExerciseType.SINGLE_CHOICE:
        return VTImgSelectorOne(listener: listener, data: data);

      case ExerciseType.GRID_CONNECTION:
        return AlphabetWords(listener: listener, data: data);

      case ExerciseType.CLASSIFY_CHALLENGE:
        return ImageClassification(listener: listener, data: data);

      case ExerciseType.SENTENCE_CLOZE:
        return SentenceCompletion(listener: listener, data: data);

      case ExerciseType.CONTRAST_CLOZE:
        return SituationalDialogue(listener: listener, data: data);

      case ExerciseType.CLOZE_TEST:
        return ClozeTestA(listener: listener, data: data);
      case ExerciseType.CLOZE_TEST_B:
        return ClozeTestB(listener: listener, data: data);

      case ExerciseType.WORD_SEARCH:
        return ATGroupWordsOne(listener: listener, data: data);

      case ExerciseType.CROSS_WORD:
        return VFillWords(listener: listener, data: data);

      case ExerciseType.IMAGE_TEXT_MATCHING:
        return ImageTextMatching(listener: listener, data: data);

      case ExerciseType.WORD_BUILDER:
        return ParticleDragSpellingWords(listener: listener, data: data);

      case ExerciseType.WORD_SPELLING:
        return VtSpellRandomWords(listener: listener, data: data);

      case ExerciseType.WORD_COMPLETION:
        return SpellingErrorWord(listener: listener, data: data);

      case ExerciseType.SOUND_BLOCKS:
        return SoundBlocks(listener: listener, data: data);

      case ExerciseType.LETTER_TRACING:
        return HandwrittenLetters(listener: listener, data: data);
        
      case ExerciseType.LISTEN_FIND_WORD:
        return VtSelectCoreWords(listener: listener, data: data);

      case ExerciseType.LABEL_PICTURE:
        return VTImgDragOne(listener: listener, data: data);

      case ExerciseType.PAIR_MATCHING:
       return VtImageAudioTextMatchPage(listener: listener, data: data);

      case ExerciseType.CONTEXT_CHOICE:
        return ContextChoiceA(listener: listener, data: data);
      case ExerciseType.CONTEXT_CHOICE_B:
        return ContextChoiceB(listener: listener, data: data);

      case ExerciseType.SENTENCE_CONSTRUCTION:
        return SentenceConstruction(listener: listener, data: data);
        
      case ExerciseType.SENTENCE_PYRAMID:
        return SentencePyramid(listener: listener, data: data);
        
      case ExerciseType.SENTENCE_PAIR:
        return SentencePair(listener: listener, data: data);
        
      case ExerciseType.SENTENCE_PAIR_FORK:
        return SentencePairFork(listener: listener, data: data);
        
      case ExerciseType.SENTENCE_CONTRAST:
        return SentenceContrast(listener: listener, data: data);

      case ExerciseType.WORD_MORPH_ASSEMBLE:
        return WordMorphAssemble(listener: listener, data: data);
      
      case ExerciseType.WORD_MORPH_SWAP:
        return WordMorphSwap(listener: listener, data: data);

      case ExerciseType.PHRASE_DOCK:
        return PhraseDock(listener: listener, data: data);

      default:
        return Container();
    }
  }
}
