import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_play/utils/karaoke_subtitles_utils.dart';

void main() {
  test('Moonlight line should highlight words and keep punctuation timing correct', () {
    final String itemText = '周雨（默认）: Moonlight before my bed, maybe frost on the ground...';
    final String assText =
        r'''Dialogue: 0,0:00:34.02,0:00:39.73,Default,,0,0,0,,{\k75}Moonlight {\k45}before {\k19}my {\k65}bed, {\k50}maybe {\k53}frost {\k16}on {\k12}the {\k68}ground.{\k10}{\k47}.{\k10}{\k47}.''';

    final allAss = KaraokeSubtitlesUtils.parseKaraokeSubtitlesDialogueToSentence(assText, splitSymbol: true);
    final mapped = KaraokeSubtitlesUtils.parseAssLineBreakByText(itemText, allAss);
    expect(mapped, isNotEmpty);
    expect(mapped.first.words, isNotEmpty);

    final words = mapped.first.words;

    AssSubtitle? findToken(String t) {
      for (final w in words) {
        if (w.text == t) return w;
      }
      return null;
    }

    final moonlight = findToken('Moonlight');
    expect(moonlight, isNotNull);
    expect(moonlight!.startTime, greaterThanOrEqualTo(0));
    expect(moonlight.endTime, greaterThanOrEqualTo(moonlight.startTime));

    final bed = findToken('bed');
    final comma = findToken(',');
    final maybe = findToken('maybe');
    expect(bed, isNotNull);
    expect(comma, isNotNull);
    expect(maybe, isNotNull);

    expect(comma!.startTime, equals(bed!.startTime));
    expect(comma.endTime, equals(bed.endTime));
    expect(comma.startTime, isNot(equals(maybe!.startTime)));
  });

  test('ASS should count empty karaoke units so later words do not highlight early', () {
    final String assText =
        r'''Dialogue: 0,0:00:0.00,0:00:2.00,Default,,0,0,0,,{\k20}a{\k30}{\k30}boy''';

    final dialogues = KaraokeSubtitlesUtils.parseKaraokeSubtitlesDialogueToSentence(assText, splitSymbol: true);
    expect(dialogues, isNotEmpty);
    final words = dialogues.first.words;

    final a = words.firstWhere((w) => w.text == 'a');
    final boy = words.firstWhere((w) => w.text == 'boy');

    expect(a.startTime, equals(0));
    expect(a.endTime, equals(200));
    expect(boy.startTime, equals(500));
    expect(boy.endTime, equals(800));
  });

  test('parseAssParagraph should map Moonlight time even with speaker prefix', () {
    final String text = '周雨（默认）: Moonlight before my bed, maybe frost on the ground...';
    final String assText =
        r'''Dialogue: 0,0:00:34.02,0:00:39.73,Default,,0,0,0,,{\k75}Moonlight {\k45}before {\k19}my {\k65}bed, {\k50}maybe {\k53}frost {\k16}on {\k12}the {\k68}ground.{\k10}{\k47}.{\k10}{\k47}.''';

    final paragraphs = KaraokeSubtitlesUtils.parseAssParagraph(text, assText, splitSymbol: true, options: const []);
    expect(paragraphs, isNotEmpty);
    expect(paragraphs.first.sentences, isNotEmpty);
    final sentence = paragraphs.first.sentences.first;
    expect(sentence.blankWords, isNotEmpty);

    AssBlankSubtitle? findBlank(String t) {
      for (final w in sentence.blankWords) {
        if (w.text == t) return w;
      }
      return null;
    }

    final moonlight = findBlank('Moonlight');
    expect(moonlight, isNotNull);
    expect(moonlight!.startTime, greaterThanOrEqualTo(0));
    expect(moonlight.endTime, greaterThanOrEqualTo(moonlight.startTime));
  });

  test('Cloze token should inherit timing from its filled option', () {
    final String text = 'A new day began at the {{1}} gate.';
    final String assText =
        r'''Dialogue: 0,0:00:0.00,0:00:2.12,Default,,0,0,0,,{\k8}A {\k32}new {\k28}day {\k41}began {\k9}at {\k8}the {\k37}school {\k49}gate.''';

    final allAss = KaraokeSubtitlesUtils.parseKaraokeSubtitlesDialogueToSentence(assText, splitSymbol: true);
    final assWords = allAss.first.words;
    final AssSubtitle schoolAss = assWords.firstWhere((w) => w.text == 'school');

    final paragraphs = KaraokeSubtitlesUtils.parseAssParagraph(
      text,
      assText,
      splitSymbol: true,
      options: [TextOptionModel(1, 'school')],
    );

    final sentence = paragraphs.first.sentences.first;
    AssBlankSubtitle? cloze;
    for (final w in sentence.blankWords) {
      if (w.text == '{{1}}') cloze = w;
    }
    expect(cloze, isNotNull);
    expect(cloze!.startTime, equals(schoolAss.startTime));
    expect(cloze.endTime, equals(schoolAss.endTime));
  });

  test('Cloze token should not be -1 even if options missing (wildcard align)', () {
    final String text = 'Saturn is the {{1}}, planet.';
    final String assText =
        r'''Dialogue: 0,0:00:0.00,0:00:3.00,Default,,0,0,0,,{\k20}Saturn {\k20}is {\k20}the {\k40}sixth, {\k40}planet.''';

    final allAss = KaraokeSubtitlesUtils.parseKaraokeSubtitlesDialogueToSentence(assText, splitSymbol: true);
    final assWords = allAss.first.words;
    final AssSubtitle sixth = assWords.firstWhere((w) => w.text.startsWith('sixth'));

    final paragraphs = KaraokeSubtitlesUtils.parseAssParagraph(
      text,
      assText,
      splitSymbol: true,
      options: const [],
    );

    final tokens = paragraphs.first.sentences.first.blankWords;
    AssBlankSubtitle? cloze;
    AssBlankSubtitle? comma;
    for (final w in tokens) {
      if (w.text == '{{1}}') cloze = w;
      if (w.text == ',') comma = w;
    }
    expect(cloze, isNotNull);
    expect(cloze!.startTime, equals(sixth.startTime));
    expect(cloze.endTime, equals(sixth.endTime));
    expect(comma, isNotNull);
    expect(comma!.startTime, equals(sixth.startTime));
    expect(comma.endTime, equals(sixth.endTime));
  });

  test('No-space English should still be split and highlighted (spaces from ASS)', () {
    final String text = 'Anewdaybeganatthe {{1}} gate.';
    final String assText =
        r'''Dialogue: 0,0:00:0.00,0:00:2.12,Default,,0,0,0,,{\k8}A {\k32}new {\k28}day {\k41}began {\k9}at {\k8}the {\k37}school {\k49}gate.''';

    final paragraphs = KaraokeSubtitlesUtils.parseAssParagraph(
      text,
      assText,
      splitSymbol: true,
      options: [TextOptionModel(1, 'school')],
    );

    final tokens = paragraphs.first.sentences.first.blankWords;
    AssBlankSubtitle? a;
    AssBlankSubtitle? newWord;
    AssBlankSubtitle? theWord;
    for (final w in tokens) {
      if (w.text == 'A') a = w;
      if (w.text == 'new') newWord = w;
      if (w.text == 'the') theWord = w;
    }
    expect(a, isNotNull);
    expect(newWord, isNotNull);
    expect(theWord, isNotNull);
    expect(a!.startTime, greaterThanOrEqualTo(0));
    expect(newWord!.startTime, greaterThanOrEqualTo(0));
    expect(theWord!.startTime, greaterThanOrEqualTo(0));

    final rendered = tokens.map((w) => '${w.leftSpace}${w.text}').join();
    expect(rendered, equals('A new day began at the {{1}} gate.'));
  });
}
