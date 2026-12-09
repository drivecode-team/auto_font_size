import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

// Without a bound to fit into, AutoSizeText must behave like Text: keep the
// style size and overflow the same way (simc/auto_size_text#136).

typedef _Parent = Widget Function(Widget text);

Future<double> _sizeIn(WidgetTester tester, _Parent parent, Widget text) async {
  await pumpAutoSize(tester, parent(text), width: 300, height: 300);
  expect(tester.takeException(), isNull);
  return effectiveFontSize(tester, find.byWidget(text));
}

void main() {
  final parents = <String, _Parent>{
    'Row without Expanded': (text) => Row(children: [text]),
    'horizontal ListView': (text) => ListView(
          scrollDirection: Axis.horizontal,
          children: [text],
        ),
    'Column': (text) => Column(children: [text]),
    'UnconstrainedBox': (text) => UnconstrainedBox(child: text),
  };

  group('an unbounded parent', () {
    parents.forEach((name, parent) {
      testWidgets('$name keeps the style size like Text', (tester) async {
        const style = TextStyle(fontSize: 14);
        final textSize = await _sizeIn(
            tester, parent, const Text('Short text', style: style));
        final plainSize = await _sizeIn(
          tester,
          parent,
          AutoSizeText('Short text', style: style),
        );
        final richSize = await _sizeIn(
          tester,
          parent,
          AutoSizeText.rich(TextSpan(text: 'Short text'), style: style),
        );

        expect(textSize, 14);
        expect(plainSize, textSize);
        expect(richSize, textSize);
      });
    });

    testWidgets('Column wraps long text at the width like Text',
        (tester) async {
      const text = 'A long text that has to wrap onto several lines';
      await pumpAutoSize(
        tester,
        Column(children: [AutoSizeText(text, style: TextStyle(fontSize: 14))]),
        width: 140,
      );
      final autoHeight = tester.getSize(find.byType(RichText)).height;

      await pumpAutoSize(
        tester,
        Column(children: [Text(text, style: TextStyle(fontSize: 14))]),
        width: 140,
      );
      final textHeight = tester.getSize(find.byType(RichText)).height;

      expect(autoHeight, textHeight);
      expect(autoHeight, greaterThan(14));
    });

    testWidgets('Row without Expanded overflows long text like Text',
        (tester) async {
      const text = 'Here is a very long text, which should be resized';
      final textErrors = await collectErrors(() async {
        await pumpAutoSize(
          tester,
          Row(children: [Text(text, maxLines: 1)]),
          width: 200,
        );
      });
      // A RenderFlex reports its overflow only once, so start from a new one.
      await tester.pumpWidget(const SizedBox());
      final autoErrors = await collectErrors(() async {
        await pumpAutoSize(
          tester,
          Row(children: [AutoSizeText(text, maxLines: 1)]),
          width: 200,
        );
      });

      expect(textErrors, hasLength(1));
      expect(autoErrors, hasLength(textErrors.length));
      expect(
        autoErrors.single.exceptionAsString(),
        textErrors.single.exceptionAsString(),
      );
      expect(effectiveFontSize(tester), 14);
    });
  });
}
