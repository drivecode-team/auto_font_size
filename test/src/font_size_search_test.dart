import 'package:auto_size_text/src/font_size_search.dart';
import 'package:flutter_test/flutter_test.dart';

// The fits predicates below model text that fits up to a rendered font size,
// so the expected probes can be derived by hand from the binary search.

class _Search {
  _Search({
    this.styleFontSize = 20,
    this.userScale = 1,
    this.minFontSize = 12,
    this.maxFontSize = double.infinity,
    this.stepGranularity = 1,
    this.presetFontSizes,
  });

  final double styleFontSize;
  final double userScale;
  final double minFontSize;
  final double maxFontSize;
  final double stepGranularity;
  final List<double>? presetFontSizes;

  /// The scales passed to the fits predicate, in probe order.
  final scales = <double>[];

  /// The rendered font sizes the probes measured, in probe order.
  List<double> get probedSizes =>
      [for (final scale in scales) scale * styleFontSize];

  FontSizeFit run({required double fitsUpTo}) => runWith(
        (renderedFontSize) => renderedFontSize <= fitsUpTo + 1e-9,
      );

  FontSizeFit runWith(bool Function(double renderedFontSize) fitsAt) {
    scales.clear();
    return searchFontSize(
      styleFontSize: styleFontSize,
      userScale: userScale,
      minFontSize: minFontSize,
      maxFontSize: maxFontSize,
      stepGranularity: stepGranularity,
      presetFontSizes: presetFontSizes,
      fits: (scale) {
        scales.add(scale);
        return fitsAt(scale * styleFontSize);
      },
    );
  }
}

Matcher _closeToAll(List<double> expected) => pairwiseCompare<double, double>(
      expected,
      (expected, actual) => (expected - actual).abs() < 1e-9,
      'within 1e-9 of',
    );

void _expectFit(FontSizeFit fit, double fontSize, {required bool textFits}) {
  expect(fit.fontSize, closeTo(fontSize, 1e-9));
  expect(fit.textFits, textFits);
}

int _floorLog2(int n) => n.bitLength - 1;

