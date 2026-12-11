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
}
