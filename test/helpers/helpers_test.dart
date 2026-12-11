import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'intrinsics.dart';
import 'pump.dart';
import 'scalers.dart';
import 'text_painter_counter.dart';

void main() {
  group('NonlinearScaler', () {
    test('doubles sizes up to 14 and compresses larger ones', () {
      const scaler = NonlinearScaler();
      expect(scaler.scale(10), 20);
      expect(scaler.scale(14), 28);
      expect(scaler.scale(20), closeTo(35.2, 1e-9));
    });
  });

  group('Android14Scaler', () {
    const scaler = Android14Scaler();

    test('maps the published points exactly', () {
      final table = {
        8.0: 16.0,
        10.0: 20.0,
        12.0: 24.0,
        14.0: 26.0,
        18.0: 30.0,
        20.0: 34.0,
        24.0: 36.0,
        30.0: 38.0,
        100.0: 100.0,
      };
      table.forEach((sp, dp) => expect(scaler.scale(sp), dp, reason: '$sp'));
    });

    test('interpolates between points and extrapolates outside them', () {
      expect(scaler.scale(16), 28);
      expect(scaler.scale(4), 8);
      expect(scaler.scale(0), 0);
      expect(scaler.scale(200), 200);
    });
  });

  test('clampedScaler is linear at 150%', () {
    expect(clampedScaler.scale(20), 30);
  });

  group('effectiveFontSize', () {
    testWidgets('matches what a Text paints under a nonlinear scaler',
        (tester) async {
      await pumpAutoSize(
        tester,
        const Text('X', style: TextStyle(fontSize: 20)),
        textScaler: const NonlinearScaler(),
      );
      expect(
        effectiveFontSize(tester, find.byType(Text)),
        closeTo(35.2, 1e-9),
      );
    });
  });

  group('spanFontSizes', () {
    testWidgets('lists every span of a rich text in reading order',
        (tester) async {
      await pumpAutoSize(
        tester,
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'a', style: TextStyle(fontSize: 10)),
              TextSpan(text: 'b', style: TextStyle(fontSize: 30)),
            ],
          ),
        ),
        textScaler: const TextScaler.linear(2),
      );
      expect(spanFontSizes(tester, find.byType(Text)), [20, 60]);
    });
  });

  group('textBottom', () {
    testWidgets('reports the painted glyphs, not the clamped paragraph',
        (tester) async {
      await pumpAutoSize(
        tester,
        const Text('XX XX XX', style: TextStyle(fontSize: 10)),
        width: 25,
        height: 15,
      );
      expect(tester.getSize(find.byType(RichText)).height, 15);
      expect(textBottom(tester, find.byType(Text)), 30);
    });
  });

  group('TextPainterCounter', () {
    test('counts created and disposed painters', () {
      final counter = TextPainterCounter.start();
      final kept = TextPainter(textDirection: TextDirection.ltr);
      TextPainter(textDirection: TextDirection.ltr).dispose();

      expect(counter.created, 2);
      expect(counter.disposed, 1);
      expect(counter.undisposed, 1);

      kept.dispose();
      expect(counter.undisposed, 0);
    });

    test('ignores painters created before it started', () {
      final early = TextPainter(textDirection: TextDirection.ltr);
      final counter = TextPainterCounter.start();
      early.dispose();

      expect(counter.created, 0);
      expect(counter.disposed, 0);
    });
  });

  group('collectErrors', () {
    testWidgets('returns every reported error', (tester) async {
      final errors = await collectErrors(() async {
        FlutterError.reportError(FlutterErrorDetails(exception: 'first'));
        FlutterError.reportError(FlutterErrorDetails(exception: 'second'));
      });
      expect(errors.map((error) => error.exception), ['first', 'second']);
    });
  });

  group('collectErrorsCheckingIntrinsics', () {
    testWidgets('checks intrinsics only while the body runs', (tester) async {
      var checking = false;
      final errors = await collectErrorsCheckingIntrinsics(() async {
        checking = debugCheckIntrinsicSizes;
        FlutterError.reportError(FlutterErrorDetails(exception: 'reported'));
      });

      expect(checking, isTrue);
      expect(debugCheckIntrinsicSizes, isFalse);
      expect(summaries(errors), ['reported']);
    });

    testWidgets('turns the checks off when the body throws', (tester) async {
      await expectLater(
        collectErrorsCheckingIntrinsics(() async => throw StateError('body')),
        throwsStateError,
      );
      expect(debugCheckIntrinsicSizes, isFalse);
    });
  });

  group('realBaseline', () {
    testWidgets('reads the baselines of a laid-out Text', (tester) async {
      await pumpAutoSize(
        tester,
        const Text('X', style: TextStyle(fontSize: 20)),
      );
      final paragraph = tester.renderObject<RenderBox>(find.byType(RichText));

      // The test font has an ascent of 0.75 em.
      expect(realBaseline(paragraph, TextBaseline.alphabetic), 15);
      expect(RenderObject.debugCheckingIntrinsics, isFalse);
    });
  });

  group('markSubtreeDirty', () {
    testWidgets('marks the root and its descendants', (tester) async {
      await pumpAutoSize(tester, const Text('X'), width: 100);
      final root = tester.renderObject<RenderBox>(find.byType(SizedBox));
      final paragraph = tester.renderObject<RenderBox>(find.byType(RichText));

      markSubtreeDirty(root);

      expect(root.debugNeedsLayout, isTrue);
      expect(paragraph.debugNeedsLayout, isTrue);
      expect(paragraph.debugNeedsPaint, isTrue);
      await tester.pump();
      expect(paragraph.debugNeedsLayout, isFalse);
    });
  });
}