void main() {
  group('searchFontSize on the step grid', () {
    group('early exit', () {
      test('probes only the style size when the text fits at it', () {
        final search = _Search();

        final fit = search.run(fitsUpTo: 100);

        _expectFit(fit, 20, textFits: true);
        expect(search.scales, _closeToAll([1]));
      });

      test('probes the style size clamped down to maxFontSize first', () {
        final search = _Search(styleFontSize: 30, maxFontSize: 20);

        final fit = search.run(fitsUpTo: 100);

        _expectFit(fit, 20, textFits: true);
        expect(search.scales, _closeToAll([20 / 30]));
      });

      test('probes the style size clamped up to minFontSize first', () {
        final search = _Search(styleFontSize: 8);

        final fit = search.run(fitsUpTo: 100);

        _expectFit(fit, 12, textFits: true);
        expect(search.scales, _closeToAll([1.5]));
      });

      test('returns an off-grid style size as is', () {
        final search = _Search(styleFontSize: 14.3);

        final fit = search.run(fitsUpTo: 100);

        _expectFit(fit, 14.3, textFits: true);
        expect(search.scales, hasLength(1));
      });
    });

    group('probe order', () {
      test(
          'style 20, min 12, fits up to 15: probes 20, then mid 16 of [12, 20], '
          'mid 13 of [12, 15], 14 and 15, and the last probe fits', () {
        final search = _Search();

        final fit = search.run(fitsUpTo: 15);

        _expectFit(fit, 15, textFits: true);
        expect(search.probedSizes, _closeToAll([20, 16, 13, 14, 15]));
      });

      test(
          'style 20, min 12, fits up to 14: the last probe (15) fails, so the '
          'result is the probe before it and textFits stays true', () {
        final search = _Search();

        final fit = search.run(fitsUpTo: 14);

        _expectFit(fit, 14, textFits: true);
        expect(search.probedSizes, _closeToAll([20, 16, 13, 14, 15]));
      });

      test(
          'style 14, min 12, fits up to 13: probes the failed style size 14 '
          'a second time, because the grid range [12, 14] includes it', () {
        final search = _Search(styleFontSize: 14);

        final fit = search.run(fitsUpTo: 13);

        _expectFit(fit, 13, textFits: true);
        expect(search.probedSizes, _closeToAll([14, 13, 14]));
      });

      test(
          'style 14.3 off the grid, fits up to 14.2: the range is rounded up '
          'to 15, so 15 is probed above the style size', () {
        final search = _Search(styleFontSize: 14.3);

        final fit = search.run(fitsUpTo: 14.2);

        _expectFit(fit, 14, textFits: true);
        expect(search.probedSizes, _closeToAll([14.3, 13, 14, 15]));
      });

      test(
          'style 20, max 16, fits up to 14: the range ends at the clamped '
          'size, so probes 16, then mid 14 of [12, 16], then 15', () {
        final search = _Search(maxFontSize: 16);

        final fit = search.run(fitsUpTo: 14);

        _expectFit(fit, 14, textFits: true);
        expect(search.probedSizes, _closeToAll([16, 14, 15]));
      });
    });

    group('nothing fits', () {
      test(
          'style 20, min 12: probes 20, 16, 13 and 12 and returns 12 with '
          'textFits false', () {
        final search = _Search();

        final fit = search.run(fitsUpTo: 0);

        _expectFit(fit, 12, textFits: false);
        expect(search.probedSizes, _closeToAll([20, 16, 13, 12]));
      });

      test('only minFontSize fitting gives the same probes with textFits true',
          () {
        final search = _Search();

        final fit = search.run(fitsUpTo: 12);

        _expectFit(fit, 12, textFits: true);
        expect(search.probedSizes, _closeToAll([20, 16, 13, 12]));
      });

      test(
          'style equal to minFontSize: probes the same size twice and returns '
          'it with textFits false', () {
        final search = _Search(styleFontSize: 12);

        final fit = search.run(fitsUpTo: 0);

        _expectFit(fit, 12, textFits: false);
        expect(search.probedSizes, _closeToAll([12, 12]));
      });

      test('an off-grid minFontSize is rounded down to the grid', () {
        final search = _Search(minFontSize: 12.5);

        final fit = search.run(fitsUpTo: 0);

        _expectFit(fit, 12, textFits: false);
        expect(search.probedSizes.last, closeTo(12, 1e-9));
      });
    });

    group('probe count', () {
      // With n grid candidates in [min, style] and nothing fitting, the search
      // halves [left, mid - 1] each time: f(n) = 1 + f((n - 1) ~/ 2), which is
      // floor(log2(n + 1)), plus the style probe.
      const expectedProbesWhenNothingFits = {
        12: 2,
        13: 2,
        14: 3,
        15: 3,
        18: 4,
        19: 4,
        20: 4,
        26: 5,
        27: 5,
        100: 7,
      };

      for (final MapEntry(key: styleFontSize, value: probes)
          in expectedProbesWhenNothingFits.entries) {
        test('style $styleFontSize, min 12, nothing fits: $probes probes', () {
          final search = _Search(styleFontSize: styleFontSize.toDouble());

          search.run(fitsUpTo: 0);

          expect(search.scales, hasLength(probes));
        });
      }

      test(
          'every fit limit finds the largest fitting grid size within '
          'floor(log2(n)) + 2 probes', () {
        for (var styleFontSize = 12; styleFontSize <= 40; styleFontSize++) {
          final candidates = styleFontSize - 12 + 1;
          final maxProbes = _floorLog2(candidates) + 2;
          for (var limit = 0.0; limit <= 45; limit += 0.25) {
            final search = _Search(styleFontSize: styleFontSize.toDouble());

            final fit = search.run(fitsUpTo: limit);

            final reason = 'style $styleFontSize, fits up to $limit';
            if (limit >= styleFontSize) {
              _expectFit(fit, styleFontSize.toDouble(), textFits: true);
              expect(search.scales, hasLength(1), reason: reason);
            } else if (limit >= 12) {
              expect(fit.fontSize, closeTo(limit.floorToDouble(), 1e-9),
                  reason: reason);
              expect(fit.textFits, isTrue, reason: reason);
            } else {
              expect(fit.fontSize, closeTo(12, 1e-9), reason: reason);
              expect(fit.textFits, isFalse, reason: reason);
            }
            expect(search.scales.length, lessThanOrEqualTo(maxProbes),
                reason: reason);
            expect(
              search.probedSizes.skip(1),
              everyElement(greaterThan(12 - 1e-9)),
              reason: reason,
            );
          }
        }
      });
    });

    group('step granularity', () {
      test(
          'step 0.5, style 14, fits up to 13.2: searches indices [24, 28], '
          'probing 14, 13 and 13.5', () {
        final search = _Search(styleFontSize: 14, stepGranularity: 0.5);

        final fit = search.run(fitsUpTo: 13.2);

        _expectFit(fit, 13, textFits: true);
        expect(search.probedSizes, _closeToAll([14, 13, 13.5]));
      });

      test(
          'step 0.1, style 14, fits up to 13.25: searches indices [120, 140], '
          'probing 14, 13.0, 13.5, 13.2 and 13.3', () {
        final search = _Search(styleFontSize: 14, stepGranularity: 0.1);

        final fit = search.run(fitsUpTo: 13.25);

        _expectFit(fit, 13.2, textFits: true);
        expect(search.probedSizes, _closeToAll([14, 13, 13.5, 13.2, 13.3]));
      });

      test('step 0.1, nothing fits: returns minFontSize with textFits false',
          () {
        final search = _Search(styleFontSize: 14, stepGranularity: 0.1);

        final fit = search.run(fitsUpTo: 0);

        _expectFit(fit, 12, textFits: false);
        expect(search.probedSizes.last, closeTo(12, 1e-9));
      });
    });

    group('a fractional step that does not divide exactly', () {
      test(
          'min 0.3, step 0.1, nothing fits: returns 0.3, not the grid size '
          'below it', () {
        // https://github.com/simc/auto_size_text/issues/145
        final search = _Search(
          styleFontSize: 1,
          minFontSize: 0.3,
          stepGranularity: 0.1,
        );

        final fit = search.run(fitsUpTo: 0);

        _expectFit(fit, 0.3, textFits: false);
        expect(search.probedSizes.last, closeTo(0.3, 1e-9));
      });

      test(
          'style 2.1, min 0, step 0.3, fits up to 0.95: searches indices '
          '[0, 7], probing 2.1, 0.9, 1.5 and 1.2', () {
        // https://github.com/simc/auto_size_text/issues/145
        final search = _Search(
          styleFontSize: 2.1,
          minFontSize: 0,
          stepGranularity: 0.3,
        );

        final fit = search.run(fitsUpTo: 0.95);

        _expectFit(fit, 0.9, textFits: true);
        expect(search.probedSizes, _closeToAll([2.1, 0.9, 1.5, 1.2]));
      });
    });

    group('maxFontSize infinity', () {
      test('probes the unclamped style size first', () {
        final search = _Search(styleFontSize: 30);

        final fit = search.run(fitsUpTo: 1000);

        _expectFit(fit, 30, textFits: true);
        expect(search.scales, _closeToAll([1]));
      });

      test(
          'style 30, fits up to 20: searches [12, 30], probing 30, 21, 16, '
          '18, 19 and 20', () {
        final search = _Search(styleFontSize: 30);

        final fit = search.run(fitsUpTo: 20);

        _expectFit(fit, 20, textFits: true);
        expect(search.probedSizes, _closeToAll([30, 21, 16, 18, 19, 20]));
      });
    });

    group('user scale', () {
      test('scales the style size probe and the early exit result', () {
        final search = _Search(userScale: 1.5);

        final fit = search.run(fitsUpTo: 100);

        _expectFit(fit, 30, textFits: true);
        expect(search.scales, _closeToAll([1.5]));
      });

      test(
          'user scale 2, style 20, fits up to 30 rendered: searches the '
          'unscaled grid [12, 20] and passes scales 2.0, 1.6, 1.3, 1.4, 1.5',
          () {
        final search = _Search(userScale: 2);

        final fit = search.run(fitsUpTo: 30);

        _expectFit(fit, 30, textFits: true);
        expect(search.scales, _closeToAll([2, 1.6, 1.3, 1.4, 1.5]));
      });

      test('nothing fits: returns minFontSize times the user scale', () {
        final search = _Search(userScale: 1.3);

        final fit = search.run(fitsUpTo: 0);

        _expectFit(fit, 12 * 1.3, textFits: false);
      });

      test('results are multiples of the step times the user scale', () {
        final search = _Search(userScale: 1.3);

        final fit = search.run(fitsUpTo: 19);

        _expectFit(fit, 14 * 1.3, textFits: true);
        expect(search.probedSizes, _closeToAll([26, 20.8, 16.9, 18.2, 19.5]));
      });
    });
  });

  group('searchFontSize with presets', () {
    const presets = [40.0, 30.0, 20.0, 10.0];

    test(
        'skips the style size probe and searches the reversed presets: '
        'probes 20 (index 1 of [10, 20, 30, 40]), then 30', () {
      final search = _Search(styleFontSize: 14, presetFontSizes: presets);

      final fit = search.run(fitsUpTo: 25);

      _expectFit(fit, 20, textFits: true);
      expect(search.probedSizes, _closeToAll([20, 30]));
      expect(search.scales, _closeToAll([20 / 14, 30 / 14]));
    });

    test('everything fits: probes 20, 30, 40 and returns the largest preset',
        () {
      final search = _Search(styleFontSize: 14, presetFontSizes: presets);

      final fit = search.run(fitsUpTo: 100);

      _expectFit(fit, 40, textFits: true);
      expect(search.probedSizes, _closeToAll([20, 30, 40]));
    });

    test(
        'nothing fits: probes 20 and 10 and returns the smallest preset with '
        'textFits false', () {
      final search = _Search(styleFontSize: 14, presetFontSizes: presets);

      final fit = search.run(fitsUpTo: 5);

      _expectFit(fit, 10, textFits: false);
      expect(search.probedSizes, _closeToAll([20, 10]));
    });

    test('ignores minFontSize and maxFontSize', () {
      final search = _Search(
        styleFontSize: 14,
        minFontSize: 15,
        maxFontSize: 25,
        presetFontSizes: presets,
      );

      _expectFit(search.run(fitsUpTo: 100), 40, textFits: true);
      _expectFit(search.run(fitsUpTo: 5), 10, textFits: false);
    });

    test('multiplies the chosen preset and the probes by the user scale', () {
      final search = _Search(
        styleFontSize: 14,
        userScale: 2,
        presetFontSizes: presets,
      );

      final fit = search.run(fitsUpTo: 50);

      _expectFit(fit, 40, textFits: true);
      expect(search.probedSizes, _closeToAll([40, 60]));
    });

    test('a single preset is probed once whether or not it fits', () {
      final search = _Search(styleFontSize: 14, presetFontSizes: [16]);

      _expectFit(search.run(fitsUpTo: 20), 16, textFits: true);
      expect(search.scales, hasLength(1));
      _expectFit(search.run(fitsUpTo: 10), 16, textFits: false);
      expect(search.scales, hasLength(1));
    });

    test('does not mutate the presets list', () {
      final given = [40.0, 30.0, 20.0, 10.0];
      _Search(styleFontSize: 14, presetFontSizes: given).run(fitsUpTo: 25);

      expect(given, [40.0, 30.0, 20.0, 10.0]);
    });

    test(
        'ascending presets, against the documented order, search the wrong '
        'way: fits up to 25 probes 30, then 40, and returns 40 not fitting',
        () {
      final search = _Search(
        styleFontSize: 14,
        presetFontSizes: [10, 20, 30, 40],
      );

      final fit = search.run(fitsUpTo: 25);

      _expectFit(fit, 40, textFits: false);
      expect(search.probedSizes, _closeToAll([30, 40]));
    });

    test(
        'every fit limit finds the largest fitting preset within '
        'floor(log2(n)) + 1 probes', () {
      const presets = [60.0, 48.0, 36.0, 24.0, 18.0, 12.0, 8.0];
      final maxProbes = _floorLog2(presets.length) + 1;
      for (var limit = 0.0; limit <= 70; limit += 0.5) {
        final search = _Search(styleFontSize: 14, presetFontSizes: presets);

        final fit = search.run(fitsUpTo: limit);

        final reason = 'fits up to $limit';
        final fitting = presets.where((preset) => preset <= limit);
        if (fitting.isEmpty) {
          expect(fit.fontSize, 8, reason: reason);
          expect(fit.textFits, isFalse, reason: reason);
        } else {
          expect(fit.fontSize, fitting.first, reason: reason);
          expect(fit.textFits, isTrue, reason: reason);
        }
        expect(search.scales.length, lessThanOrEqualTo(maxProbes),
            reason: reason);
      }
    });
  });
}
