
import '../quiz_play.dart';
import '../utils/karaoke_subtitles_utils.dart';

class SentencePyramidMatchedGroup{
  final List<AssBlankSubtitle> words;
  final QuizModelStemSlot? slot;

  const SentencePyramidMatchedGroup({
    required this.words,
    this.slot,
  });
}

class SentencePyramidUtils{
  /// 去掉词首词尾的标点，避免 `ticket.` 影响 `the ticket` 这类词组匹配。
  static final RegExp _trimEdgePunctuationRegex =
      RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true);

  /// 用ass的text去slots顺序匹配text 并返回[List<List<AssBlankSubtitle>>]
  static List<SentencePyramidMatchedGroup> matchAssBlankSubtitle(List<AssBlankSubtitle> allBlanks, List<QuizModelStemSlot?> slots){
    if(allBlanks.isEmpty) return [];
    List<QuizModelStemSlot> validSlots = [];
    List<QuizModelStemSlot> controlledSlots = [];
    for(int i = 0; i < slots.length; i++){
      QuizModelStemSlot? slot = slots[i];
      String slotText = slot?.text?.trim()??"";
      if(slot == null || slotText.isEmpty) continue;
      if(slot.controlled == true){
        controlledSlots.add(slot);
        continue;
      }
      validSlots.add(slot);
    }
    if(validSlots.isEmpty){
      return _attachControlledSlots(_buildDefaultGroups(allBlanks), controlledSlots);
    }

    List<SentencePyramidMatchedGroup> result = [];
    int slotIndex = 0;
    int cursor = 0;
    while(cursor < allBlanks.length){
      QuizModelStemSlot? currentSlot = slotIndex < validSlots.length ? validSlots[slotIndex] : null;
      if(currentSlot != null){
        _SentencePyramidMatchResult? matchResult = _matchSlotAtCursor(allBlanks, cursor, currentSlot);
        if(matchResult != null && matchResult.group.isNotEmpty){
          result.add(SentencePyramidMatchedGroup(
            words: matchResult.group,
            slot: currentSlot,
          ));
          cursor = matchResult.nextCursor;
          slotIndex ++;
          continue;
        }
      }

      result.add(SentencePyramidMatchedGroup(
        words: [allBlanks[cursor]],
        slot: null,
      ));
      cursor ++;
    }
    if(result.isEmpty){
      return _attachControlledSlots(_buildDefaultGroups(allBlanks), controlledSlots);
    }
    return _attachControlledSlots(result, controlledSlots);
  }

  static _SentencePyramidMatchResult? _matchSlotAtCursor(List<AssBlankSubtitle> allBlanks, int cursor, QuizModelStemSlot slot){
    String slotNorm = _normalizeForMatch(slot.text??"");
    if(slotNorm.isEmpty) return null;
    if(cursor < 0 || cursor >= allBlanks.length) return null;
    AssBlankSubtitle item = allBlanks[cursor];
    if(item.isCloze){
      return _SentencePyramidMatchResult(group: [item], nextCursor: cursor + 1);
    }
    if(_isPurePunctuation(item)) return null;
    List<String> builtWords = [];
    List<AssBlankSubtitle> group = [];
    for(int i = cursor; i < allBlanks.length; i++){
      AssBlankSubtitle item = allBlanks[i];
      if(_isPurePunctuation(item)){
        if(group.isEmpty) return null;
        group.add(item);
        continue;
      }
      if(item.isCloze) return null;

      String itemNorm = _normalizeForMatch(item.text);
      if(itemNorm.isEmpty) return null;

      builtWords.add(itemNorm);
      String nextNorm = builtWords.join(' ');
      if(!_isPrefixMatch(slotNorm, nextNorm)) return null;

      group.add(item);
      if(nextNorm == slotNorm){
        return _SentencePyramidMatchResult(group: group, nextCursor: i + 1);
      }
    }
    return null;
  }

  static bool _isPurePunctuation(AssBlankSubtitle item){
    String text = item.text.trim();
    if(text.isEmpty) return false;
    if(text.isEmpty) return false;
    return KaraokeSubtitlesUtils.symbolRegex.hasMatch(text);
  }

  static String _normalizeForMatch(String text){
    List<String> parts = text.toLowerCase().trim().split(' ');
    List<String> words = [];
    for(int i = 0; i < parts.length; i++){
      String item = parts[i].trim().replaceAll(_trimEdgePunctuationRegex, "");
      if(item.isEmpty) continue;
      words.add(item);
    }
    return words.join(' ');
  }

  static bool _isPrefixMatch(String source, String target){
    if(target.isEmpty) return false;
    if(source == target) return true;
    return source.startsWith('$target ');
  }

  /// 把受控槽位按顺序挂回未命中的普通分组，避免页面回落显示为“固定”。
  static List<SentencePyramidMatchedGroup> _attachControlledSlots(
      List<SentencePyramidMatchedGroup> groups, List<QuizModelStemSlot> controlledSlots){
    if(groups.isEmpty || controlledSlots.isEmpty) return groups;
    List<SentencePyramidMatchedGroup> result = [];
    int controlledIndex = 0;
    for(int i = 0; i < groups.length; i++){
      SentencePyramidMatchedGroup group = groups[i];
      QuizModelStemSlot? currentSlot =
          controlledIndex < controlledSlots.length ? controlledSlots[controlledIndex] : null;
      if(group.slot != null || currentSlot == null){
        result.add(group);
        continue;
      }
      if(!_isGroupExactMatchSlot(group.words, currentSlot)){
        result.add(group);
        continue;
      }
      result.add(SentencePyramidMatchedGroup(
        words: group.words,
        slot: currentSlot,
      ));
      controlledIndex ++;
    }
    return result;
  }

  /// 受控槽位只接受当前分组的精确文本命中，避免再次干扰正常的语义分组。
  static bool _isGroupExactMatchSlot(List<AssBlankSubtitle> words, QuizModelStemSlot slot){
    if(words.isEmpty) return false;
    String slotNorm = _normalizeForMatch(slot.text??"");
    if(slotNorm.isEmpty) return false;
    List<String> groupWords = [];
    for(int i = 0; i < words.length; i++){
      AssBlankSubtitle item = words[i];
      if(item.isCloze || _isPurePunctuation(item)) continue;
      String itemNorm = _normalizeForMatch(item.text);
      if(itemNorm.isEmpty) continue;
      groupWords.add(itemNorm);
    }
    if(groupWords.isEmpty) return false;
    return groupWords.join(' ') == slotNorm;
  }

  static List<SentencePyramidMatchedGroup> _buildDefaultGroups(List<AssBlankSubtitle> allBlanks){
    return List.generate(allBlanks.length, (index){
      return SentencePyramidMatchedGroup(
        words: [allBlanks[index]],
        slot: null,
      );
    });
  }
}

class _SentencePyramidMatchResult{
  final List<AssBlankSubtitle> group;
  final int nextCursor;

  const _SentencePyramidMatchResult({
    required this.group,
    required this.nextCursor,
  });
}
