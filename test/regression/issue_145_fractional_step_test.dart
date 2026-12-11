import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

const _text = 'XXXX';

/// The limits of one fitting, in logical pixels.
typedef _Limits = ({
  double minFontSize,
  double maxFontSize,
  double stepGranularity,
  double styleFontSize,
  double width,
});

/// A fitting on a fractional step grid, its counterpart scaled by `factor`
/// onto a whole-number grid, and the size the fractional one must render.
typedef _Case = ({
  String name,
  _Limits fractional,
  _Limits scaled,
  double factor,
  double fontSize,
});

Widget _autoSizeText(_Limits limits, {required bool rich}) {
  final style = TextStyle(fontSize: limits.styleFontSize);
  return rich
      ? AutoSizeText.rich(
          const TextSpan(text: _text),
          style: style,
          maxLines: 1,
          minFontSize: limits.minFontSize,
          maxFontSize: limits.maxFontSize,
          stepGranularity: limits.stepGranularity,
        )
      : AutoSizeText(
          _text,
          style: style,
          maxLines: 1,
          minFontSize: limits.minFontSize,
          maxFontSize: limits.maxFontSize,
          stepGranularity: limits.stepGranularity,
        );
}

Object? _assertionMessage(WidgetTester tester) {
  final exception = tester.takeException();
  expect(exception, isAssertionError);
  return (exception as AssertionError).message;
}

