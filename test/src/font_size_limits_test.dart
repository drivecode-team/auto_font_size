import 'package:auto_size_text/src/font_size_limits.dart';
import 'package:flutter_test/flutter_test.dart';

const _stepTooFine =
    'StepGranularity must be greater than or equal to 0.1. It is not a '
    'good idea to resize the font with a higher accuracy.';
const _minNegative = 'MinFontSize must be greater than or equal to 0.';
const _maxNotPositive = 'MaxFontSize has to be greater than 0.';
const _minAboveMax = 'MinFontSize must be smaller or equal than maxFontSize.';
const _minOffGrid = 'MinFontSize must be a multiple of stepGranularity.';
const _maxOffGrid = 'MaxFontSize must be a multiple of stepGranularity.';
const _presetsEmpty = 'PresetFontSizes must not be empty.';

String? _error({
  double minFontSize = 12,
  double maxFontSize = double.infinity,
  double stepGranularity = 1,
  List<double>? presetFontSizes,
}) =>
    fontSizeLimitsError(
      minFontSize: minFontSize,
      maxFontSize: maxFontSize,
      stepGranularity: stepGranularity,
      presetFontSizes: presetFontSizes,
    );

void main() {
  group('fontSizeLimitsError', () {
    group('accepts', () {
      test('the defaults', () {
        expect(_error(), isNull);
      });

      test('a finite range on the step grid', () {
        expect(_error(minFontSize: 10, maxFontSize: 30), isNull);
        expect(
          _error(minFontSize: 2.5, maxFontSize: 7.5, stepGranularity: 0.5),
          isNull,
        );
        expect(
          _error(minFontSize: 0.5, maxFontSize: 2, stepGranularity: 0.25),
          isNull,
        );
      });

      test('minFontSize 0 and minFontSize equal to maxFontSize', () {
        expect(_error(minFontSize: 0), isNull);
        expect(_error(minFontSize: 20, maxFontSize: 20), isNull);
      });

      test('stepGranularity 0.1', () {
        expect(_error(minFontSize: 1, stepGranularity: 0.1), isNull);
      });

      test('multiples of a fractional step that do not divide exactly', () {
        // https://github.com/simc/auto_size_text/issues/145
        expect(_error(minFontSize: 0.3, stepGranularity: 0.1), isNull);
        expect(
          _error(minFontSize: 0.2, maxFontSize: 0.7, stepGranularity: 0.1),
          isNull,
        );
        expect(_error(minFontSize: 0.6, stepGranularity: 0.2), isNull);
        expect(
          _error(minFontSize: 0.3, maxFontSize: 2.1, stepGranularity: 0.3),
          isNull,
        );
      });
    });

    group('rejects', () {
      test('stepGranularity below 0.1', () {
        expect(_error(stepGranularity: 0.05), _stepTooFine);
      });

      test('a negative minFontSize', () {
        expect(_error(minFontSize: -1), _minNegative);
      });

      test('a maxFontSize of 0 or below', () {
        expect(_error(minFontSize: 0, maxFontSize: 0), _maxNotPositive);
        expect(_error(minFontSize: 0, maxFontSize: -10), _maxNotPositive);
      });

      test('minFontSize above maxFontSize', () {
        expect(_error(minFontSize: 20, maxFontSize: 10), _minAboveMax);
      });

      test('a minFontSize off the step grid', () {
        expect(_error(minFontSize: 17.3), _minOffGrid);
        expect(_error(minFontSize: 0.35, stepGranularity: 0.1), _minOffGrid);
      });

      test('a finite maxFontSize off the step grid', () {
        expect(_error(maxFontSize: 20.5), _maxOffGrid);
        expect(
          _error(minFontSize: 1, maxFontSize: 12.05, stepGranularity: 0.1),
          _maxOffGrid,
        );
      });

      test('NaN limits', () {
        expect(_error(stepGranularity: double.nan), _stepTooFine);
        expect(_error(minFontSize: double.nan), _minNegative);
        expect(_error(maxFontSize: double.nan), _maxNotPositive);
      });
    });

    test('reports the first broken rule', () {
      expect(
        _error(minFontSize: -0.5, maxFontSize: 0, stepGranularity: 0.05),
        _stepTooFine,
      );
      expect(_error(minFontSize: -0.5, maxFontSize: 0), _minNegative);
      expect(_error(minFontSize: 20.5, maxFontSize: 10), _minAboveMax);
      expect(_error(minFontSize: 10.5, maxFontSize: 20.5), _minOffGrid);
    });

    group('with presetFontSizes', () {
      test('ignores the other limits', () {
        expect(
          _error(
            minFontSize: -1,
            maxFontSize: 0,
            stepGranularity: 0.05,
            presetFontSizes: const [20, 10],
          ),
          isNull,
        );
      });

      test('rejects empty presets', () {
        expect(_error(presetFontSizes: const []), _presetsEmpty);
      });
    });
  });

  group('gridSteps', () {
    test('counts the steps in a size on the grid', () {
      expect(gridSteps(12, 1), 12);
      expect(gridSteps(13.5, 0.5), 27);
      expect(gridSteps(0, 0.1), 0);
    });

    test('rounds a quotient off a whole number by floating-point error', () {
      // https://github.com/simc/auto_size_text/issues/145
      expect(0.3 / 0.1, lessThan(3));
      expect(gridSteps(0.3, 0.1), 3);
      expect(0.7 / 0.1, lessThan(7));
      expect(gridSteps(0.7, 0.1), 7);
      expect(2.1 / 0.3, greaterThan(7));
      expect(gridSteps(2.1, 0.3), 7);
    });

    test('keeps a size off the grid off it', () {
      expect(gridSteps(17.3, 1), closeTo(17.3, 1e-12));
      expect(gridSteps(0.35, 0.1), closeTo(3.5, 1e-12));
      expect(gridSteps(12.05, 0.1), closeTo(120.5, 1e-12));
    });

    test('passes infinity and NaN through', () {
      expect(gridSteps(double.infinity, 1), double.infinity);
      expect(gridSteps(double.nan, 1), isNaN);
    });
  });
}
