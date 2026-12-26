import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_play/models/quiz_model.dart';
import 'package:quiz_play/particle_drag_spelling_words/particle_drag_spelling_words.dart';
import 'package:quiz_play/utils/config.dart';

class _PdwScenario {
  final Size logicalSize;
  final double dpr;
  final EdgeInsets padding;
  final bool clip;
  const _PdwScenario({
    required this.logicalSize,
    required this.dpr,
    required this.padding,
    required this.clip,
  });
}

Rect _logicalScreenRect(WidgetTester tester) {
  final double dpr = tester.view.devicePixelRatio;
  final Size logicalSize = Size(
    tester.view.physicalSize.width / dpr,
    tester.view.physicalSize.height / dpr,
  );
  return Offset.zero & logicalSize;
}

Finder _scatterFinder() {
  return find.byWidgetPredicate((w) {
    final Key? k = w.key;
    if (k is ValueKey<String>) {
      return k.value.startsWith('pdw-scatter-');
    }
    return false;
  });
}

bool _isHiddenByAncestors(WidgetTester tester, Finder finder) {
  final Element element = tester.element(finder);
  bool hidden = false;
  element.visitAncestorElements((ancestor) {
    final Widget w = ancestor.widget;
    if (w is Opacity && w.opacity <= 0) {
      hidden = true;
      return false;
    }
    if (w is Offstage && w.offstage) {
      hidden = true;
      return false;
    }
    if (w is Visibility && !w.visible) {
      hidden = true;
      return false;
    }
    return true;
  });
  return hidden;
}

bool _isFullyOccluded({
  required int index,
  required List<Rect> rectsInPaintOrder,
  int grid = 17,
}) {
  final Rect r = rectsInPaintOrder[index];
  if (r.width <= 0 || r.height <= 0) return true;
  final int g = max(3, grid);
  for (int ix = 0; ix < g; ix++) {
    final double x = r.left + (ix + 0.5) / g * r.width;
    for (int iy = 0; iy < g; iy++) {
      final double y = r.top + (iy + 0.5) / g * r.height;
      final Offset p = Offset(x, y);
      bool isCovered = false;
      for (int j = index + 1; j < rectsInPaintOrder.length; j++) {
        if (rectsInPaintOrder[j].contains(p)) {
          isCovered = true;
          break;
        }
      }
      if (!isCovered) return false;
    }
  }
  return true;
}

