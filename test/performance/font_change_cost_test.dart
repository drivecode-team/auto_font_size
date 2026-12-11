import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/late_font.dart';
import '../helpers/pump.dart';
import '../helpers/text_painter_counter.dart';

// When a font finishes loading, every visible AutoSizeText has to fit its
// text again. That must cost no more than mounting the texts afresh: one
// rebuild and one size search per text.
//
// A search is counted by the painters it creates, which for a given text,
// font and box is an exact number. Painters the framework creates are
// subtracted by pumping the same steps with a Text in place of each
// AutoSizeText.

const _count = 20;

Widget _texts(String family, {required bool control}) => Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: TextStyle(fontFamily: family, fontSize: 30),
        child: Column(
          children: [
            for (var i = 0; i < _count; i++)
              SizedBox(
                width: 260,
                height: 25,
                child: control
                    ? const Text('Late font label text', maxLines: 1)
                    : AutoSizeText('Late font label text', maxLines: 1),
              ),
          ],
        ),
      ),
    );

/// The painters created while [body] runs.
Future<int> _painters(Future<void> Function() body) async {
  final counter = TextPainterCounter.start();
  await body();
  counter.stop();
  return counter.created;
}

List<double> _fontSizes(WidgetTester tester) => [
      for (final element in find.byType(AutoSizeText).evaluate())
        effectiveFontSize(tester, find.byWidget(element.widget)),
    ];

void main() {
  testWidgets(
      'a late font costs each of 20 AutoSizeTexts at most one rebuild and '
      'one size search', (tester) async {
    // https://github.com/simc/auto_size_text/issues/123
    // Font families match regardless of case, so the names differ in more.
    const family = 'Late font for AutoSizeTexts';
    const controlFamily = 'Late font for plain Texts';

    await tester.pumpWidget(_texts(controlFamily, control: true));
    final controlChange = await _painters(() async {
      await loadSdkFont(tester, controlFamily);
      await tester.pump();
      await tester.pump();
    });

    await tester.pumpWidget(_texts(family, control: false));
    await tester.pump();
    final withFallback = _fontSizes(tester);
    final rebuilds = <Element, int>{};
    late int change;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is AutoSizeText) {
        rebuilds[element] = (rebuilds[element] ?? 0) + 1;
      }
    };
    try {
      change = await _painters(() async {
        await loadSdkFont(tester, family);
        await tester.pump();
        await tester.pump();
      });
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    final changed = _fontSizes(tester);

    await tester.pumpWidget(const SizedBox());
    final fresh = await _painters(() async {
      await tester.pumpWidget(_texts(family, control: false));
      await tester.pump();
    });
    final freshSizes = _fontSizes(tester);
    await tester.pumpWidget(const SizedBox());
    final freshControl = await _painters(() async {
      await tester.pumpWidget(_texts(family, control: true));
      await tester.pump();
    });

    expect(withFallback, isNot(freshSizes), reason: 'the font changes nothing');
    expect(changed, freshSizes);
    expect(rebuilds.values.where((count) => count > 1), isEmpty);
    final oneSearchEach = fresh - freshControl;
    expect(oneSearchEach, greaterThanOrEqualTo(_count));
    expect(change - controlChange, lessThanOrEqualTo(oneSearchEach));
  });
}
