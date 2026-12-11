import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/material_host.dart';
import '../helpers/pump.dart';
import '../helpers/scalers.dart';

// Each test pins a known bug of auto_size_text 3.0.0 as it behaves today. The
// fix for that bug turns its test red on purpose: replace it then with a
// regression test that asserts the correct behaviour.

void main() {
  group('nonlinear text scaling (simc/auto_size_text#140)', () {
    testWidgets('is collapsed to its nominal factor', (tester) async {
      await pumpAutoSize(
        tester,
        const Text('XXXX', style: TextStyle(fontSize: 20)),
        width: 1000,
        textScaler: const NonlinearScaler(),
      );
      expect(effectiveFontSize(tester, find.byType(Text)), closeTo(35.2, 1e-9));

      await pumpAutoSize(
        tester,
        AutoSizeText('XXXX', style: TextStyle(fontSize: 20)),
        width: 1000,
        textScaler: const NonlinearScaler(),
      );
      expect(effectiveFontSize(tester), 40);

      await pumpAutoSize(
        tester,
        AutoSizeText.rich(TextSpan(text: 'XXXX'),
            style: TextStyle(fontSize: 20)),
        width: 1000,
        textScaler: const NonlinearScaler(),
      );
      expect(effectiveFontSize(tester), 40);
    });
  });

  group('strutStyle', () {
    // Measured with the strut scaled to the candidate size, rendered by the
    // unnamed constructor with the strut at its full size.
    testWidgets('pushes the plain text out of its box', (tester) async {
      Widget build({required bool rich}) {
        const strut = StrutStyle(fontSize: 30, forceStrutHeight: true);
        return rich
            ? AutoSizeText.rich(
                TextSpan(text: 'Two words here'),
                style: TextStyle(fontSize: 30),
                strutStyle: strut,
                minFontSize: 1,
                maxLines: 2,
              )
            : AutoSizeText(
                'Two words here',
                style: TextStyle(fontSize: 30),
                strutStyle: strut,
                minFontSize: 1,
                maxLines: 2,
              );
      }

      await pumpAutoSize(tester, build(rich: false), width: 150, height: 40);
      expect(effectiveFontSize(tester), 16);
      expect(textBottom(tester), 56.5);

      await pumpAutoSize(tester, build(rich: true), width: 150, height: 40);
      expect(effectiveFontSize(tester), 16);
      expect(textBottom(tester), 32);
    });
  });

  group('WidgetSpan in .rich (simc/auto_size_text#61)', () {
    testWidgets('throws while measuring', (tester) async {
      final errors = await collectErrors(() async {
        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(
              children: [
                WidgetSpan(child: SizedBox(width: 10, height: 10)),
                TextSpan(text: ' badge'),
              ],
            ),
          ),
          width: 200,
        );
      });

      expect(errors, isNotEmpty);
      expect(errors.first.exceptionAsString(), contains('dimensions != null'));
    });
  });

  group('a shrinking label in a Chip of constrained width', () {
    // Chip asks for its label's dry layout at the whole chip width, then lays
    // the label out narrower with that height as the minimum. A Text label is
    // as tall at both widths. An AutoSizeText label fits a larger font size at
    // the wider width, so its box keeps that taller line. The second test
    // checks the workaround in the README and stays green after a fix.
    const label = 'ABCDEFGHIJ';
    Widget chip(Widget label) =>
        Center(child: SizedBox(width: 150, child: Chip(label: label)));

    Future<double> labelHeight(WidgetTester tester, Widget label) async {
      await pumpMaterial(tester, chip(label));
      return paragraphOf(tester, find.byType(Chip)).size.height;
    }

    testWidgets('keeps the height of the size fitted to the chip width',
        (tester) async {
      final height = await labelHeight(
        tester,
        AutoSizeText(
          label,
          style: TextStyle(fontSize: 14),
          minFontSize: 6,
          maxLines: 1,
        ),
      );
      expect(effectiveFontSize(tester), 11);

      final fittedToChipWidth = await labelHeight(
        tester,
        const Text(label, style: TextStyle(fontSize: 14), maxLines: 1),
      );
      final textAtChosenSize = await labelHeight(
        tester,
        const Text(label, style: TextStyle(fontSize: 11), maxLines: 1),
      );

      expect(
        height,
        fittedToChipWidth,
        reason: "Flutter's Chip takes the label height from a dry layout at "
            'the whole chip width. If Chip asks at the width the label gets, '
            'this turns red: flip it to expect the Text height.',
      );
      expect(height, greaterThan(textAtChosenSize));
    });

    testWidgets('with a fixed width is as tall as a Text label',
        (tester) async {
      final height = await labelHeight(
        tester,
        SizedBox(
          width: 100,
          child: AutoSizeText(
            label,
            style: TextStyle(fontSize: 14),
            minFontSize: 6,
            maxLines: 1,
          ),
        ),
      );
      final fontSize = effectiveFontSize(tester);
      expect(fontSize, lessThan(14));

      final textHeight = await labelHeight(
        tester,
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: TextStyle(fontSize: fontSize),
            maxLines: 1,
          ),
        ),
      );
      expect(height, textHeight);
    });
  });
}