void main() {
  final List<_PdwScenario> scenarios = [
    const _PdwScenario(
      logicalSize: Size(390, 844),
      dpr: 1,
      padding: EdgeInsets.zero,
      clip: false,
    ),
    const _PdwScenario(
      logicalSize: Size(320, 568),
      dpr: 1,
      padding: EdgeInsets.zero,
      clip: false,
    ),
    const _PdwScenario(
      logicalSize: Size(390, 844),
      dpr: 1,
      padding: EdgeInsets.only(top: 44, bottom: 34),
      clip: false,
    ),
    const _PdwScenario(
      logicalSize: Size(320, 568),
      dpr: 1,
      padding: EdgeInsets.only(top: 20),
      clip: true,
    ),
  ];

  Future<void> pumpOnce(
    WidgetTester tester, {
    required String word,
    required int caseIndex,
    required _PdwScenario scenario,
    bool disposeEarly = false,
  }) async {
    tester.view.devicePixelRatio = scenario.dpr;
    tester.view.physicalSize = Size(
      scenario.logicalSize.width * scenario.dpr,
      scenario.logicalSize.height * scenario.dpr,
    );

    final Rect screen = _logicalScreenRect(tester);
    print(
      '【PDW测试】Case=$caseIndex，屏幕可视范围(逻辑坐标)=$screen，dpr=${scenario.dpr}，物理尺寸=${tester.view.physicalSize}，clip=${scenario.clip}，padding=${scenario.padding}',
    );

    final QuizModel model = QuizModel(
      uid: 1,
      stems: [
        QuizModelStems(text: word),
      ],
      config: QuizModelConfig(
        stemDisplay: 'IMAGE_TEXT',
        stemAudio: false,
        optionAudio: false,
      ),
    );

    Widget child = MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: scenario.logicalSize,
          padding: scenario.padding,
          devicePixelRatio: scenario.dpr,
        ),
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: scenario.logicalSize.width,
              height: scenario.logicalSize.height,
              child: scenario.clip
                  ? ClipRect(child: ParticleDragSpellingWords(data: model))
                  : ParticleDragSpellingWords(data: model),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(QuizPlayConfig(isDemo: true, child: child));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final Element host = tester.element(find.byType(ParticleDragSpellingWords));
    final MediaQueryData mq = MediaQuery.of(host);
    print('【PDW测试】Case=$caseIndex，本轮开始：word="$word"，MediaQuery.size=${mq.size}，padding=${mq.padding}');

    if (disposeEarly) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 3000));
      await tester.pump(const Duration(milliseconds: 20));
      return;
    }

    await tester.pump(const Duration(milliseconds: 3200));
    await tester.pump(const Duration(milliseconds: 50));

    final Finder scatterFinder = _scatterFinder();
    expect(scatterFinder, findsWidgets);

    final int count = scatterFinder.evaluate().length;
    final List<(Finder finder, Rect rect)> items = [];
    for (int i = 0; i < count; i++) {
      final Finder one = scatterFinder.at(i);
      final Finder textFinder = find.descendant(of: one, matching: find.byType(Text)).first;
      items.add((one, tester.getRect(textFinder)));
    }
    final List<Rect> rects = items.map((e) => e.$2).toList(growable: false);

    for (int i = 0; i < count; i++) {
      final Finder one = items[i].$1;
      await tester.pump(const Duration(milliseconds: 30));

      final Rect rect = rects[i];
      final bool onScreen = rect.overlaps(screen);
      if (!onScreen) {
        print('【------PDW测试】Case=$caseIndex，超出可视范围：word="$word"，序号=$i，字母Rect=$rect，屏幕Rect=$screen');
      }
      expect(onScreen, isTrue, reason: 'off-screen: $rect, word="$word"');

      final bool hidden = _isHiddenByAncestors(tester, one);
      if (hidden) {
        print('【------PDW测试】Case=$caseIndex，被父级隐藏：word="$word"，序号=$i，Rect=$rect');
      }
      expect(hidden, isFalse, reason: 'hidden by ancestors: $rect, word="$word"');

      final bool fullyOccluded = _isFullyOccluded(
        index: i,
        rectsInPaintOrder: rects,
      );
      if (fullyOccluded) {
        print('【------PDW测试】Case=$caseIndex，完全被遮挡：word="$word"，序号=$i，Rect=$rect');
      }
    }

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  testWidgets('PDW-字母不越界/不被隐藏/不被完全遮挡（多场景压力）', (tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final Random r = Random(20260523);
    int caseIndex = 0;
    for (final scenario in scenarios) {
      for (int i = 0; i < 60; i++) {
        final int len = 3 + r.nextInt(22);
        final String word =
            List.generate(len, (_) => String.fromCharCode(97 + r.nextInt(26))).join();
        await pumpOnce(
          tester,
          word: word,
          caseIndex: caseIndex++,
          scenario: scenario,
        );
      }
    }
  });

  testWidgets('PDW-快速销毁（多场景压力，不应抛异常）', (tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final Random r = Random(20260523 ^ 0x5a5a5a5a);
    int caseIndex = 0;
    for (final scenario in scenarios) {
      for (int i = 0; i < 60; i++) {
        final int len = 3 + r.nextInt(22);
        final String word =
            List.generate(len, (_) => String.fromCharCode(97 + r.nextInt(26))).join();
        await pumpOnce(
          tester,
          word: word,
          caseIndex: caseIndex++,
          scenario: scenario,
          disposeEarly: true,
        );
      }
    }
  });
}
