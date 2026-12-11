import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';
import '../helpers/text_painter_counter.dart';

// The size search is deterministic: for a given text, style and box it probes
// the same candidate sizes in the same order, and the FlutterTest font has
// fixed metrics. So the number of TextPainters one search creates is an exact
// integer, not a timing, and a refactor of the search must leave it unchanged.
// A change that is meant to lower it (a memo, a reused painter) updates these
// numbers in the same commit.
//
// Only the package's own painters are counted. The framework creates painters
// too (every rendered paragraph; in debug builds also the overflow indicator of
// every Flex), and how many differs between Flutter versions. So every
// scenario is pumped a second time with a plain Text in place of each
// AutoSizeText, and that count is subtracted.
//
// The numbers were recorded on Flutter 3.47.9. They must be the same on the
// Flutter 3.27 floor.

/// Pumps one step of a scenario, with a plain [Text] in place of every
/// [AutoSizeText] when [control] is true.
typedef _Step = Future<void> Function(WidgetTester tester, bool control);

/// The number of painters the package creates in each of [steps].
Future<List<int>> _ownPainters(WidgetTester tester, List<_Step> steps) async {
  Future<List<int>> count(bool control) async {
    final counter = TextPainterCounter.start();
    final counts = <int>[];
    for (final step in steps) {
      counter.reset();
      await step(tester, control);
      counts.add(counter.created);
    }
    await tester.pumpWidget(const SizedBox());
    counter.stop();
    return counts;
  }

  final control = await count(true);
  final total = await count(false);
  return [for (var i = 0; i < steps.length; i++) total[i] - control[i]];
}

typedef _Single = Widget Function(
  String text, {
  required double fontSize,
  required int? maxLines,
  required bool wrapWords,
  required bool control,
});

Widget _plain(
  String text, {
  required double fontSize,
  required int? maxLines,
  required bool wrapWords,
  required bool control,
}) {
  final style = TextStyle(fontSize: fontSize);
  return control
      ? Text(text, style: style, maxLines: maxLines)
      : AutoSizeText(
          text,
          style: style,
          maxLines: maxLines,
          wrapWords: wrapWords,
        );
}

Widget _rich(
  String text, {
  required double fontSize,
  required int? maxLines,
  required bool wrapWords,
  required bool control,
}) {
  final style = TextStyle(fontSize: fontSize);
  final span = TextSpan(text: text);
  return control
      ? Text.rich(span, style: style, maxLines: maxLines)
      : AutoSizeText.rich(
          span,
          style: style,
          maxLines: maxLines,
          wrapWords: wrapWords,
        );
}

void main() {
  final constructors = <String, _Single>{
    'AutoSizeText': _plain,
    'AutoSizeText.rich': _rich,
  };

  constructors.forEach((name, build) {
    _Step single(
      String text, {
      double fontSize = 30,
      int? maxLines = 1,
      bool wrapWords = true,
      required double width,
      double? height,
    }) =>
        (tester, control) => pumpAutoSize(
              tester,
              build(
                text,
                fontSize: fontSize,
                maxLines: maxLines,
                wrapWords: wrapWords,
                control: control,
              ),
              width: width,
              height: height,
            );

    group('$name measures', () {
      testWidgets('once when the text fits at the style size', (tester) async {
        expect(
          await _ownPainters(tester, [single('XXXX', width: 200)]),
          [1],
        );
      });

      testWidgets('six times when new text has to shrink from 30 to 20',
          (tester) async {
        expect(
          await _ownPainters(tester, [
            single('XXXX', width: 200),
            single('XXXXXXXXXX', width: 200),
          ]),
          [1, 6],
        );
      });

      testWidgets('six times again when the width changes', (tester) async {
        expect(
          await _ownPainters(tester, [
            single('XXXXXXXXXX', width: 200),
            single('XXXXXXXXXX', width: 150),
          ]),
          [6, 6],
        );
      });

      testWidgets('eleven times when shrinking from 1000', (tester) async {
        expect(
          await _ownPainters(tester, [
            single(
              'XXXXXXXXXX',
              fontSize: 1000,
              maxLines: null,
              width: 150,
              height: 100,
            ),
          ]),
          [11],
        );
      });

      testWidgets('nine times with wrapWords false', (tester) async {
        expect(
          await _ownPainters(tester, [
            single(
              'XXXXX XXXXX',
              maxLines: null,
              wrapWords: false,
              width: 120,
            ),
          ]),
          [9],
        );
      });

      testWidgets('once when the same text fits with wrapWords true',
          (tester) async {
        expect(
          await _ownPainters(tester, [
            single('XXXXX XXXXX', maxLines: null, width: 120),
          ]),
          [1],
        );
      });
    });
  });

  group('presetFontSizes measures', () {
    _Step presets(double width) => (tester, control) => pumpAutoSize(
          tester,
          control
              ? Text('XXXXXXXXXX', maxLines: 1)
              : AutoSizeText(
                  'XXXXXXXXXX',
                  presetFontSizes: [60, 50, 40, 30, 25, 20, 15, 10],
                  maxLines: 1,
                ),
          width: width,
        );

    testWidgets('three times when the 20 preset fits', (tester) async {
      expect(await _ownPainters(tester, [presets(200)]), [3]);
    });

    testWidgets('three times when no preset fits', (tester) async {
      expect(await _ownPainters(tester, [presets(50)]), [3]);
    });

    testWidgets('four times when the largest preset fits', (tester) async {
      expect(await _ownPainters(tester, [presets(600)]), [4]);
    });
  });

  group('AutoSizeGroup members measure', () {
    // Every member searches from 60 in a box 15 px narrower than the one
    // before. The sync frame rebuilds every member with the same inputs and
    // constraints, so it measures nothing again.
    const expected = {2: 14, 10: 69};
    for (final members in expected.keys) {
      testWidgets(
          '${expected[members]} times on the first frame and not again on '
          'the sync frame, $members members', (tester) async {
        final group = AutoSizeGroup();
        Widget column(bool control) => Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                children: [
                  for (var i = 0; i < members; i++)
                    SizedBox(
                      width: 300.0 - i * 15,
                      height: 40,
                      child: control
                          ? Text(
                              'XXXXXX',
                              style: TextStyle(fontSize: 60),
                              maxLines: 1,
                            )
                          : AutoSizeText(
                              'XXXXXX',
                              style: TextStyle(fontSize: 60),
                              minFontSize: 1,
                              maxLines: 1,
                              group: group,
                            ),
                    ),
                ],
              ),
            );

        expect(
          await _ownPainters(tester, [
            (tester, control) => tester.pumpWidget(column(control)),
            (tester, control) => tester.pump(),
          ]),
          [expected[members], 0],
        );
      });
    }
  });
}
