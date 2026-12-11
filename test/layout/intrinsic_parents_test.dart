import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

// Parents that size their children from intrinsic sizes ask AutoSizeText for
// them before its layout. With a LayoutBuilder inside, that threw in debug
// and laid out nothing (simc/auto_size_text#77). AutoSizeText has to answer
// like a Text at the size it is going to render.

const _boxKey = ValueKey('box');

/// Pumps [build] with an AutoSizeText and then with a Text in its place, and
/// returns the errors reported for the AutoSizeText.
///
/// [readAutoSize] reads what the test needs from the AutoSizeText tree before
/// the Text tree replaces it, and the Text tree is left pumped for the test to
/// compare against. After errors the Text tree is not pumped.
Future<List<String>> _pumpAgainstText(
  WidgetTester tester,
  Widget Function(Widget text) build, {
  required Widget autoSizeText,
  required Widget text,
  required void Function() readAutoSize,
  Size surface = const Size(800, 600),
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  final errors = await collectErrorsCheckingIntrinsics(() async {
    await pumpMaterial(
      tester,
      build(autoSizeText),
      surface: surface,
      textScaler: textScaler,
    );
  });
  if (errors.isNotEmpty) {
    return summaries(errors);
  }
  readAutoSize();
  await pumpMaterial(
    tester,
    build(text),
    surface: surface,
    textScaler: textScaler,
  );
  return summaries(errors);
}

double _textFontSize(WidgetTester tester) =>
    effectiveFontSize(tester, find.byType(Text).first);

void main() {
  group('AutoSizeText inside', () {
    // A tight width makes IntrinsicWidth skip the query, so only a loose
    // bound reproduces the bug.
    testWidgets(
        'IntrinsicWidth under a loose max width takes the width of '
        'a Text', (tester) async {
      late Size size;
      late double fontSize;
      Widget build(Widget text) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 100),
              child: IntrinsicWidth(key: _boxKey, child: text),
            ),
          );

      final errors = await _pumpAgainstText(
        tester,
        build,
        autoSizeText: AutoSizeText('Hello', maxLines: 1),
        text: const Text('Hello', maxLines: 1),
        readAutoSize: () {
          size = tester.getSize(find.byKey(_boxKey));
          fontSize = effectiveFontSize(tester);
        },
      );

      expect(errors, isEmpty);
      expect(fontSize, _textFontSize(tester));
      expect(size, tester.getSize(find.byKey(_boxKey)));
    });

    testWidgets(
        'IntrinsicWidth under a loose max width narrower than the '
        'text shrinks it to that width', (tester) async {
      final errors = await collectErrorsCheckingIntrinsics(() async {
        await pumpMaterial(
          tester,
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 100),
              child: IntrinsicWidth(
                key: _boxKey,
                child: AutoSizeText(
                  'Hello intrinsic width',
                  maxLines: 1,
                  minFontSize: 4,
                ),
              ),
            ),
          ),
        );
      });

      expect(summaries(errors), isEmpty);
      expect(tester.getSize(find.byKey(_boxKey)).width, 100);
      expect(effectiveFontSize(tester), lessThan(14));
      expect(paragraphOf(tester).didExceedMaxLines, isFalse);
    });

    testWidgets(
        'a Table with intrinsic column widths sizes the columns like '
        'Text cells', (tester) async {
      late Size size;
      Widget build(Widget Function(String) cell) => Center(
            child: Table(
              key: _boxKey,
              defaultColumnWidth: const IntrinsicColumnWidth(),
              children: [
                TableRow(children: [cell('cell one'), cell('cell two longer')]),
                TableRow(children: [cell('three'), cell('four')]),
              ],
            ),
          );

      final errors = await collectErrorsCheckingIntrinsics(() async {
        await pumpMaterial(
          tester,
          build((data) => AutoSizeText(data, maxLines: 1)),
        );
      });
      expect(summaries(errors), isEmpty);
      size = tester.getSize(find.byKey(_boxKey));
      final fontSizes = [
        for (final element in find.byType(AutoSizeText).evaluate())
          effectiveFontSize(tester, find.byWidget(element.widget)),
      ];

      await pumpMaterial(tester, build((data) => Text(data, maxLines: 1)));

      expect(fontSizes, everyElement(14));
      expect(size, tester.getSize(find.byKey(_boxKey)));
    });

    testWidgets(
        'SliverFillRemaining without a scroll body renders like a '
        'Text', (tester) async {
      late double fontSize;
      late Size size;
      final errors = await _pumpAgainstText(
        tester,
        (text) => CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(children: [text]),
            ),
          ],
        ),
        autoSizeText: AutoSizeText('Sliver fill text', key: _boxKey),
        text: const Text('Sliver fill text', key: _boxKey),
        readAutoSize: () {
          fontSize = effectiveFontSize(tester);
          size = tester.getSize(find.byKey(_boxKey));
        },
      );

      expect(errors, isEmpty);
      expect(fontSize, _textFontSize(tester));
      expect(size, tester.getSize(find.byKey(_boxKey)));
    });

    testWidgets(
        'a ListTile title renders like a Text and answers its dry '
        'layout', (tester) async {
      late double fontSize;
      late Size size;
      late Size drySize;
      final errors = await _pumpAgainstText(
        tester,
        (text) => ListTile(key: _boxKey, title: text),
        autoSizeText: AutoSizeText('List tile title', maxLines: 1),
        text: const Text('List tile title', maxLines: 1),
        readAutoSize: () {
          fontSize = effectiveFontSize(tester);
          final box = tester.renderObject<RenderBox>(find.byKey(_boxKey));
          size = box.size;
          drySize = box.getDryLayout(box.constraints);
        },
      );

      expect(errors, isEmpty);
      expect(fontSize, _textFontSize(tester));
      expect(size, tester.getSize(find.byKey(_boxKey)));
      expect(drySize, size);
    });

    testWidgets(
        'an AlertDialog action button renders like a Text, screen '
        'width 1024', (tester) async {
      late double fontSize;
      late Size size;
      const buttonKey = ValueKey('button');
      final errors = await _pumpAgainstText(
        tester,
        (text) => AlertDialog(
          title: const Text('Title'),
          actions: [
            TextButton(key: buttonKey, onPressed: () {}, child: text),
          ],
        ),
        autoSizeText: AutoSizeText('Cancel', maxLines: 1),
        text: const Text('Cancel', maxLines: 1),
        readAutoSize: () {
          fontSize = effectiveFontSize(tester);
          size = tester.getSize(find.byKey(buttonKey));
        },
        surface: const Size(1024, 800),
      );

      expect(errors, isEmpty);
      expect(fontSize, effectiveFontSize(tester, find.text('Cancel')));
      expect(size, tester.getSize(find.byKey(buttonKey)));
    });

    testWidgets(
        'IntrinsicHeight around a baseline-aligned Row renders like a '
        'Text', (tester) async {
      late double fontSize;
      late Size size;
      const style = TextStyle(fontSize: 30);
      final errors = await _pumpAgainstText(
        tester,
        (text) => Center(
          child: IntrinsicHeight(
            key: _boxKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: text),
                const Text('beside'),
              ],
            ),
          ),
        ),
        autoSizeText: AutoSizeText('Baseline', maxLines: 1, style: style),
        text: const Text('Baseline', maxLines: 1, style: style),
        readAutoSize: () {
          fontSize = effectiveFontSize(tester);
          size = tester.getSize(find.byKey(_boxKey));
        },
      );

      expect(errors, isEmpty);
      expect(fontSize, 30);
      expect(size, tester.getSize(find.byKey(_boxKey)));
    });
  });

  group('AutoSizeText intrinsic sizes', () {
    final texts = <String, (Widget, Widget)>{
      'plain': (
        AutoSizeText('Intrinsic size text', style: TextStyle(fontSize: 20)),
        const Text('Intrinsic size text', style: TextStyle(fontSize: 20)),
      ),
      '.rich': (
        AutoSizeText.rich(
          TextSpan(
            text: 'Intrinsic ',
            children: [TextSpan(text: 'size text')],
          ),
          style: TextStyle(fontSize: 20),
        ),
        const Text.rich(
          TextSpan(
            text: 'Intrinsic ',
            children: [TextSpan(text: 'size text')],
          ),
          style: TextStyle(fontSize: 20),
        ),
      ),
    };
    const scales = {'1.0': TextScaler.noScaling, '2.0': TextScaler.linear(2)};

    texts.forEach((name, pair) {
      final (autoSizeText, text) = pair;
      scales.forEach((scaleName, scaler) {
        testWidgets(
            'of $name at scale $scaleName, without bounds, are those of a '
            'Text at the style size', (tester) async {
          await pumpMaterial(
            tester,
            Center(child: autoSizeText),
            textScaler: scaler,
          );
          final box = tester.renderObject<RenderBox>(find.byType(AutoSizeText));
          final maxWidth = box.getMaxIntrinsicWidth(double.infinity);
          final minHeight = box.getMinIntrinsicHeight(double.infinity);
          final maxHeight = box.getMaxIntrinsicHeight(double.infinity);

          await pumpMaterial(tester, Center(child: text), textScaler: scaler);
          final textBox = tester.renderObject<RenderBox>(find.byType(RichText));

          expect(maxWidth, textBox.getMaxIntrinsicWidth(double.infinity));
          expect(minHeight, textBox.getMinIntrinsicHeight(double.infinity));
          expect(maxHeight, textBox.getMaxIntrinsicHeight(double.infinity));
        });
      });
    });

    // The minimum intrinsic width is the one of the smallest size the text can
    // render, so a Table can squeeze an AutoSizeText column and the text then
    // shrinks into it.
    testWidgets('min width is that of a Text at minFontSize', (tester) async {
      await pumpMaterial(
        tester,
        Center(
          child: AutoSizeText(
            'Intrinsic size text',
            minFontSize: 10,
            style: TextStyle(fontSize: 20),
          ),
        ),
      );
      final box = tester.renderObject<RenderBox>(find.byType(AutoSizeText));
      final minWidth = box.getMinIntrinsicWidth(double.infinity);

      await pumpMaterial(
        tester,
        const Center(
          child: Text('Intrinsic size text', style: TextStyle(fontSize: 10)),
        ),
      );
      final textBox = tester.renderObject<RenderBox>(find.byType(RichText));

      expect(minWidth, textBox.getMinIntrinsicWidth(double.infinity));
    });
  });

  group('AutoSizeText with maxLines 1 inside IntrinsicWidth with room', () {
    const texts = ['Hello', 'Hello intrinsic width', 'iiiii WWW mm 123'];
    const fontSizes = [13.7, 14.0, 22.3, 30.0];
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'renders at its style size on one line like a Text, scale $scale',
          (tester) async {
        final failures = <String>[];
        var rows = 0;
        for (final data in texts) {
          for (final fontSize in fontSizes) {
            for (final stepGranularity in [1.0, 0.5]) {
              final style = TextStyle(fontSize: fontSize, letterSpacing: 0.25);
              Widget build(Widget text) =>
                  Center(child: IntrinsicWidth(key: _boxKey, child: text));
              final errors = await collectErrorsCheckingIntrinsics(() async {
                await pumpMaterial(
                  tester,
                  build(
                    AutoSizeText(
                      data,
                      maxLines: 1,
                      stepGranularity: stepGranularity,
                      minFontSize: 6,
                      style: style,
                    ),
                  ),
                  surface: const Size(4000, 600),
                  textScaler: TextScaler.linear(scale),
                );
              });
              rows++;
              final row = '"$data" fontSize: $fontSize, '
                  'stepGranularity: $stepGranularity';
              if (errors.isNotEmpty) {
                failures.add('$row: ${summaries(errors).first}');
                continue;
              }
              final rendered = effectiveFontSize(tester);
              final exceeded = paragraphOf(tester).didExceedMaxLines;
              final size = tester.getSize(find.byKey(_boxKey));

              await pumpMaterial(
                tester,
                build(Text(data, maxLines: 1, style: style)),
                surface: const Size(4000, 600),
                textScaler: TextScaler.linear(scale),
              );
              final textSize = tester.getSize(find.byKey(_boxKey));

              if ((rendered - fontSize * scale).abs() > 1e-9 ||
                  exceeded ||
                  size != textSize) {
                failures.add('$row: rendered $rendered, exceeded $exceeded, '
                    'size $size, Text $textSize');
              }
            }
          }
        }
        if (failures.isNotEmpty) {
          fail('${failures.length} of $rows rows differ, for example:\n'
              '${failures.take(3).join('\n')}');
        }
      });
    }
  });
}
