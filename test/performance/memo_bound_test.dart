import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/text_painter_counter.dart';

// AutoSizeText keeps what it measured for the widths it was laid out at, so
// that a width it saw before costs no measurement. What it keeps has to stay
// bounded under resize animations: at most 64 widths, after which it starts
// over.
//
// A text that fits at its style size is measured exactly once per width, so
// each new width adds one kept measurement and the painters created show
// which widths were kept. Painters the framework creates are subtracted by
// pumping the same widths with a Text in place of the AutoSizeText.

Widget _tree(Widget text, double width) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(width: width, height: 40, child: text),
      ),
    );

/// The painters the package creates when the text is laid out at each width
/// of every step in [steps], one frame per width.
Future<List<int>> _ownPainters(
  WidgetTester tester,
  List<List<double>> steps,
) async {
  Future<List<int>> count(bool control) async {
    final text = control
        ? const Text('XX', style: TextStyle(fontSize: 14), maxLines: 1)
        : AutoSizeText('XX', style: const TextStyle(fontSize: 14), maxLines: 1);
    final counter = TextPainterCounter.start();
    final counts = <int>[];
    for (final widths in steps) {
      counter.reset();
      for (final width in widths) {
        await tester.pumpWidget(_tree(text, width));
      }
      counts.add(counter.created);
    }
    counter.stop();
    await tester.pumpWidget(const SizedBox());
    return counts;
  }

  final control = await count(true);
  final total = await count(false);
  return [for (var i = 0; i < steps.length; i++) total[i] - control[i]];
}

List<double> _widths(int count) => [for (var i = 0; i < count; i++) 100.0 + i];

void main() {
  group('AutoSizeText under a width animation', () {
    testWidgets('measures each of 60 widths once', (tester) async {
      final widths = _widths(60);

      final painters = await _ownPainters(tester, [widths, widths]);

      expect(painters, [60, 0]);
    });

    testWidgets('keeps 64 widths and starts over at the 65th', (tester) async {
      final widths = _widths(65);

      final painters = await _ownPainters(tester, [
        widths.take(64).toList(),
        [widths.first],
        [widths.last],
        [widths.first],
      ]);

      expect(painters, [64, 0, 1, 1]);
    });
  });
}
