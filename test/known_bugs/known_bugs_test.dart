import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';
import '../helpers/scalers.dart';
import '../helpers/text_painter_counter.dart';

// Each test pins a known bug of auto_size_text 3.0.0 as it behaves today. The
// fix for that bug turns its test red on purpose: replace it then with a
// regression test that asserts the correct behaviour.

const _intrinsicsError =
    'LayoutBuilder does not support returning intrinsic dimensions.';

void main() {
  group('intrinsic parents (simc/auto_size_text#77)', () {
    testWidgets('IntrinsicHeight around a Row throws', (tester) async {
      final errors = await collectErrors(() async {
        await pumpAutoSize(
          tester,
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(child: AutoSizeText('Hello row', maxLines: 1)),
              ],
            ),
          ),
          width: 300,
        );
      });

      expect(errors, isNotEmpty);
      expect(errors.first.exceptionAsString(), contains(_intrinsicsError));
    });

    testWidgets('IntrinsicWidth under a loose width throws', (tester) async {
      final errors = await collectErrors(() async {
        await pumpAutoSize(
          tester,
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 100),
            child: IntrinsicWidth(child: AutoSizeText('Hello', maxLines: 1)),
          ),
        );
      });

      expect(errors, isNotEmpty);
      expect(errors.first.exceptionAsString(), contains(_intrinsicsError));
    });

    testWidgets('dry layout throws', (tester) async {
      await pumpAutoSize(tester, AutoSizeText('Hello'), width: 100);
      final box = tester.renderObject<RenderBox>(find.byType(AutoSizeText));

      expect(
        () => box.getDryLayout(BoxConstraints(maxWidth: 100)),
        throwsA(
          isA<FlutterError>().having(
            (error) => error.message,
            'message',
            contains('does not support dry layout'),
          ),
        ),
      );
    });
  });

  group('TextPainters are never disposed (simc/auto_size_text#150)', () {
    testWidgets('a removed AutoSizeText leaves its painters undisposed',
        (tester) async {
      final counter = TextPainterCounter.start();
      await pumpAutoSize(
        tester,
        AutoSizeText(
          'XXXXXXXXXX',
          style: TextStyle(fontSize: 30),
          maxLines: 1,
        ),
        width: 200,
      );
      await tester.pumpWidget(const SizedBox());

      // Only the painter owned by the rendered paragraph is disposed; every
      // painter created to measure a candidate size stays alive.
      expect(counter.created, greaterThan(2));
      expect(counter.disposed, 1);
      expect(counter.undisposed, counter.created - 1);
    });

    testWidgets('a removed Text disposes its painter', (tester) async {
      final counter = TextPainterCounter.start();
      await pumpAutoSize(
        tester,
        const Text('XXXXXXXXXX', style: TextStyle(fontSize: 30), maxLines: 1),
        width: 200,
      );
      await tester.pumpWidget(const SizedBox());

      expect(counter.created, 1);
      expect(counter.undisposed, 0);
    });
  });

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
