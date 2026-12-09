import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';
import '../helpers/scalers.dart';

// Glyph boxes are snapped to whole pixels, so a fitting text may report up to
// half a pixel more than its box.
const _snapTolerance = 0.5;

void main() {
  final scales = <String, TextScaler>{
    '1.0': TextScaler.noScaling,
    '1.3': const TextScaler.linear(1.3),
    '2.0': const TextScaler.linear(2),
    'nonlinear': const NonlinearScaler(),
  };

  group('a fixed-height box without a strut', () {
    for (final rich in [false, true]) {
      scales.forEach((scaleName, scaler) {
        testWidgets(
            'keeps the text inside the box '
            '(${rich ? 'rich' : 'plain'}, scale $scaleName)', (tester) async {
          // https://github.com/simc/auto_size_text/issues/65
          for (final width in [80.0, 150.0, 220.0]) {
            for (var height = 14.0; height <= 80; height += 6) {
              await pumpAutoSize(
                tester,
                rich
                    ? AutoSizeText.rich(
                        TextSpan(text: 'Two words here'),
                        style: TextStyle(fontSize: 30),
                        minFontSize: 1,
                        maxLines: 2,
                      )
                    : AutoSizeText(
                        'Two words here',
                        style: TextStyle(fontSize: 30),
                        minFontSize: 1,
                        maxLines: 2,
                      ),
                width: width,
                height: height,
                textScaler: scaler,
              );
              final box = '${width}x$height';

              expect(tester.takeException(), isNull, reason: box);
              expect(paragraphOf(tester).didExceedMaxLines, isFalse,
                  reason: box);
              expect(
                textBottom(tester),
                lessThanOrEqualTo(height + _snapTolerance),
                reason: box,
              );
            }
          }
        });
      });
    }
  });
}
