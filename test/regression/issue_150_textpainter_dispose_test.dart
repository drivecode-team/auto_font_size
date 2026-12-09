import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';
import '../helpers/text_painter_counter.dart';

void main() {
  group('AutoSizeText disposes every TextPainter it creates', () {
    Future<void> expectBalanced(
        WidgetTester tester, Widget autoSizeText) async {
      final counter = TextPainterCounter.start();
      await pumpAutoSize(tester, autoSizeText, width: 200);

      // Only the painter of the rendered paragraph is still in use.
      expect(
        counter.undisposed,
        1,
        reason: '${counter.created} created, ${counter.disposed} disposed',
      );

      await tester.pumpWidget(const SizedBox());

      expect(counter.created, greaterThan(2));
      expect(counter.disposed, counter.created);
      expect(counter.undisposed, 0);
    }

    testWidgets('while searching for a size', (tester) async {
      // https://github.com/simc/auto_size_text/issues/150
      await expectBalanced(
        tester,
        AutoSizeText(
          'XXXXXXXXXX',
          style: TextStyle(fontSize: 30),
          maxLines: 1,
        ),
      );
    });

    testWidgets('with wrapWords false', (tester) async {
      // https://github.com/simc/auto_size_text/issues/150
      await expectBalanced(
        tester,
        AutoSizeText(
          'XXXXX XXXXX',
          style: TextStyle(fontSize: 30),
          wrapWords: false,
        ),
      );
    });

    testWidgets('for AutoSizeText.rich', (tester) async {
      // https://github.com/simc/auto_size_text/issues/150
      await expectBalanced(
        tester,
        AutoSizeText.rich(
          TextSpan(text: 'XXXXXXXXXX'),
          style: TextStyle(fontSize: 30),
          maxLines: 1,
        ),
      );
    });

    testWidgets('when measuring throws', (tester) async {
      // https://github.com/simc/auto_size_text/issues/150
      final counter = TextPainterCounter.start();
      // A WidgetSpan makes layout throw (simc/auto_size_text#61); the painter
      // has to be released all the same.
      await collectErrors(() async {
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
        await tester.pumpWidget(const SizedBox());
      });

      expect(counter.created, greaterThan(0));
      expect(counter.undisposed, 0);
    });
  });
}
