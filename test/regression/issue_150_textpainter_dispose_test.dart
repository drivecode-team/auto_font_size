import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';
import '../helpers/text_painter_counter.dart';

/// The painters counted while a tree is pumped and after it is unmounted.
typedef _Counts = ({int created, int alive, int leftAfterUnmount});

/// Pumps [body] with the intrinsic checks on and counts the painters.
///
/// The checks make the parents and the framework ask for every intrinsic
/// size, dry layout and dry baseline, so every measuring path runs.
Future<_Counts> _count(WidgetTester tester, Widget body) async {
  final counter = TextPainterCounter.start();
  final errors = await collectErrorsCheckingIntrinsics(() async {
    await pumpMaterial(tester, body);
  });
  expect(summaries(errors), isEmpty);
  final alive = counter.undisposed;
  await tester.pumpWidget(const SizedBox());
  counter.stop();
  return (
    created: counter.created,
    alive: alive,
    leftAfterUnmount: counter.undisposed,
  );
}

/// Expects the AutoSizeText version of [build] to keep exactly the painters
/// that the version with a plain Text in its place keeps.
///
/// Material parents create painters of their own, so only the difference to
/// the Text version belongs to the package.
Future<void> _expectBalancedAgainstText(
  WidgetTester tester,
  Widget Function(bool control) build,
) async {
  final autoSize = await _count(tester, build(false));
  final text = await _count(tester, build(true));

  expect(autoSize.created, greaterThan(text.created));
  expect(
    autoSize.alive,
    text.alive,
    reason: '${autoSize.created} created with AutoSizeText, '
        '${text.created} with Text',
  );
  expect(autoSize.leftAfterUnmount, text.leftAfterUnmount);
}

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

  group('AutoSizeText disposes every TextPainter it creates inside', () {
    testWidgets('a Chip', (tester) async {
      // https://github.com/simc/auto_size_text/issues/150
      await _expectBalancedAgainstText(
        tester,
        (control) => Center(
          child: Chip(
            label: control
                ? const Text('Chip label', maxLines: 1)
                : AutoSizeText('Chip label', maxLines: 1),
          ),
        ),
      );
    });

    testWidgets('a Chip with wrapWords false', (tester) async {
      // https://github.com/simc/auto_size_text/issues/150
      await _expectBalancedAgainstText(
        tester,
        (control) => Center(
          child: SizedBox(
            width: 160,
            child: Align(
              child: Chip(
                label: control
                    ? const Text('Long chip label words', maxLines: 2)
                    : AutoSizeText(
                        'Long chip label words',
                        maxLines: 2,
                        wrapWords: false,
                      ),
              ),
            ),
          ),
        ),
      );
    });

    testWidgets('an IntrinsicHeight row', (tester) async {
      // https://github.com/simc/auto_size_text/issues/150
      await _expectBalancedAgainstText(
        tester,
        (control) => SizedBox(
          width: 200,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: control
                      ? const Text('XXXX XXXX XXXX XXXX', maxLines: 2)
                      : AutoSizeText(
                          'XXXX XXXX XXXX XXXX',
                          style: const TextStyle(fontSize: 30),
                          maxLines: 2,
                        ),
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      );
    });

    testWidgets('a DataTable', (tester) async {
      // https://github.com/simc/auto_size_text/issues/150
      await _expectBalancedAgainstText(tester, (control) {
        Widget cell(String text) =>
            control ? Text(text, maxLines: 1) : AutoSizeText(text, maxLines: 1);
        return SingleChildScrollView(
          child: DataTable(
            columns: [
              DataColumn(label: cell('Name')),
              DataColumn(label: cell('Value')),
            ],
            rows: [
              for (var row = 0; row < 3; row++)
                DataRow(
                  cells: [
                    DataCell(cell('Row $row name')),
                    DataCell(cell('Row $row value')),
                  ],
                ),
            ],
          ),
        );
      });
    });
  });
}
