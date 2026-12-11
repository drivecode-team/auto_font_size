import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
