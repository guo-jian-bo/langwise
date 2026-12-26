import 'dart:convert';

class AssSubtitle {
  int startTime;
  int endTime;
  String text;
  bool isRead = false;

  /// 左边的空格 比如英语 this is 中间有空格 你好 中间没有空格
  final String leftSpace;

  /// 右边的空格
  final String rightSpace;
  String other;

  AssSubtitle({
    required this.startTime,
    required this.endTime,
    required this.text,
    this.leftSpace = "",
    this.rightSpace = "",
    this.other = "",
  });

  @override
  String toString() {
    return 'AssSubtitle(startTime: $startTime, endTime: $endTime, text: $text)';
  }
}

class AssBlankSubtitle {
  final String text;
  final int startTime;
  int endTime;
  bool isRead = false;
  final bool isCloze;

  /// 左边的空格 比如英语 this is 中间有空格 你好 中间没有空格
  final String leftSpace;

  /// 右边的空格
  final String rightSpace;

  /// 是否完成 个别地方用到
  bool isComplete = false;

  AssBlankSubtitle({
    required this.text,
    required this.startTime,
    required this.endTime,
    required this.isCloze,
    this.leftSpace = "",
    this.rightSpace = "",
  });

  @override
  String toString() {
    return 'AssSubtitle(startTime: $startTime, endTime: $endTime, text: $text, isCloze: $isCloze)';
  }
}