void main() {
  // The test font draws `XXXX` 4 em wide, so it fits a box of width w up to
  // w / 4. Every width sits half a step away from a grid size, so float noise
  // in the measurement cannot move the result.
  //
  // In doubles 0.3 / 0.1 is 2.9999999999999996, 0.7 / 0.1 is
  // 6.999999999999999 and 0.6 / 0.2 is 2.9999999999999996, so 3.0.0 rejects
  // these valid multiples, and its search floors 0.3 down to the grid size
  // 0.2. 1.1 / 0.1, 12.3 / 0.1, 0.5 / 0.25 and 17.3 / 0.1 divide exactly and
  // pin that the change does not break them.
  const cases = <_Case>[
    (
      name: 'minFontSize 0.3, step 0.1, room for 0.6',
      fractional: (
        minFontSize: 0.3,
        maxFontSize: double.infinity,
        stepGranularity: 0.1,
        styleFontSize: 1,
        width: 2.6,
      ),
      scaled: (
        minFontSize: 3,
        maxFontSize: double.infinity,
        stepGranularity: 1,
        styleFontSize: 10,
        width: 26,
      ),
      factor: 10,
      fontSize: 0.6,
    ),
    (
      name: 'minFontSize 0.3, step 0.1, no room even for 0.3',
      fractional: (
        minFontSize: 0.3,
        maxFontSize: double.infinity,
        stepGranularity: 0.1,
        styleFontSize: 1,
        width: 1,
      ),
      scaled: (
        minFontSize: 3,
        maxFontSize: double.infinity,
        stepGranularity: 1,
        styleFontSize: 10,
        width: 10,
      ),
      factor: 10,
      fontSize: 0.3,
    ),
    (
      name: 'maxFontSize 0.7, step 0.1, room to spare',
      fractional: (
        minFontSize: 0.2,
        maxFontSize: 0.7,
        stepGranularity: 0.1,
        styleFontSize: 14,
        width: 100,
      ),
      scaled: (
        minFontSize: 2,
        maxFontSize: 7,
        stepGranularity: 1,
        styleFontSize: 140,
        width: 400,
      ),
      factor: 10,
      fontSize: 0.7,
    ),
    (
      name: 'maxFontSize 0.7, step 0.1, room for 0.5',
      fractional: (
        minFontSize: 0.2,
        maxFontSize: 0.7,
        stepGranularity: 0.1,
        styleFontSize: 14,
        width: 2.2,
      ),
      scaled: (
        minFontSize: 2,
        maxFontSize: 7,
        stepGranularity: 1,
        styleFontSize: 140,
        width: 22,
      ),
      factor: 10,
      fontSize: 0.5,
    ),
    (
      name: 'minFontSize 0.6, step 0.2, room for 0.8',
      fractional: (
        minFontSize: 0.6,
        maxFontSize: double.infinity,
        stepGranularity: 0.2,
        styleFontSize: 2,
        width: 3.6,
      ),
      scaled: (
        minFontSize: 3,
        maxFontSize: double.infinity,
        stepGranularity: 1,
        styleFontSize: 10,
        width: 18,
      ),
      factor: 5,
      fontSize: 0.8,
    ),
    (
      name: 'maxFontSize 1.1, step 0.1, room for 0.8',
      fractional: (
        minFontSize: 0.5,
        maxFontSize: 1.1,
        stepGranularity: 0.1,
        styleFontSize: 14,
        width: 3.4,
      ),
      scaled: (
        minFontSize: 5,
        maxFontSize: 11,
        stepGranularity: 1,
        styleFontSize: 140,
        width: 34,
      ),
      factor: 10,
      fontSize: 0.8,
    ),
    (
      name: 'minFontSize 12.3, step 0.1, room for 15',
      fractional: (
        minFontSize: 12.3,
        maxFontSize: double.infinity,
        stepGranularity: 0.1,
        styleFontSize: 20,
        width: 60.2,
      ),
      scaled: (
        minFontSize: 123,
        maxFontSize: double.infinity,
        stepGranularity: 1,
        styleFontSize: 200,
        width: 602,
      ),
      factor: 10,
      fontSize: 15,
    ),
    (
      name: 'minFontSize 0.5, step 0.25, room for 1',
      fractional: (
        minFontSize: 0.5,
        maxFontSize: double.infinity,
        stepGranularity: 0.25,
        styleFontSize: 2,
        width: 4.5,
      ),
      scaled: (
        minFontSize: 2,
        maxFontSize: double.infinity,
        stepGranularity: 1,
        styleFontSize: 8,
        width: 18,
      ),
      factor: 4,
      fontSize: 1,
    ),
    (
      name: 'minFontSize 17.3, step 0.1, room for 20',
      fractional: (
        minFontSize: 17.3,
        maxFontSize: double.infinity,
        stepGranularity: 0.1,
        styleFontSize: 30,
        width: 80.2,
      ),
      scaled: (
        minFontSize: 173,
        maxFontSize: double.infinity,
        stepGranularity: 1,
        styleFontSize: 300,
        width: 802,
      ),
      factor: 10,
      fontSize: 20,
    ),
  ];

  group('a size on a fractional step grid', () {
    for (final rich in [false, true]) {
      final kind = rich ? '.rich' : 'plain';

      for (final (:name, :fractional, :scaled, :factor, :fontSize) in cases) {
        testWidgets(
            '$name is accepted and fitted like the whole-number grid '
            '($kind)', (tester) async {
          // https://github.com/simc/auto_size_text/issues/145
          tester.view.physicalSize = const Size(1000, 600);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pumpAutoSize(
            tester,
            _autoSizeText(scaled, rich: rich),
            width: scaled.width,
          );
          expect(tester.takeException(), isNull);
          final scaledFontSize = effectiveFontSize(tester);
          expect(scaledFontSize, closeTo(fontSize * factor, 1e-9));

          await pumpAutoSize(
            tester,
            _autoSizeText(fractional, rich: rich),
            width: fractional.width,
          );
          expect(tester.takeException(), isNull);
          expect(effectiveFontSize(tester), closeTo(fontSize, 1e-9));
          expect(
            effectiveFontSize(tester),
            closeTo(scaledFontSize / factor, 1e-9),
          );
          expect(
            paragraphOf(tester).didExceedMaxLines,
            fractional.width < 4 * fractional.minFontSize,
          );
        });
      }
    }

    testWidgets(
        'minFontSize 0.3, step 0.1 is never undercut under a text '
        'scale of 2', (tester) async {
      // https://github.com/simc/auto_size_text/issues/145
      await pumpAutoSize(
        tester,
        AutoSizeText(
          _text,
          style: const TextStyle(fontSize: 1),
          maxLines: 1,
          minFontSize: 0.3,
          stepGranularity: 0.1,
        ),
        width: 1,
        textScaler: const TextScaler.linear(2),
      );

      expect(tester.takeException(), isNull);
      expect(effectiveFontSize(tester), closeTo(0.6, 1e-9));
    });

    testWidgets('minFontSize 0.3, step 0.1 bounds the min intrinsic width',
        (tester) async {
      // https://github.com/simc/auto_size_text/issues/145
      await pumpAutoSize(
        tester,
        AutoSizeText(
          _text,
          style: const TextStyle(fontSize: 1),
          maxLines: 1,
          minFontSize: 0.3,
          stepGranularity: 0.1,
        ),
      );

      expect(tester.takeException(), isNull);
      final box = tester.renderObject<RenderBox>(find.byType(AutoSizeText));
      // The engine rounds text widths to multiples of 1/16384 px.
      expect(
        box.getMinIntrinsicWidth(double.infinity),
        closeTo(4 * 0.3, 1e-3),
      );
    });
  });

  group('a size off the step grid still asserts', () {
    testWidgets('minFontSize 17.3 with step 1', (tester) async {
      // https://github.com/simc/auto_size_text/issues/145
      await pumpAutoSize(tester, AutoSizeText(_text, minFontSize: 17.3));
      expect(
        _assertionMessage(tester),
        'MinFontSize must be a multiple of stepGranularity.',
      );
    });

    testWidgets('maxFontSize 20.5 with step 1', (tester) async {
      // https://github.com/simc/auto_size_text/issues/145
      await pumpAutoSize(tester, AutoSizeText(_text, maxFontSize: 20.5));
      expect(
        _assertionMessage(tester),
        'MaxFontSize must be a multiple of stepGranularity.',
      );
    });

    testWidgets('minFontSize 0.35 with step 0.1', (tester) async {
      // https://github.com/simc/auto_size_text/issues/145
      await pumpAutoSize(
        tester,
        AutoSizeText(_text, minFontSize: 0.35, stepGranularity: 0.1),
      );
      expect(
        _assertionMessage(tester),
        'MinFontSize must be a multiple of stepGranularity.',
      );
    });

    testWidgets('maxFontSize 12.05 with step 0.1', (tester) async {
      // https://github.com/simc/auto_size_text/issues/145
      await pumpAutoSize(
        tester,
        AutoSizeText(
          _text,
          minFontSize: 1,
          maxFontSize: 12.05,
          stepGranularity: 0.1,
        ),
      );
      expect(
        _assertionMessage(tester),
        'MaxFontSize must be a multiple of stepGranularity.',
      );
    });
  });

  group('with presetFontSizes', () {
    for (final rich in [false, true]) {
      final kind = rich ? '.rich' : 'plain';

      testWidgets('the step grid is not checked ($kind)', (tester) async {
        // https://github.com/simc/auto_size_text/issues/145
        const style = TextStyle(fontSize: 1);
        const presets = [0.7, 0.3];
        await pumpAutoSize(
          tester,
          rich
              ? AutoSizeText.rich(
                  const TextSpan(text: _text),
                  style: style,
                  maxLines: 1,
                  minFontSize: 17.3,
                  maxFontSize: 20.5,
                  stepGranularity: 0.1,
                  presetFontSizes: presets,
                )
              : AutoSizeText(
                  _text,
                  style: style,
                  maxLines: 1,
                  minFontSize: 17.3,
                  maxFontSize: 20.5,
                  stepGranularity: 0.1,
                  presetFontSizes: presets,
                ),
          width: 2,
        );

        expect(tester.takeException(), isNull);
        expect(effectiveFontSize(tester), closeTo(0.3, 1e-9));
      });
    }
  });
}