/// 卡拉OK字幕
class KaraokeSubtitlesUtils {
  static final symbolRegex =
      RegExp(r'^[\p{P}\p{S}\p{M}\p{C}\p{Z}]+$', unicode: true);
  static final RegExp publicRegexBlank = RegExp(r'{{(\d+)}}');
  static final RegExp _whiteSpaceRegex = RegExp(r'\s+');
  static final RegExp _nonWordRegex = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
  static final RegExp _trimNonWordEdgeRegex =
      RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true);
  static final RegExp _letterOrNumberRegex =
      RegExp(r'[\p{L}\p{N}]', unicode: true);

  static bool _isSplittableSymbol(String text) {
    if (text == '—') return false;
    return symbolRegex.hasMatch(text);
  }

  static bool hasPunctuationAtEnd(String text) {
    return RegExp(r'[^\w\s]$').hasMatch(text);
  }

  /// 获取字符串的前导空格
  static String _getLeadingSpaces(String text) {
    return RegExp(r'^\s+').firstMatch(text)?.group(0) ?? '';
  }

  /// 获取字符串的尾随空格
  static String _getTrailingSpaces(String text) {
    return RegExp(r'\s+$').firstMatch(text)?.group(0) ?? '';
  }

  /// 解析ass文本中的对话字幕 以Dialogu拆分
  static List<SubtitlesSentenceModel> parseKaraokeSubtitlesDialogueToSentence(
      String assText,
      {bool splitSymbol = true,
      String? translateAssText}) {
    if (assText == "") return [];

    List<SubtitlesSentenceModel> dialogues = [];

    var lines = LineSplitter.split(assText).toList();

    for (var line in lines) {
      if (line.startsWith('Dialogue:')) {
        SubtitlesSentenceModel currentDialogue =
            SubtitlesSentenceModel(words: [], blankWords: [], sentenceText: "");
        var parts = line.split(',');

        // 确保有足够的部分来处理
        if (parts.length >= 10) {
          var startTime = parts[1].trim(); // parts[1] 是开始时间
          var endTime = parts[2].trim(); // parts[2] 是开始时间

          var text = parts.sublist(9).join(','); // 字幕文本从第10个部分开始

          // 解析时间为 Duration 类型
          var startDuration = _parseTimeToDuration(startTime);
          var endDuration = _parseTimeToDuration(endTime);

          currentDialogue.sentenceStartTime = startDuration;
          currentDialogue.sentenceEndTime = endDuration;

          // 正则匹配字幕中的单词，提取出带特效的单词
          var regex = RegExp(r'\{\\k(\d+)\}([^{]*)(?=\{\\k|$)');
          var matches = regex.allMatches(text);

          int wordStartTime = startDuration; // 开始时间
          int wordEndTime = startDuration; // 结束时间
          String pendingSpace = "";

          // 提取每个匹配到的单词
          for (int i = 0; i < matches.length; i++) {
            var match = matches.elementAt(i);
            var timeStr = match.group(1) ?? '';
            int timeInt = (int.tryParse(timeStr) ?? 0) * 10;
            var rawWord = match.group(2) ?? '';
            var word = rawWord.trim();

            wordEndTime += timeInt;

            // 如果全是空格，直接累加到 pendingSpace，作为下一个单词的左侧空格
            if (word.isEmpty) {
              pendingSpace += rawWord;
              wordStartTime += timeInt;
              continue;
            }

            // 提取当前片段的前导和尾随空格
            String currentLeading = _getLeadingSpaces(rawWord);
            String currentTrailing = _getTrailingSpaces(rawWord);

            // 当前词的 leftSpace 为之前的空白片段 + 当前前导空格
            String leftSpace = pendingSpace + currentLeading;
            pendingSpace = "";

            if (leftSpace.isEmpty && currentDialogue.words.isNotEmpty) {
              leftSpace = _getFallbackLeftSpace(
                isFirst: false,
                previousText: currentDialogue.words.last.text,
              );
            }

            if (_isSplittableSymbol(word) && word.length == 1) {
              leftSpace = ""; //待定

              wordStartTime += timeInt;
              currentDialogue.words.add(AssSubtitle(
                startTime: wordEndTime,
                endTime: wordEndTime,
                text: word,
                rightSpace: currentTrailing,
              ));
              continue;
            }

            currentDialogue.words.add(AssSubtitle(
              startTime: wordStartTime,
              endTime: wordEndTime,
              text: word,
              leftSpace: leftSpace,
              rightSpace: currentTrailing,
            ));

            wordStartTime += timeInt;
          }
          dialogues.add(currentDialogue);
        }
      }
    }

    // 处理翻译
    if (translateAssText != null && translateAssText.isNotEmpty) {
      var translateLines = LineSplitter.split(translateAssText).toList();
      for (var line in translateLines) {
        if (line.startsWith('Dialogue:')) {
          var parts = line.split(',');
          if (parts.length >= 10) {
            var startTime = parts[1].trim();
            var endTime = parts[2].trim();
            var text = parts.sublist(9).join(',').trim();

            var startDuration = _parseTimeToDuration(startTime);
            var endDuration = _parseTimeToDuration(endTime);

            // 匹配对应的英文字幕
            for (var dialogue in dialogues) {
              // 时间大致匹配即可 (误差在 100ms 以内)
              if ((dialogue.sentenceStartTime! - startDuration).abs() < 100 &&
                  (dialogue.sentenceEndTime! - endDuration).abs() < 100) {
                dialogue.translateText = text;
                break;
              }
            }
          }
        }
      }
    }

    if (splitSymbol) {
      for (int i = 0; i < dialogues.length; i++) {
        for (int j = 0; j < dialogues[i].words.length; j++) {
          String text = dialogues[i].words[j].text;
          if (text.isEmpty) continue;
          String lastText = text.substring(text.length - 1, text.length);

          if (_isSplittableSymbol(lastText)) {
            final AssSubtitle original = dialogues[i].words[j];
            String letter = text.substring(0, text.length - 1);
            final String tailSpace = original.rightSpace;
            final AssSubtitle updated = AssSubtitle(
              startTime: original.startTime,
              endTime: original.endTime,
              text: letter,
              leftSpace: original.leftSpace,
              rightSpace: "",
              other: original.other,
            );
            updated.isRead = original.isRead;
            dialogues[i].words[j] = updated;
            dialogues[i].words.insert(
                j + 1,
                AssSubtitle(
                  startTime: original.startTime,
                  endTime: original.endTime,
                  text: lastText,
                  leftSpace: "",
                  rightSpace: tailSpace,
                ));
            j++;
          }
        }
      }
    }

    return dialogues;
  }

  static List<AssSubtitle> parseKaraokeSubtitles(String assText,
      {bool splitSymbol = true}) {
    if (assText == "") return [];
    List<AssSubtitle> subtitles = [];
    List<SubtitlesSentenceModel> dialogues =
        parseKaraokeSubtitlesDialogueToSentence(assText,
            splitSymbol: splitSymbol);
    for (SubtitlesSentenceModel dialogue in dialogues) {
      subtitles.addAll(dialogue.words);
    }
    return subtitles;
  }

  static List<SubtitlesSentenceModel> parseAssSentenceByDialogue(String assText,
      {bool splitSymbol = true}) {
    return parseKaraokeSubtitlesDialogueToSentence(assText,
        splitSymbol: splitSymbol);
  }

  static List<AssSubtitle> parseAssTranslateDialogue(String assText) {
    if (assText == "") return [];
    List<AssSubtitle> subtitles = [];
    var lines = LineSplitter.split(assText).toList();
    for (var line in lines) {
      if (line.startsWith('Dialogue:')) {
        var parts = line.split(',');
        if (parts.length >= 10) {
          var startTime = parts[1].trim();
          var endTime = parts[2].trim();
          var text = parts.sublist(9).join(',').trim();
          var startDuration = _parseTimeToDuration(startTime);
          var endDuration = _parseTimeToDuration(endTime);
          subtitles.add(AssSubtitle(
            startTime: startDuration,
            endTime: endDuration,
            text: text,
          ));
        }
      }
    }
    return subtitles;
  }

  /// 解析文本中的音频单元
  static List<String> splitTextIntoUnits(String text) {
    List<String> splitText = text.split(getLocalSpace());
    return splitText;
  }

  static String getLocalSpace() {
    // 默认返回空格，或者根据需要返回其他值
    return " ";
  }

  /// 单纯解析text中的填空
  static List<AssBlankSubtitle> splitBlankText(String text, {RegExp? rege}) {
    List<String> textList = splitTextIntoUnits(text);
    String leftSpace = getLocalSpace();
    List<AssBlankSubtitle> assSubtitles = [];
    final RegExp regexBlank = rege ?? publicRegexBlank;
    for (int i = 0; i < textList.length; i++) {
      String itemText = textList[i];

      if (symbolRegex.hasMatch(itemText) && !regexBlank.hasMatch(itemText)) {
        leftSpace = " "; //待定
      } else {
        leftSpace = getLocalSpace();
      }

      if (regexBlank.hasMatch(textList[i])) {
        String suffix = "";
        if (itemText.startsWith("{") && !itemText.endsWith("}")) {
          suffix = itemText.substring(itemText.length - 1);
          itemText = itemText.substring(0, itemText.length - 1);
        }
        assSubtitles.add(AssBlankSubtitle(
          text: itemText,
          startTime: -1,
          endTime: -1,
          isCloze: regexBlank.hasMatch(textList[i]),
          leftSpace: leftSpace,
        ));
        if (suffix.isNotEmpty) {
          assSubtitles.add(AssBlankSubtitle(
            text: suffix,
            startTime: -1,
            endTime: -1,
            isCloze: false,
            leftSpace: "",
          ));
        }
      } else {
        assSubtitles.add(AssBlankSubtitle(
          text: textList[i],
          startTime: -1,
          endTime: -1,
          isCloze: false,
          leftSpace: leftSpace,
        ));
      }
    }

    return assSubtitles;
  }

  // 将字幕时间字符串（如 "0:00:01.00"）转换为 Duration 类型
  static int _parseTimeToDuration(String time) {
    var parts = time.split(':');

    int hours = 0;
    int minutes = 0;
    int seconds = 0;
    int milliseconds = 0;

    // 如果有 3 个部分，说明是 时:分:秒.毫秒 格式
    if (parts.length == 3) {
      hours = int.parse(parts[0]); // 获取小时
      minutes = int.parse(parts[1]); // 获取分钟

      // 处理秒.毫秒 部分
      var secondsAndMillis = parts[2].split('.');
      seconds = int.parse(secondsAndMillis[0]); // 秒
      milliseconds = secondsAndMillis.length > 1
          ? int.parse(secondsAndMillis[1].padRight(3, '0'))
          : 0; // 毫秒
    }
    // 如果有 2 个部分，说明是 分:秒.毫秒 格式
    else if (parts.length == 2) {
      minutes = int.parse(parts[0]); // 获取分钟

      // 处理秒.毫秒 部分
      var secondsAndMillis = parts[1].split('.');
      seconds = int.parse(secondsAndMillis[0]); // 秒
      milliseconds = secondsAndMillis.length > 1
          ? int.parse(secondsAndMillis[1].padRight(3, '0'))
          : 0; // 毫秒
    }

    Duration resp = Duration(
        hours: hours,
        minutes: minutes,
        seconds: seconds,
        milliseconds: milliseconds);
    return resp.inMilliseconds;
  }

  /// flutter: On a sunny day, a group of kids went to the pool.{{1}}
  /// flutter: AssSubtitle(startTime: 440, endTime: 580, text: On)
  /// flutter: AssSubtitle(startTime: 580, endTime: 760, text: a)
  /// flutter: AssSubtitle(startTime: 760, endTime: 1020, text: sunny)
  /// flutter: AssSubtitle(startTime: 1020, endTime: 1670, text: day)
  /// flutter: AssSubtitle(startTime: 1020, endTime: 1670, text: ,)
  /// flutter: AssSubtitle(startTime: 2080, endTime: 2300, text: a group)
  /// flutter: AssSubtitle(startTime: 2300, endTime: 2520, text: of)
  /// flutter: AssSubtitle(startTime: 2520, endTime: 2800, text: kids)
  /// flutter: AssSubtitle(startTime: 2800, endTime: 3040, text: went)
  /// flutter: AssSubtitle(startTime: 3040, endTime: 3200, text: to)
  /// flutter: AssSubtitle(startTime: 3200, endTime: 3360, text: the)
  /// flutter: AssSubtitle(startTime: 3360, endTime: 3760, text: pool)
  /// flutter: AssSubtitle(startTime: 3360, endTime: 3760, text: .)
  /// 根据ass 转换模型
  static List<AssBlankSubtitle> convertAssToModel(
      String text, List<AssSubtitle> assItem,
      {List<TextOptionModel>? options}) {
    if (assItem.isEmpty) {
      return splitBlankText(text);
    }

    final RegExp regexBlank = publicRegexBlank;

    final List<AssSubtitle> assTimelineTokens = assItem
        .where((w) =>
            w.text.trim().isNotEmpty && w.startTime >= 0 && w.endTime >= 0)
        .toList(growable: false);
    final List<AssSubtitle> assWords = assTimelineTokens
        .where((w) => !symbolRegex.hasMatch(w.text))
        .toList(growable: false);

    List<_TextToken> pieces = _tokenizeTextKeepingPunctuation(text);
    if (pieces.isEmpty) {
      return [];
    }

    if (assWords.isNotEmpty) {
      pieces = _expandGluedTokensByAss(tokens: pieces, assWords: assWords);
    }

    final List<_BlankToken> blankTokens = [];
    for (final t in pieces) {
      if (!regexBlank.hasMatch(t.text)) {
        blankTokens.add(
            _BlankToken(leftSpace: t.leftSpace, text: t.text, isCloze: false));
        continue;
      }

      Match? m = regexBlank.firstMatch(t.text);
      if (m == null) {
        blankTokens.add(
            _BlankToken(leftSpace: t.leftSpace, text: t.text, isCloze: false));
        continue;
      }

      final String before = t.text.substring(0, m.start);
      final String blank = m.group(0) ?? '';
      final String after = t.text.substring(m.end);
      final String? blankAlignText = () {
        if (options == null) return null;
        final String? posStr = m.group(1);
        if (posStr == null) return null;
        final int pos = int.tryParse(posStr) ?? -1;
        if (pos < 0) return null;
        for (final opt in options) {
          if (opt.position == pos) return opt.text;
        }
        return null;
      }();

      if (before.isNotEmpty) {
        blankTokens.add(
            _BlankToken(leftSpace: t.leftSpace, text: before, isCloze: false));
      }
      if (blank.isNotEmpty) {
        blankTokens.add(_BlankToken(
          leftSpace: before.isEmpty ? t.leftSpace : "",
          text: blank,
          isCloze: true,
          alignText: blankAlignText,
        ));
      }
      if (after.isNotEmpty) {
        blankTokens
            .add(_BlankToken(leftSpace: "", text: after, isCloze: false));
      }
    }

    final List<String> assNorms = assWords
        .map((w) => _normalizeForMatch(w.text))
        .where((w) => w.isNotEmpty)
        .toList(growable: false);
    final List<int> alignDisplayIndexes = [];
    final List<String> alignNorms = [];
    final List<bool> alignIsWildcard = [];
    for (int i = 0; i < blankTokens.length; i++) {
      final _BlankToken t = blankTokens[i];
      if (symbolRegex.hasMatch(t.text)) continue;
      if (!t.isCloze) {
        final String norm = _normalizeForMatch(t.text);
        if (norm.isEmpty) continue;
        alignDisplayIndexes.add(i);
        alignNorms.add(norm);
        alignIsWildcard.add(false);
        continue;
      }

      final String? alignText = t.alignText;
      if (alignText != null) {
        if (alignText.trim().isEmpty) {
          continue;
        }
        final List<String> alignParts = _tokenizeAlignTextForBlank(alignText);
        if (alignParts.isEmpty) continue;
        for (int j = 0; j < alignParts.length; j++) {
          alignDisplayIndexes.add(i);
          alignNorms.add(alignParts[j]);
          alignIsWildcard.add(false);
        }
      } else {
        bool hasNonClozeAfter = false;
        for (int k = i + 1; k < blankTokens.length; k++) {
          final _BlankToken next = blankTokens[k];
          if (symbolRegex.hasMatch(next.text)) continue;
          if (!next.isCloze) {
            hasNonClozeAfter = true;
            break;
          }
        }
        if (!hasNonClozeAfter) {
          continue;
        }
        alignDisplayIndexes.add(i);
        alignNorms.add('*');
        alignIsWildcard.add(true);
      }
    }

    final _AlignmentResult alignment =
        _alignTokensWithWildcards(assNorms, alignNorms, alignIsWildcard);
    final List<int?> alignToAssIndex = alignment.textToAssIndex;

    final List<AssBlankSubtitle> result = List<AssBlankSubtitle>.generate(
      blankTokens.length,
      (i) => AssBlankSubtitle(
        text: blankTokens[i].text,
        startTime: -1,
        endTime: -1,
        isCloze: blankTokens[i].isCloze,
        leftSpace: blankTokens[i].leftSpace,
        rightSpace: "",
      ),
      growable: false,
    );

    final List<int?> assWordStartIndexByResultIndex =
        List<int?>.filled(result.length, null);
    final List<int?> assWordEndIndexByResultIndex =
        List<int?>.filled(result.length, null);

    for (int wi = 0; wi < alignDisplayIndexes.length; wi++) {
      final int idx = alignDisplayIndexes[wi];
      final int? assIdx =
          wi < alignToAssIndex.length ? alignToAssIndex[wi] : null;
      if (assIdx == null || assIdx < 0 || assIdx >= assWords.length) continue;

      final String tokenNorm = wi < alignNorms.length
          ? alignNorms[wi]
          : _normalizeForMatch(blankTokens[idx].text);
      final String assNorm = assIdx < assNorms.length
          ? assNorms[assIdx]
          : _normalizeForMatch(assWords[assIdx].text);
      if (tokenNorm.isEmpty || assNorm.isEmpty) continue;
      final bool wildcard =
          wi < alignIsWildcard.length ? alignIsWildcard[wi] : false;
      if (!wildcard && tokenNorm != assNorm) continue;

      final int? currentStart = assWordStartIndexByResultIndex[idx];
      final int? currentEnd = assWordEndIndexByResultIndex[idx];
      if (currentStart == null || assIdx < currentStart) {
        assWordStartIndexByResultIndex[idx] = assIdx;
      }
      if (currentEnd == null || assIdx > currentEnd) {
        assWordEndIndexByResultIndex[idx] = assIdx;
      }
    }

    for (int idx = 0; idx < result.length; idx++) {
      final int? startAssIdx = idx < assWordStartIndexByResultIndex.length
          ? assWordStartIndexByResultIndex[idx]
          : null;
      final int? endAssIdx = idx < assWordEndIndexByResultIndex.length
          ? assWordEndIndexByResultIndex[idx]
          : null;
      if (startAssIdx == null || endAssIdx == null) continue;
      if (startAssIdx < 0 ||
          endAssIdx < 0 ||
          startAssIdx >= assWords.length ||
          endAssIdx >= assWords.length) continue;

      final AssSubtitle startAw = assWords[startAssIdx];
      final AssSubtitle endAw = assWords[endAssIdx];
      result[idx] = AssBlankSubtitle(
        text: result[idx].text,
        startTime: startAw.startTime,
        endTime: endAw.endTime,
        isCloze: result[idx].isCloze,
        leftSpace: startAw.leftSpace,
        rightSpace: endAw.rightSpace,
      );
    }

    _applyAssSymbolTimesStrictBlank(
      result: result,
      tokens: blankTokens,
      assSentenceTokens: assTimelineTokens,
      assWordEndIndexByResultIndex: assWordEndIndexByResultIndex,
    );

    return result;
  }

  static List<String> _tokenizeAlignTextForBlank(String text) {
    if (text.trim().isEmpty) return [];
    final List<_TextToken> tokens = _tokenizeTextKeepingPunctuation(text);
    if (tokens.isEmpty) return [];

    final List<String> result = [];
    for (int i = 0; i < tokens.length; i++) {
      if (symbolRegex.hasMatch(tokens[i].text)) continue;
      final String norm = _normalizeForMatch(tokens[i].text);
      if (norm.isEmpty) continue;
      result.add(norm);
    }
    return result;
  }

  /// 获取完整的text
  static String getCompleteText(String text, List<TextOptionModel>? options) {
    if (options == null) return text;
    String completeText = text;

    publicRegexBlank.allMatches(text).forEach((element) {
      String matchText = element.group(0)!;
      String posStr = matchText.replaceAll("{{", "").replaceAll("}}", "");
      int pos = int.parse(posStr);
      for (var option in options) {
        if (option.position == pos) {
          completeText = completeText.replaceFirst(matchText, option.text);
        }
      }
    });

    return completeText;
  }

  /// 根据text对齐ass字幕
  /// * itemText 一段文本
  /// * allAss 所有ass字幕
  /// * 从allAss中选择最可能属于 itemText 的 Dialogue 段（用于时间轴）
  ///
  /// 业务目标（核心）：
  /// - 页面渲染始终以 itemText 为准：返回结果里的 words[i].text 必须来自 itemText
  /// - audioAss 只提供时间轴：尽量用 ASS 做词/句高亮；对不上时允许降级
  /// - 标点处理：单词结尾符号不拆成独立 token（例如 word. 必须作为一个 token）
  /// - 降级策略：
  ///   - allAss 为空：仍返回 itemText 分词结果，时间设为 -1（避免误高亮）
  ///   - text/ass 差异大：不强行严格匹配，改用时间轴比例映射或句级推进，保证高亮稳定
  ///
  /// 注意：
  /// - 返回 List 的长度用于调用方消耗 allAss 的前 N 条 Dialogue，因此必须可安全 sublist 且不越界
  /// - 返回类型/结构保持不变（List<SubtitlesSentenceModel>）
  static List<SubtitlesSentenceModel> parseAssLineBreakByText(
      String itemText, List<SubtitlesSentenceModel> allAss) {
    final List<_TextToken> textTokens =
        _tokenizeTextKeepingPunctuation(itemText);

    if (textTokens.isEmpty) {
      return [
        SubtitlesSentenceModel(
          words: [],
          blankWords: [],
          sentenceText: "",
          sentenceStartTime: -1,
          sentenceEndTime: -1,
        ),
      ];
    }

    if (allAss.isEmpty) {
      return [
        SubtitlesSentenceModel(
          words: textTokens
              .map((t) => AssSubtitle(
                  startTime: -1,
                  endTime: -1,
                  text: t.text,
                  leftSpace: t.leftSpace))
              .toList(),
          blankWords: [],
          sentenceText: itemText,
          sentenceStartTime: -1,
          sentenceEndTime: -1,
        ),
      ];
    }

    final int assSentenceCount =
        _chooseAssSentenceCountForText(itemText, allAss);
    if (assSentenceCount <= 0) {
      return [
        SubtitlesSentenceModel(
          words: textTokens
              .map((t) => AssSubtitle(
                  startTime: -1,
                  endTime: -1,
                  text: t.text,
                  leftSpace: t.leftSpace))
              .toList(),
          blankWords: [],
          sentenceText: itemText,
          sentenceStartTime: -1,
          sentenceEndTime: -1,
        ),
      ];
    }

    final List<SubtitlesSentenceModel> selectedAss =
        allAss.take(assSentenceCount).toList();
    final List<List<_TextToken>> tokenGroups =
        _splitTokensByAssAlignment(textTokens, selectedAss) ??
            _splitTokensByAssWeights(textTokens, selectedAss);

    final List<SubtitlesSentenceModel> result = [];
    for (int i = 0; i < selectedAss.length; i++) {
      final SubtitlesSentenceModel assSentence = selectedAss[i];
      final List<_TextToken> group =
          i < tokenGroups.length ? tokenGroups[i] : const [];

      final List<AssSubtitle> mappedWords =
          _mapTextTokensToAssTimeline(group, assSentence);
      result.add(SubtitlesSentenceModel(
        words: mappedWords,
        blankWords: [],
        sentenceText: mappedWords
            .map((w) => '${w.leftSpace}${w.text}${w.rightSpace}')
            .join(),
        sentenceStartTime: assSentence.sentenceStartTime ?? -1,
        sentenceEndTime: assSentence.sentenceEndTime ?? -1,
      ));
    }

    return result;
  }

  /// 将文本按“空白分隔”为 token，并把词尾标点拆成独立 token（与 ASS 的 splitSymbol 产物一致）。
  /// 例： "word." => "word" + "."
  /// 说明：拆出来的标点 token 的 leftSpace 固定为 ""，避免渲染时出现 "word ."
  static List<_TextToken> _tokenizeTextKeepingPunctuation(String text) {
    final List<_TextToken> tokens = [];
    int i = 0;
    String pendingSpace = "";

    void addTokenWithTrailingSymbolsSplit(String rawToken, String leftSpace) {
      if (rawToken.trim().isEmpty) {
        return;
      }
      if (symbolRegex.hasMatch(rawToken)) {
        tokens.add(_TextToken(leftSpace, rawToken));
        return;
      }

      String head = rawToken;
      final List<String> tailSymbols = [];
      while (head.length > 1) {
        final String last = head.substring(head.length - 1);
        if (!symbolRegex.hasMatch(last) || last == "}") break;
        tailSymbols.insert(0, last);
        head = head.substring(0, head.length - 1);
      }

      if (head.isNotEmpty) {
        tokens.add(_TextToken(leftSpace, head));
      } else {
        tokens.add(_TextToken(leftSpace, rawToken));
        return;
      }

      for (final s in tailSymbols) {
        tokens.add(_TextToken("", s));
      }
    }

    while (i < text.length) {
      final String ch = text[i];
      if (_isWhitespaceChar(ch)) {
        pendingSpace += ch;
        i++;
        continue;
      }

      int j = i;
      while (j < text.length && !_isWhitespaceChar(text[j])) {
        j++;
      }

      final String rawToken = text.substring(i, j);
      final String leftSpace = pendingSpace;
      pendingSpace = "";
      i = j;

      if (rawToken.trim().isEmpty) {
        continue;
      }

      final bool isPureSymbol = symbolRegex.hasMatch(rawToken);
      if (isPureSymbol) {
        tokens.add(_TextToken(leftSpace, rawToken));
        continue;
      }

      if (rawToken.length > 1 &&
          rawToken.startsWith('—') &&
          _letterOrNumberRegex.hasMatch(rawToken[1])) {
        tokens.add(_TextToken(leftSpace, '—'));
        addTokenWithTrailingSymbolsSplit(rawToken.substring(1), "");
        continue;
      }

      final int emDashIndex = rawToken.indexOf('—');
      if (emDashIndex > 0 &&
          emDashIndex < rawToken.length - 1 &&
          _letterOrNumberRegex.hasMatch(rawToken[emDashIndex - 1]) &&
          _letterOrNumberRegex.hasMatch(rawToken[emDashIndex + 1])) {
        addTokenWithTrailingSymbolsSplit(
            rawToken.substring(0, emDashIndex), leftSpace);
        tokens.add(_TextToken("", '—'));
        addTokenWithTrailingSymbolsSplit(
            rawToken.substring(emDashIndex + 1), "");
        continue;
      }

      addTokenWithTrailingSymbolsSplit(rawToken, leftSpace);
    }

    return tokens;
  }

  static bool _isWhitespaceChar(String ch) {
    return ch == ' ' || ch == '\n' || ch == '\t' || ch == '\r' || ch == '\f';
  }

  static String _getFallbackLeftSpace(
      {required bool isFirst, String? previousText}) {
    if (isFirst) return "";
    if (previousText == '—') return "";
    return " ";
  }

  /// 从 allAss 开头挑选“最可能属于 itemText”的 Dialogue 数量（通常为 1 或多句）。
  /// 规则：用“词级编辑距离 + 句子数量提示”做最小代价选择，允许 text/ass 有少量增删词。
  ///
  /// 说明：
  /// - itemText 往往是一个段落，可能包含多个句子；ASS 的 Dialogue 通常按句切分
  /// - 若错误地只消费了 1 条 Dialogue，会导致整段高亮推进过快
  static int _chooseAssSentenceCountForText(
      String itemText, List<SubtitlesSentenceModel> allAss) {
    if (allAss.isEmpty) return 0;

    final String noSpeakerText = _stripPossibleSpeakerPrefix(itemText);
    final String textNorm = _normalizeForMatch(noSpeakerText);
    if (textNorm.isEmpty) return 0;

    final int sentenceHint = _estimateSentenceCountFromText(noSpeakerText);
    int maxCount = sentenceHint + 20;
    if (maxCount < 4) maxCount = 4;
    if (maxCount > allAss.length) maxCount = allAss.length;

    int bestCount = 0;
    double bestScore = double.infinity;

    String assNormAgg = "";

    for (int count = 1; count <= maxCount; count++) {
      assNormAgg +=
          _normalizeForMatch(_joinAssSentenceText([allAss[count - 1]]));
      if (assNormAgg.isEmpty) continue;

      final int dist = _editDistanceString(assNormAgg, textNorm);
      final int maxLen = assNormAgg.length > textNorm.length
          ? assNormAgg.length
          : textNorm.length;
      final double mismatchRatio = maxLen == 0 ? 1.0 : dist / maxLen;
      final double lengthPenalty = (assNormAgg.length - textNorm.length).abs() /
          (textNorm.length == 0 ? 1 : textNorm.length);
      final double countPenalty = (count - sentenceHint).abs() * 0.02;

      final double score =
          mismatchRatio + (lengthPenalty * 0.35) + countPenalty;
      if (score < bestScore) {
        bestScore = score;
        bestCount = count;
      }

      if (count >= sentenceHint &&
          mismatchRatio < 0.18 &&
          lengthPenalty < 0.22) {
        break;
      }
    }

    if (bestScore.isInfinite || bestScore > 0.85) {
      return 0;
    }

    return bestCount;
  }

  static int _editDistanceString(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final String s1 = a.length <= b.length ? a : b;
    final String s2 = a.length <= b.length ? b : a;

    final int n = s1.length;
    final int m = s2.length;

    List<int> prev = List<int>.generate(n + 1, (i) => i, growable: false);
    List<int> cur = List<int>.filled(n + 1, 0, growable: false);

    for (int j = 1; j <= m; j++) {
      cur[0] = j;
      final int code2 = s2.codeUnitAt(j - 1);
      for (int i = 1; i <= n; i++) {
        final int cost = s1.codeUnitAt(i - 1) == code2 ? 0 : 1;
        final int del = prev[i] + 1;
        final int ins = cur[i - 1] + 1;
        final int sub = prev[i - 1] + cost;
        int best = del;
        if (ins < best) best = ins;
        if (sub < best) best = sub;
        cur[i] = best;
      }
      final tmp = prev;
      prev = cur;
      cur = tmp;
    }

    return prev[n];
  }

  static int _estimateSentenceCountFromText(String text) {
    final Iterable<RegExpMatch> matches = RegExp(r'[.!?。！？]+').allMatches(text);
    final int count = matches.length;
    return count <= 0 ? 1 : count;
  }

  static String _stripPossibleSpeakerPrefix(String text) {
    final String trimmed = text.trimLeft();
    if (trimmed.isEmpty) return text;

    int idx = trimmed.indexOf(':');
    int idxFull = trimmed.indexOf('：');
    if (idx < 0 || (idxFull >= 0 && idxFull < idx)) {
      idx = idxFull;
    }
    if (idx <= 0) return text;
    if (idx > 40) return text;

    final String prefix = trimmed.substring(0, idx);
    bool hasLetterOrNumber = false;
    for (int i = 0; i < prefix.length; i++) {
      if (_letterOrNumberRegex.hasMatch(prefix[i])) {
        hasLetterOrNumber = true;
        break;
      }
    }
    if (!hasLetterOrNumber) return text;

    int cut = idx + 1;
    while (cut < trimmed.length && _isWhitespaceChar(trimmed[cut])) {
      cut++;
    }
    return trimmed.substring(cut);
  }

  static String _normalizeForMatch(String text) {
    final String lower = text.toLowerCase().replaceAll(_whiteSpaceRegex, '');
    return lower.replaceAll(_nonWordRegex, '');
  }

  /// 将 itemText 的 tokens 按 ASS 句子的“权重”拆成 N 份（N = selectedAss.length）。
  /// - 优先按句末标点拆分（更贴近 Dialogue 的句级结构）
  /// - 若拆不出来，再退化为“按长度权重”分配
  static List<List<_TextToken>> _splitTokensByAssWeights(
      List<_TextToken> tokens, List<SubtitlesSentenceModel> selectedAss) {
    final int n = selectedAss.length;
    if (n <= 1) return [tokens];

    final List<List<_TextToken>>? sentenceGroups =
        _splitTokensBySentenceTerminators(tokens, n);
    if (sentenceGroups != null) {
      return sentenceGroups;
    }

    final List<int> weights = List<int>.filled(n, 1);
    int weightSum = 0;
    for (int i = 0; i < n; i++) {
      final int len =
          _normalizeForMatch(_joinAssSentenceText([selectedAss[i]])).length;
      weights[i] = len > 0 ? len : 1;
      weightSum += weights[i];
    }

    final int total = tokens.length;
    final List<int> sizes = List<int>.filled(n, 0);
    int allocated = 0;

    for (int i = 0; i < n; i++) {
      int size = (total * weights[i] / weightSum).round();
      if (size < 0) size = 0;
      sizes[i] = size;
      allocated += size;
    }

    while (allocated < total) {
      sizes[n - 1] += 1;
      allocated += 1;
    }
    while (allocated > total) {
      int idx = _findFirstIndexWhere(sizes, (v) => v > 0);
      if (idx == -1) break;
      sizes[idx] -= 1;
      allocated -= 1;
    }

    final List<List<_TextToken>> groups =
        List.generate(n, (_) => <_TextToken>[]);
    int cursor = 0;
    for (int i = 0; i < n; i++) {
      final int end = cursor + sizes[i];
      if (cursor >= total) {
        groups[i] = [];
        continue;
      }
      groups[i] = tokens.sublist(cursor, end > total ? total : end);
      cursor = end;
    }

    if (cursor < total) {
      groups[n - 1] = [...groups[n - 1], ...tokens.sublist(cursor)];
    }

    return groups;
  }

  /// 优先用“词级对齐”把 itemText 的 tokens 分配到每个 ASS Dialogue（避免按权重切分导致句子被拆碎）。
  /// - 只使用非标点 token 做对齐（更稳定）
  /// - 标点 token 跟随最近的非标点 token 分配到同一句
  /// - 分配结果保证单调不回退（避免后面的词跑回前一句）
  static List<List<_TextToken>>? _splitTokensByAssAlignment(
      List<_TextToken> tokens, List<SubtitlesSentenceModel> selectedAss) {
    final int n = selectedAss.length;
    if (n <= 1) return [tokens];
    if (tokens.isEmpty) return List.generate(n, (_) => <_TextToken>[]);

    final List<int> textWordDisplayIndexes = [];
    final List<String> textWordNorms = [];
    for (int i = 0; i < tokens.length; i++) {
      if (symbolRegex.hasMatch(tokens[i].text)) continue;
      final String norm = _normalizeTokenToWord(tokens[i].text);
      if (norm.isEmpty) continue;
      textWordDisplayIndexes.add(i);
      textWordNorms.add(norm);
    }
    if (textWordNorms.isEmpty) return null;

    final List<String> assWordNorms = [];
    final List<int> assWordToSentenceIndex = [];
    for (int si = 0; si < n; si++) {
      for (final w in selectedAss[si].words) {
        if (w.text.trim().isEmpty) continue;
        if (symbolRegex.hasMatch(w.text)) continue;
        final List<String> parts = w.text.split(_whiteSpaceRegex);
        for (final p in parts) {
          if (p.trim().isEmpty) continue;
          final String norm = _normalizeTokenToWord(p);
          if (norm.isEmpty) continue;
          assWordNorms.add(norm);
          assWordToSentenceIndex.add(si);
        }
      }
    }
    if (assWordNorms.isEmpty) return null;

    final _AlignmentResult alignment =
        _alignTokens(assWordNorms, textWordNorms);
    final List<int?> textToAssIndex = alignment.textToAssIndex;
    if (textToAssIndex.isEmpty) return null;

    final List<int> displayToSentence = List<int>.filled(tokens.length, -1);
    for (int wi = 0; wi < textWordDisplayIndexes.length; wi++) {
      final int displayIndex = textWordDisplayIndexes[wi];
      final int? assIndex =
          wi < textToAssIndex.length ? textToAssIndex[wi] : null;
      if (assIndex == null ||
          assIndex < 0 ||
          assIndex >= assWordToSentenceIndex.length) continue;
      displayToSentence[displayIndex] = assWordToSentenceIndex[assIndex];
    }

    int lastSentence = 0;
    for (int i = 0; i < tokens.length; i++) {
      int target = displayToSentence[i];
      if (target < 0) {
        if (symbolRegex.hasMatch(tokens[i].text)) {
          int left = i - 1;
          while (left >= 0 && displayToSentence[left] < 0) {
            left--;
          }
          if (left >= 0) {
            target = displayToSentence[left];
          } else {
            int right = i + 1;
            while (right < tokens.length && displayToSentence[right] < 0) {
              right++;
            }
            if (right < tokens.length) {
              target = displayToSentence[right];
            } else {
              target = lastSentence;
            }
          }
        } else {
          target = lastSentence;
        }
      }

      if (target < lastSentence) target = lastSentence;
      if (target >= n) target = n - 1;

      displayToSentence[i] = target;
      lastSentence = target;
    }

    final List<List<_TextToken>> groups =
        List.generate(n, (_) => <_TextToken>[]);
    for (int i = 0; i < tokens.length; i++) {
      int si = displayToSentence[i];
      if (si < 0) si = 0;
      if (si >= n) si = n - 1;
      groups[si].add(tokens[i]);
    }

    return groups;
  }

  static List<List<_TextToken>>? _splitTokensBySentenceTerminators(
      List<_TextToken> tokens, int targetGroupCount) {
    if (tokens.isEmpty) return null;
    if (targetGroupCount <= 1) return [tokens];

    final List<List<_TextToken>> groups = [];
    List<_TextToken> current = [];

    for (final t in tokens) {
      current.add(t);
      if (_endsWithSentenceTerminator(t.text)) {
        groups.add(current);
        current = [];
      }
    }

    if (current.isNotEmpty) {
      groups.add(current);
    }

    groups.removeWhere((g) => g.isEmpty);
    if (groups.isEmpty) return null;
    if (groups.length < targetGroupCount) return null;

    while (groups.length > targetGroupCount) {
      final List<_TextToken> tail = groups.removeLast();
      groups.last.addAll(tail);
    }

    return groups;
  }

  static bool _endsWithSentenceTerminator(String text) {
    if (text.isEmpty) return false;
    int i = text.length - 1;
    while (i >= 0) {
      final int code = text.codeUnitAt(i);
      final bool isCloser = code == 0x22 || // "
          code == 0x27 || // '
          code == 0x29 || // )
          code == 0x5D || // ]
          code == 0x7D; // }
      if (!isCloser) break;
      i--;
    }
    if (i < 0) return false;

    final String last = text[i];
    if (last == '!') return true;
    if (last == '?') return true;
    if (last == '！') return true;
    if (last == '？') return true;
    if (last == '。') return true;
    if (last == '…') return false;
    if (last == '.') {
      int dotCount = 0;
      int j = i;
      while (j >= 0 && text[j] == '.') {
        dotCount++;
        j--;
      }
      if (dotCount >= 2) {
        return false;
      }
      return true;
    }
    return false;
  }

  static int _findFirstIndexWhere(List<int> list, bool Function(int) test) {
    for (int i = 0; i < list.length; i++) {
      if (test(list[i])) return i;
    }
    return -1;
  }

  static String _joinAssSentenceText(List<SubtitlesSentenceModel> sentences) {
    final StringBuffer sb = StringBuffer();
    for (final s in sentences) {
      for (final w in s.words) {
        sb.write(w.text);
      }
    }
    return sb.toString();
  }

  /// 把 itemText 的 token（显示文本）映射到 ASS 的时间轴（高亮）。
  /// - 尽量做“词级”对齐；差异大时退化为“句级时间比例映射”
  /// - 对齐失败的额外 token 默认不给时间（-1），避免误高亮
  static List<AssSubtitle> _mapTextTokensToAssTimeline(
      List<_TextToken> tokens, SubtitlesSentenceModel assSentence) {
    if (tokens.isEmpty) return [];

    final int start = assSentence.sentenceStartTime ?? -1;
    final int end = assSentence.sentenceEndTime ?? -1;

    final List<AssSubtitle> assSentenceTokens = assSentence.words
        .where((w) => w.text.trim().isNotEmpty)
        .toList(growable: false);
    final List<AssSubtitle> assWords = assSentenceTokens
        .where((w) => !symbolRegex.hasMatch(w.text))
        .toList(growable: false);

    final List<_TextToken> expandedTokens =
        _expandGluedTokensByAss(tokens: tokens, assWords: assWords);

    final List<AssSubtitle> result = List<AssSubtitle>.generate(
      expandedTokens.length,
      (i) => AssSubtitle(
          startTime: -1,
          endTime: -1,
          text: expandedTokens[i].text,
          leftSpace: expandedTokens[i].leftSpace),
      growable: false,
    );

    if (assWords.isEmpty) {
      return result;
    }

    final List<int> textWordDisplayIndexes = [];
    final List<String> textWordNorms = [];
    for (int i = 0; i < expandedTokens.length; i++) {
      if (symbolRegex.hasMatch(expandedTokens[i].text)) continue;
      final String norm = _normalizeForMatch(expandedTokens[i].text);
      if (norm.isEmpty) continue;
      textWordDisplayIndexes.add(i);
      textWordNorms.add(norm);
    }
    if (textWordNorms.isEmpty) {
      return result;
    }

    final List<String> assWordNorms = assWords
        .map((w) => _normalizeForMatch(w.text))
        .where((w) => w.isNotEmpty)
        .toList(growable: false);
    if (assWordNorms.isEmpty) {
      return result;
    }

    final _AlignmentResult alignment =
        _alignTokens(assWordNorms, textWordNorms);
    final List<int?> textToAssIndex = alignment.textToAssIndex;

    final List<int?> assWordIndexByResultIndex =
        List<int?>.filled(result.length, null);

    for (int wi = 0; wi < textWordDisplayIndexes.length; wi++) {
      final int displayIndex = textWordDisplayIndexes[wi];
      final int? assIndex =
          wi < textToAssIndex.length ? textToAssIndex[wi] : null;
      if (assIndex == null || assIndex < 0 || assIndex >= assWords.length)
        continue;

      final String tokenNorm = wi < textWordNorms.length
          ? textWordNorms[wi]
          : _normalizeForMatch(expandedTokens[displayIndex].text);
      final String assNorm = assIndex < assWordNorms.length
          ? assWordNorms[assIndex]
          : _normalizeForMatch(assWords[assIndex].text);
      if (tokenNorm.isEmpty || assNorm.isEmpty) continue;
      if (tokenNorm != assNorm) continue;

      final AssSubtitle aw = assWords[assIndex];

      result[displayIndex] = AssSubtitle(
        startTime: (start < 0 || end <= start) ? -1 : aw.startTime,
        endTime: (start < 0 || end <= start) ? -1 : aw.endTime,
        text: result[displayIndex].text,
        leftSpace: aw.leftSpace,
        rightSpace: aw.rightSpace,
      );
      assWordIndexByResultIndex[displayIndex] = assIndex;
    }

    _applyAssSymbolTimesStrict(
      result: result,
      tokens: expandedTokens,
      assSentenceTokens: assSentenceTokens,
      assWordIndexByResultIndex: assWordIndexByResultIndex,
    );

    return result;
  }

  static void _applyAssSymbolTimesStrict({
    required List<AssSubtitle> result,
    required List<_TextToken> tokens,
    required List<AssSubtitle> assSentenceTokens,
    required List<int?> assWordIndexByResultIndex,
  }) {
    if (result.isEmpty) return;
    if (tokens.isEmpty) return;
    if (assSentenceTokens.isEmpty) return;

    int wordIndex = -1;
    final List<List<AssSubtitle>> symbolsAfterWord = [];
    for (int i = 0; i < assSentenceTokens.length; i++) {
      final AssSubtitle aw = assSentenceTokens[i];
      if (symbolRegex.hasMatch(aw.text)) {
        if (wordIndex >= 0) {
          while (symbolsAfterWord.length <= wordIndex) {
            symbolsAfterWord.add(<AssSubtitle>[]);
          }
          symbolsAfterWord[wordIndex].add(aw);
        }
        continue;
      }
      wordIndex++;
      while (symbolsAfterWord.length <= wordIndex) {
        symbolsAfterWord.add(<AssSubtitle>[]);
      }
    }

    int i = 0;
    while (i < result.length && i < tokens.length) {
      if (symbolRegex.hasMatch(tokens[i].text)) {
        i++;
        continue;
      }
      final int? mappedWord = i < assWordIndexByResultIndex.length
          ? assWordIndexByResultIndex[i]
          : null;
      if (mappedWord == null || mappedWord < 0) {
        i++;
        continue;
      }
      final List<AssSubtitle> allowedSymbols =
          mappedWord < symbolsAfterWord.length
              ? symbolsAfterWord[mappedWord]
              : const <AssSubtitle>[];
      if (allowedSymbols.isEmpty) {
        i++;
        continue;
      }

      final int wordStart = result[i].startTime;
      final int wordEnd = result[i].endTime;
      if (wordStart < 0 || wordEnd < 0) {
        i++;
        continue;
      }

      int used = 0;
      int j = i + 1;
      while (j < result.length &&
          j < tokens.length &&
          symbolRegex.hasMatch(tokens[j].text)) {
        if (used < allowedSymbols.length) {
          final AssSubtitle sym = allowedSymbols[used];
          result[j] = AssSubtitle(
            startTime: wordStart,
            endTime: wordEnd,
            text: result[j].text,
            leftSpace: result[j].leftSpace,
            rightSpace: sym.rightSpace,
          );
        }
        used++;
        j++;
      }
      i = j;
    }
  }

  static List<_TextToken> _expandGluedTokensByAss({
    required List<_TextToken> tokens,
    required List<AssSubtitle> assWords,
  }) {
    if (tokens.isEmpty) return tokens;
    if (assWords.isEmpty) return tokens;

    final List<String> assNorm =
        assWords.map((w) => _normalizeForMatch(w.text)).toList(growable: false);
    final List<_TextToken> out = [];

    int cursor = 0;
    for (final t in tokens) {
      if (cursor < 0) cursor = 0;
      if (cursor > assNorm.length) cursor = assNorm.length;

      final String tMatch = _normalizeForMatch(t.text);
      if (!_looksLikeGluedToken(t.text) || tMatch.isEmpty) {
        out.add(t);
        if (cursor < assNorm.length && tMatch == assNorm[cursor]) {
          cursor += 1;
        }
        continue;
      }

      final _GlueSplitAttempt? best = _findBestGlueSplitAttempt(
        token: t,
        tokenNorm: tMatch,
        assNorm: assNorm,
        assWords: assWords,
        startIndex: cursor,
      );

      if (best == null || best.matchedCount < 2 || best.pieces.isEmpty) {
        out.add(t);
        if (cursor < assNorm.length && tMatch == assNorm[cursor]) {
          cursor += 1;
        }
        continue;
      }

      out.addAll(best.pieces);
      cursor = best.start + best.matchedCount;
    }

    return out;
  }

  static bool _looksLikeGluedToken(String token) {
    if (token.isEmpty) return false;
    if (_whiteSpaceRegex.hasMatch(token)) return false;
    if (symbolRegex.hasMatch(token)) return false;
    final String match = _normalizeForMatch(token);
    if (match.length < 4) return false;
    return true;
  }

  static _GlueSplitAttempt? _findBestGlueSplitAttempt({
    required _TextToken token,
    required String tokenNorm,
    required List<String> assNorm,
    required List<AssSubtitle> assWords,
    required int startIndex,
  }) {
    if (tokenNorm.isEmpty) return null;
    if (assNorm.isEmpty) return null;
    if (assWords.isEmpty) return null;

    const int maxStartLookahead = 30;
    const int maxWordJoin = 12;

    _GlueSplitAttempt? best;
    final int start = startIndex < 0 ? 0 : startIndex;
    for (int s = start;
        s <= start + maxStartLookahead && s < assNorm.length;
        s++) {
      final _GlueSplitAttempt? attempt = _splitTokenByAssStartingAt(
        token: token,
        tokenNorm: tokenNorm,
        assNorm: assNorm,
        assWords: assWords,
        startIndex: s,
        maxWordJoin: maxWordJoin,
      );
      if (attempt == null) continue;
      if (attempt.matchedCount < 2) continue;
      if (best == null) {
        best = attempt;
        continue;
      }
      if (attempt.matchedCount > best.matchedCount) {
        best = attempt;
        continue;
      }
      if (attempt.matchedCount == best.matchedCount &&
          attempt.matchedNormLen > best.matchedNormLen) {
        best = attempt;
      }
    }

    return best;
  }

  static _GlueSplitAttempt? _splitTokenByAssStartingAt({
    required _TextToken token,
    required String tokenNorm,
    required List<String> assNorm,
    required List<AssSubtitle> assWords,
    required int startIndex,
    required int maxWordJoin,
  }) {
    final String original = token.text;
    if (original.isEmpty) return null;
    if (tokenNorm.isEmpty) return null;

    final int coreStart = _firstIndexOfLetterOrNumber(original);
    final int coreEndExclusive = _lastIndexOfLetterOrNumberExclusive(original);
    if (coreStart < 0 || coreEndExclusive <= coreStart) {
      return null;
    }

    final String prefix = original.substring(0, coreStart);
    final String core = original.substring(coreStart, coreEndExclusive);
    final String suffix = original.substring(coreEndExclusive);

    int pos = 0;
    final List<_TextToken> out = [];
    int matchedCount = 0;
    int matchedNormLen = 0;

    final int maxCount = (assNorm.length - startIndex) < maxWordJoin
        ? (assNorm.length - startIndex)
        : maxWordJoin;
    for (int i = 0; i < maxCount; i++) {
      final int assIdx = startIndex + i;
      if (assIdx < 0 || assIdx >= assNorm.length) break;
      final String target = assNorm[assIdx];
      if (target.isEmpty) break;

      int foundStart = -1;
      int foundEnd = -1;
      int searchStart = pos;
      while (searchStart < core.length) {
        int end = searchStart;
        while (end < core.length) {
          end += 1;
          final String candidate = core.substring(searchStart, end);
          final String builtNorm = _normalizeForMatch(candidate);
          if (builtNorm.isEmpty) continue;
          if (!target.startsWith(builtNorm)) break;
          if (builtNorm == target) {
            foundStart = searchStart;
            foundEnd = end;
            break;
          }
        }
        if (foundStart >= 0) break;
        searchStart += 1;
      }

      if (foundStart < 0 || foundEnd <= foundStart) {
        break;
      }

      if (foundStart > pos) {
        final String insertText = core.substring(pos, foundStart);
        if (insertText.isNotEmpty) {
          out.add(_TextToken(out.isEmpty ? token.leftSpace : "", insertText));
        }
      }

      final String matchText = core.substring(foundStart, foundEnd);
      final String leftSpace =
          out.isEmpty ? token.leftSpace : assWords[assIdx].leftSpace;
      out.add(_TextToken(leftSpace, matchText));
      pos = foundEnd;
      matchedCount += 1;
      matchedNormLen += target.length;
      if (pos >= core.length) break;
    }

    if (matchedCount < 2) {
      return null;
    }
    if (matchedNormLen < (tokenNorm.length * 0.4).ceil()) {
      return null;
    }

    if (pos < core.length) {
      final String tail = core.substring(pos);
      if (tail.isNotEmpty) {
        out.add(_TextToken(out.isEmpty ? token.leftSpace : "", tail));
      }
    }

    if (out.isEmpty) return null;
    out[0] = _TextToken(out[0].leftSpace, '$prefix${out[0].text}');
    out[out.length - 1] = _TextToken(
        out[out.length - 1].leftSpace, '${out[out.length - 1].text}$suffix');

    return _GlueSplitAttempt(
      start: startIndex,
      matchedCount: matchedCount,
      matchedNormLen: matchedNormLen,
      pieces: out,
    );
  }

  static int _firstIndexOfLetterOrNumber(String s) {
    for (int i = 0; i < s.length; i++) {
      if (_letterOrNumberRegex.hasMatch(s[i])) return i;
    }
    return -1;
  }

  static int _lastIndexOfLetterOrNumberExclusive(String s) {
    for (int i = s.length - 1; i >= 0; i--) {
      if (_letterOrNumberRegex.hasMatch(s[i])) return i + 1;
    }
    return -1;
  }

  static String _normalizeTokenToWord(String token) {
    final String lower = token.toLowerCase();
    final String trimmed = lower.replaceAll(_trimNonWordEdgeRegex, '');
    return trimmed.isEmpty ? lower : trimmed;
  }

  static bool _tokensSimilar(String a, String b) {
    if (a == b) return true;
    if (a.isEmpty || b.isEmpty) return false;
    if (a.length >= 3 && b.length >= 3) {
      return a.contains(b) || b.contains(a);
    }
    return false;
  }

  static _AlignmentResult _alignTokens(
      List<String> assTokens, List<String> textTokens) {
    final int aLen = assTokens.length;
    final int tLen = textTokens.length;

    final List<List<int>> dp =
        List.generate(aLen + 1, (_) => List<int>.filled(tLen + 1, 0));

    for (int i = 0; i <= aLen; i++) {
      dp[i][0] = i;
    }
    for (int j = 0; j <= tLen; j++) {
      dp[0][j] = j;
    }

    for (int i = 1; i <= aLen; i++) {
      for (int j = 1; j <= tLen; j++) {
        final int matchCost =
            _tokensSimilar(assTokens[i - 1], textTokens[j - 1]) ? 0 : 1;
        final int diag = dp[i - 1][j - 1] + matchCost;
        final int del = dp[i - 1][j] + 1;
        final int ins = dp[i][j - 1] + 1;

        int best = diag;
        if (del < best) best = del;
        if (ins < best) best = ins;
        dp[i][j] = best;
      }
    }

    final List<int?> textToAssIndex = List<int?>.filled(tLen, null);
    int i = aLen;
    int j = tLen;
    while (i > 0 || j > 0) {
      if (i > 0 && j > 0) {
        final int matchCost =
            _tokensSimilar(assTokens[i - 1], textTokens[j - 1]) ? 0 : 1;
        if (dp[i][j] == dp[i - 1][j - 1] + matchCost) {
          if (matchCost == 0) {
            textToAssIndex[j - 1] = i - 1;
          }
          i--;
          j--;
          continue;
        }
      }

      if (i > 0 && dp[i][j] == dp[i - 1][j] + 1) {
        i--;
        continue;
      }
      if (j > 0 && dp[i][j] == dp[i][j - 1] + 1) {
        j--;
        continue;
      }

      if (i > 0) {
        i--;
      } else if (j > 0) {
        j--;
      }
    }

    return _AlignmentResult(
        editDistance: dp[aLen][tLen], textToAssIndex: textToAssIndex);
  }

  static _AlignmentResult _alignTokensWithWildcards(
    List<String> assTokens,
    List<String> textTokens,
    List<bool> textIsWildcard,
  ) {
    final int aLen = assTokens.length;
    final int tLen = textTokens.length;

    final List<List<int>> dp =
        List.generate(aLen + 1, (_) => List<int>.filled(tLen + 1, 0));

    for (int i = 0; i <= aLen; i++) {
      dp[i][0] = i;
    }
    for (int j = 0; j <= tLen; j++) {
      dp[0][j] = j;
    }

    for (int i = 1; i <= aLen; i++) {
      for (int j = 1; j <= tLen; j++) {
        final bool wildcard =
            (j - 1) < textIsWildcard.length ? textIsWildcard[j - 1] : false;
        final int matchCost =
            wildcard || assTokens[i - 1] == textTokens[j - 1] ? 0 : 1;
        final int diag = dp[i - 1][j - 1] + matchCost;
        final int del = dp[i - 1][j] + 1;
        final int ins = dp[i][j - 1] + 1;

        int best = diag;
        if (del < best) best = del;
        if (ins < best) best = ins;
        dp[i][j] = best;
      }
    }

    final List<int?> textToAssIndex = List<int?>.filled(tLen, null);
    int i = aLen;
    int j = tLen;
    while (i > 0 || j > 0) {
      if (i > 0 && j > 0) {
        final bool wildcard =
            (j - 1) < textIsWildcard.length ? textIsWildcard[j - 1] : false;
        final int matchCost =
            wildcard || assTokens[i - 1] == textTokens[j - 1] ? 0 : 1;
        if (dp[i][j] == dp[i - 1][j - 1] + matchCost) {
          if (matchCost == 0) {
            textToAssIndex[j - 1] = i - 1;
          }
          i--;
          j--;
          continue;
        }
      }

      if (i > 0 && dp[i][j] == dp[i - 1][j] + 1) {
        i--;
        continue;
      }
      if (j > 0 && dp[i][j] == dp[i][j - 1] + 1) {
        j--;
        continue;
      }

      if (i > 0) {
        i--;
      } else if (j > 0) {
        j--;
      }
    }

    return _AlignmentResult(
        editDistance: dp[aLen][tLen], textToAssIndex: textToAssIndex);
  }

  static void _applyAssSymbolTimesStrictBlank({
    required List<AssBlankSubtitle> result,
    required List<_BlankToken> tokens,
    required List<AssSubtitle> assSentenceTokens,
    required List<int?> assWordEndIndexByResultIndex,
  }) {
    if (result.isEmpty) return;
    if (tokens.isEmpty) return;
    if (assSentenceTokens.isEmpty) return;

    int wordIndex = -1;
    final List<List<AssSubtitle>> symbolsAfterWord = [];
    for (int i = 0; i < assSentenceTokens.length; i++) {
      final AssSubtitle aw = assSentenceTokens[i];
      if (symbolRegex.hasMatch(aw.text)) {
        if (wordIndex >= 0) {
          while (symbolsAfterWord.length <= wordIndex) {
            symbolsAfterWord.add(<AssSubtitle>[]);
          }
          symbolsAfterWord[wordIndex].add(aw);
        }
        continue;
      }
      wordIndex++;
      while (symbolsAfterWord.length <= wordIndex) {
        symbolsAfterWord.add(<AssSubtitle>[]);
      }
    }

    int i = 0;
    while (i < result.length && i < tokens.length) {
      if (symbolRegex.hasMatch(tokens[i].text)) {
        i++;
        continue;
      }
      final int? mappedWord = i < assWordEndIndexByResultIndex.length
          ? assWordEndIndexByResultIndex[i]
          : null;
      if (mappedWord == null || mappedWord < 0) {
        i++;
        continue;
      }
      final List<AssSubtitle> allowedSymbols =
          mappedWord < symbolsAfterWord.length
              ? symbolsAfterWord[mappedWord]
              : const <AssSubtitle>[];
      if (allowedSymbols.isEmpty) {
        i++;
        continue;
      }

      final int wordStart = result[i].startTime;
      final int wordEnd = result[i].endTime;
      if (wordStart < 0 || wordEnd < 0) {
        i++;
        continue;
      }

      int used = 0;
      int j = i + 1;
      while (j < result.length &&
          j < tokens.length &&
          !tokens[j].isCloze &&
          symbolRegex.hasMatch(tokens[j].text)) {
        if (used < allowedSymbols.length) {
          final AssSubtitle sym = allowedSymbols[used];
          result[j] = AssBlankSubtitle(
            text: result[j].text,
            startTime: sym.startTime,
            endTime: sym.endTime,
            isCloze: result[j].isCloze,
            leftSpace: result[j].leftSpace,
            rightSpace: sym.rightSpace,
          );
        }
        used++;
        j++;
      }
      i = j;
    }
  }

  /// 根据text换行符拆分text 每条就是一个段落
  /// * endBlank 是否拆解结尾的{{n}}
  /// * options 填空选项
  static List<SubtitlesParagraphModel> parseAssParagraph(
    String? text,
    String? assText, {
    List<TextOptionModel>? options,
    bool splitSymbol = true,
    bool endBlank = false,
  }) {
    if (text == null) return [];

    if (assText == null) {
      /// 如果没有ass字幕 就直接根据换行符拆分
      List<String> completeTextList = text.split('\n'); // 一个\n就是一个段落
      List<SubtitlesParagraphModel> resultParagraphs = [];
      for (var item in completeTextList) {
        List<AssBlankSubtitle> textList = splitBlankText(item);
        resultParagraphs.add(SubtitlesParagraphModel(
          sentences: [
            SubtitlesSentenceModel(
              words: textList
                  .map((e) => AssSubtitle(
                        text: e.text,
                        startTime: 0,
                        endTime: 0,
                        leftSpace: e.leftSpace,
                      ))
                  .toList(),
              blankWords: textList,
              sentenceText: item,
            ),
          ],
          paragraphText: item,
        ));
      }
      return resultParagraphs;
    }

    /// 如果是有填空 去完整text
    String completeText = getCompleteText(text, options);
    if (completeText.isEmpty) return [];

    List<String> completeTextList = completeText.split('\n'); // 一个\n就是一个段落
    completeTextList.removeWhere((e) => e.isEmpty);
    if (completeTextList.isEmpty) return [];

    /// 所有的ass字母数据 以Dialogue划分 一个Dialogue就是一个List<SubtitlesSentenceModel>
    List<SubtitlesSentenceModel> paragraphs =
        parseKaraokeSubtitlesDialogueToSentence(assText,
            splitSymbol: splitSymbol);

    List<SubtitlesParagraphModel> resultParagraphs = [];

    for (int i = 0; i < completeTextList.length; i++) {
      // 循环段落
      String itemText = completeTextList[i];

      /// 取到本段落的ass
      List<SubtitlesSentenceModel> sentencesAss =
          parseAssLineBreakByText(itemText, paragraphs);

      /// 从所有ass数据中删除掉已经取到的
      int consumeCount = sentencesAss.length;
      if (sentencesAss.isNotEmpty) {
        final int start = sentencesAss.first.sentenceStartTime ?? -1;
        final int end = sentencesAss.first.sentenceEndTime ?? -1;
        if (start < 0 && end < 0) {
          consumeCount = 0;
        }
      }
      if (consumeCount > paragraphs.length) {
        consumeCount = paragraphs.length;
      }
      int originalCount = sentencesAss.length;
      if (originalCount > paragraphs.length) {
        originalCount = paragraphs.length;
      }
      final List<SubtitlesSentenceModel> originalAssSentences =
          paragraphs.take(originalCount).toList(growable: false);

      paragraphs = paragraphs.sublist(consumeCount);
      sentencesAss.removeWhere((element) => element.words.isEmpty);

      List<SubtitlesSentenceModel> sentences = [];

      for (int j = 0; j < sentencesAss.length; j++) {
        // 段落中的句子

        /// 这是一句话
        SubtitlesSentenceModel dialogue = sentencesAss[j];

        List<AssBlankSubtitle> blankAss = [];
        String? blankText;
        final List<AssSubtitle> assTimelineWords =
            j < originalAssSentences.length
                ? originalAssSentences[j].words
                : dialogue.words;
        if (endBlank) {
          // 拆解结尾的{{n}}
          blankText = getOrgTextEndBlank(text, dialogue.words); //
          if (blankText != null) {
            blankAss = convertAssToModel(blankText, assTimelineWords,
                options: options);
          }
        } else {
          if (options != null) {
            blankText = getOrgTextBlank(text, dialogue.words, options); //
            if (blankText != null) {
              blankAss = convertAssToModel(blankText, assTimelineWords,
                  options: options);
            }
          }
        }

        // 添加到句子数组中
        sentences.add(SubtitlesSentenceModel(
          words: dialogue.words,
          blankWords: blankAss,
          sentenceText: blankText,
          sentenceEndTime: dialogue.sentenceEndTime,
          sentenceStartTime: dialogue.sentenceStartTime,
        ));
      }

      // 添加到段落数组中
      resultParagraphs.add(SubtitlesParagraphModel(
        sentences: sentences,
        paragraphText: itemText,
      ));
    }

    return resultParagraphs;
  }

  /// 根据ass数据获取对应的text text结尾带填空的
  static String? getOrgTextEndBlank(String? text, List<AssSubtitle> dialogue) {
    if (text == null || dialogue.isEmpty) return null;

    // 在text结尾是有{{n}}的，dialogue 是一句话，把结尾的{{n}}也带上
    final RegExp regexBlank = publicRegexBlank;

    // 1) 生成用于对齐的 plainText（移除占位符）
    String plainText = text.replaceAll(regexBlank, "");

    // 2) 在 plainText 中寻找本句的连续片段位置（容忍空格）
    List<String> tokenTexts = dialogue.map((e) => e.text).toList();
    if (tokenTexts.isEmpty) return null;

    int? matchStart;
    int? matchEnd;

    int searchStart = 0;
    while (searchStart <= plainText.length) {
      int cand = plainText.indexOf(tokenTexts[0], searchStart);
      if (cand == -1) break;

      int cur = cand + tokenTexts[0].length;
      bool ok = true;

      for (int i = 1; i < tokenTexts.length; i++) {
        while (cur < plainText.length) {
          var ch = plainText[cur];
          if (ch == ' ' || ch == '\n' || ch == '\t') {
            cur++;
          } else {
            break;
          }
        }
        if (cur + tokenTexts[i].length > plainText.length ||
            !plainText.startsWith(tokenTexts[i], cur)) {
          ok = false;
          break;
        }
        cur += tokenTexts[i].length;
      }

      if (ok) {
        matchStart = cand;
        matchEnd = cur;
        break;
      }

      searchStart = cand + 1;
    }

    if (matchStart == null || matchEnd == null) return null;

    // 3) 建立 原始text 与 plainText 的映射（占位符移除后长度为0）
    List<int> plainStarts = [];
    List<int> plainEnds = [];
    List<int> originalStarts = [];
    List<int> originalEnds = [];
    List<bool> isPlaceholder = [];

    int i = 0;
    int dst = 0;

    while (i < text.length) {
      Match? m = regexBlank.matchAsPrefix(text, i);
      if (m != null) {
        String ph = m.group(0)!;
        int srcStart = i;
        int srcEnd = i + ph.length;

        plainStarts.add(dst);
        plainEnds.add(dst); // 占位符在 plainText 中长度为0
        originalStarts.add(srcStart);
        originalEnds.add(srcEnd);
        isPlaceholder.add(true);

        i = srcEnd;
        continue;
      }

      int next = text.indexOf('{{', i);
      if (next == -1) {
        next = text.length;
      } else if (next == i) {
        next = i + 1;
      }

      String plain = text.substring(i, next);
      int srcStart = i;
      int srcEnd = next;

      plainStarts.add(dst);
      plainEnds.add(dst + plain.length);
      originalStarts.add(srcStart);
      originalEnds.add(srcEnd);
      isPlaceholder.add(false);

      i = next;
      dst += plain.length;
    }

    // 4) 将 plainText 上的 [matchStart, matchEnd) 映射为原始 text 的区间
    int? origStart;
    int? origEnd;

    int startSeg = -1;
    for (int s = 0; s < plainStarts.length; s++) {
      if (matchStart >= plainStarts[s] && matchStart < plainEnds[s]) {
        startSeg = s;
        break;
      }
    }
    if (startSeg == -1) {
      for (int s = plainStarts.length - 1; s >= 0; s--) {
        if (matchStart >= plainStarts[s] && matchStart <= plainEnds[s]) {
          startSeg = s;
          break;
        }
      }
      if (startSeg == -1) return null;
    }

    if (isPlaceholder[startSeg]) {
      origStart = originalStarts[startSeg];
    } else {
      int offset = matchStart - plainStarts[startSeg];
      origStart = originalStarts[startSeg] + offset;
    }

    int endSeg = -1;
    for (int s = 0; s < plainStarts.length; s++) {
      if (matchEnd > plainStarts[s] && matchEnd <= plainEnds[s]) {
        endSeg = s;
        break;
      }
    }
    if (endSeg == -1) {
      for (int s = plainStarts.length - 1; s >= 0; s--) {
        if (matchEnd >= plainStarts[s]) {
          endSeg = s;
          break;
        }
      }
      if (endSeg == -1) return null;
    }

    if (isPlaceholder[endSeg]) {
      origEnd = originalEnds[endSeg];
    } else {
      int offset = matchEnd - plainStarts[endSeg];
      origEnd = originalStarts[endSeg] + offset;
      if (origEnd > originalEnds[endSeg]) origEnd = originalEnds[endSeg];
    }

    if (origStart >= origEnd) return null;

    // 5) 扩展到包含结尾紧邻的占位符 {{n}}（允许中间有空白）
    int k = origEnd;
    while (k < text.length &&
        (text[k] == ' ' || text[k] == '\n' || text[k] == '\t')) {
      k++;
    }

    bool appended = false;
    while (k < text.length) {
      Match? pm = regexBlank.matchAsPrefix(text, k);
      if (pm != null) {
        k = k + pm.group(0)!.length;
        appended = true;
        while (k < text.length &&
            (text[k] == ' ' || text[k] == '\n' || text[k] == '\t')) {
          k++;
        }
        continue;
      }
      break;
    }

    if (appended) {
      origEnd = k;
    }

    return text.substring(origStart, origEnd);
  }

  /// 根据ass数据获取对应的text text中间带填空的
  static String? getOrgTextBlank(
      String? text, List<AssSubtitle> dialogue, List<TextOptionModel> options) {
    if (text == null || dialogue.isEmpty) return null;

    /// 如果是有填空 去完整text（用于对齐）
    String completeText = getCompleteText(text, options);
    if (completeText.isEmpty) return null;

    /// 1) 在 completeText 中寻找本句的连续片段位置（容忍空格/标点）
    /// 逐个 token 顺序验证，确保是同一段的连续匹配
    List<String> tokenTexts = dialogue.map((e) => e.text).toList();

    int? matchStart; // 在 completeText 中的起始位置
    int? matchEnd; // 在 completeText 中的结束位置（exclusive）

    if (tokenTexts.isEmpty) return null;

    // 候选起点遍历，找到一个能连续匹配整段 dialogue 的起点
    int searchStart = 0;
    while (searchStart <= completeText.length) {
      int cand = completeText.indexOf(tokenTexts[0], searchStart);
      if (cand == -1) break;

      int cur = cand + tokenTexts[0].length;
      bool ok = true;

      for (int i = 1; i < tokenTexts.length; i++) {
        // 跳过空白（容忍多个空格或换行）
        while (cur < completeText.length) {
          var ch = completeText[cur];
          if (ch == ' ' || ch == '\n' || ch == '\t') {
            cur++;
          } else {
            break;
          }
        }
        // 检查是否按顺序匹配下一个 token
        if (cur + tokenTexts[i].length > completeText.length ||
            !completeText.startsWith(tokenTexts[i], cur)) {
          ok = false;
          break;
        }
        cur += tokenTexts[i].length;
      }

      if (ok) {
        matchStart = cand;
        matchEnd = cur;
        break;
      }

      searchStart = cand + 1;
    }

    if (matchStart == null || matchEnd == null) return null;

    /// 2) 建立 completeText 与原始 text 的区段映射：
    ///    普通文本段按原样；占位符 {{n}} 段用 options 中的文本替换，
    ///    记录每个段的 [completedStart, completedEnd) 与 [originalStart, originalEnd) 范围。
    final RegExp regexBlank = publicRegexBlank;
    List<int> completedStarts = [];
    List<int> completedEnds = [];
    List<int> originalStarts = [];
    List<int> originalEnds = [];
    List<bool> isPlaceholder = [];

    int i = 0;
    int dst = 0;

    while (i < text.length) {
      // 尝试匹配占位符 {{n}}
      if (i + 1 < text.length && text[i] == '{' && text[i + 1] == '{') {
        Match? m = regexBlank.firstMatch(text.substring(i));
        if (m != null && m.start == 0) {
          String ph = m.group(0)!;
          String posStr = m.group(1)!;
          int pos = int.tryParse(posStr) ?? -1;

          String? rep;
          for (var opt in options) {
            if (opt.position == pos) {
              rep = opt.text;
              break;
            }
          }
          // 若无对应替换，则在 completeText 中仍保留占位符文本，以保证映射一致
          rep ??= ph;

          int srcStart = i;
          int srcEnd = i + ph.length;
          int dstStart = dst;
          int dstEnd = dst + rep.length;

          completedStarts.add(dstStart);
          completedEnds.add(dstEnd);
          originalStarts.add(srcStart);
          originalEnds.add(srcEnd);
          isPlaceholder.add(true);

          i = srcEnd;
          dst = dstEnd;
          continue;
        }
      }

      // 普通文本段（直到下一个占位符或结尾）
      int next = text.indexOf('{{', i);
      if (next == -1) next = text.length;
      if (next == i) {
        next = (i + 2) <= text.length ? (i + 2) : text.length;
      }

      String plain = text.substring(i, next);
      int srcStart = i;
      int srcEnd = next;
      int dstStart = dst;
      int dstEnd = dst + plain.length;

      completedStarts.add(dstStart);
      completedEnds.add(dstEnd);
      originalStarts.add(srcStart);
      originalEnds.add(srcEnd);
      isPlaceholder.add(false);

      i = next;
      dst = dstEnd;
    }

    /// 3) 将 completeText 上的 [matchStart, matchEnd) 映射为原始 text 的区间
    int? origStart;
    int? origEnd;

    // 找到起始所在的区段
    int startSeg = -1;
    for (int s = 0; s < completedStarts.length; s++) {
      if (matchStart >= completedStarts[s] && matchStart < completedEnds[s]) {
        startSeg = s;
        break;
      }
    }
    if (startSeg == -1) return null;

    if (isPlaceholder[startSeg]) {
      origStart = originalStarts[startSeg];
    } else {
      int offset = matchStart - completedStarts[startSeg];
      origStart = originalStarts[startSeg] + offset;
    }

    // 找到结束所在的区段（end 为 exclusive）
    int endSeg = -1;
    for (int s = 0; s < completedStarts.length; s++) {
      if (matchEnd > completedStarts[s] && matchEnd <= completedEnds[s]) {
        endSeg = s;
        break;
      }
    }
    if (endSeg == -1) {
      // 若正好落在某段边界之外，尝试修正为最后一段
      for (int s = completedStarts.length - 1; s >= 0; s--) {
        if (matchEnd >= completedStarts[s]) {
          endSeg = s;
          break;
        }
      }
      if (endSeg == -1) return null;
    }

    if (isPlaceholder[endSeg]) {
      origEnd = originalEnds[endSeg];
    } else {
      int offset = matchEnd - completedStarts[endSeg];
      origEnd = originalStarts[endSeg] + offset;
      if (origEnd > originalEnds[endSeg]) origEnd = originalEnds[endSeg];
    }

    if (origStart >= origEnd) return null;

    /// 4) 返回原始 text 中对应的片段（包含占位符）
    String resultText = text.substring(origStart, origEnd);
    return resultText;
  }
}

class _TextToken {
  final String leftSpace;
  final String text;

  const _TextToken(this.leftSpace, this.text);
}

class _AlignmentResult {
  final int editDistance;
  final List<int?> textToAssIndex;

  const _AlignmentResult({
    required this.editDistance,
    required this.textToAssIndex,
  });
}

class _GlueSplitAttempt {
  final int start;
  final int matchedCount;
  final int matchedNormLen;
  final List<_TextToken> pieces;

  const _GlueSplitAttempt({
    required this.start,
    required this.matchedCount,
    required this.matchedNormLen,
    required this.pieces,
  });
}

class _BlankToken {
  final String leftSpace;
  final String text;
  final bool isCloze;
  final String? alignText;

  const _BlankToken({
    required this.leftSpace,
    required this.text,
    required this.isCloze,
    this.alignText,
  });
}

class TextOptionModel {
  int position;
  String text;

  TextOptionModel(this.position, this.text);
}

/// 段落
class SubtitlesParagraphModel {
  List<SubtitlesSentenceModel> sentences;

  String paragraphText;

  SubtitlesParagraphModel({
    required this.sentences,
    required this.paragraphText,
  });
}

/// 句子
class SubtitlesSentenceModel {
  List<AssSubtitle> words;
  List<AssBlankSubtitle> blankWords;

  String? sentenceText;

  /// 翻译
  String? translateText;

  /// 句子的开始时间
  int? sentenceStartTime;

  /// 句子的结束时间
  int? sentenceEndTime;

  SubtitlesSentenceModel({
    required this.words,
    required this.blankWords,
    required this.sentenceText,
    this.translateText,
    this.sentenceStartTime,
    this.sentenceEndTime,
  });
}
