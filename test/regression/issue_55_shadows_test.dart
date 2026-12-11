import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

const _shadow = Shadow(color: Color(0xFF000000), offset: Offset(1, 1));

void main() {
  group('shadows', () {
    testWidgets('in the widget style reach the paragraph', (tester) async {
      // https://github.com/simc/auto_size_text/issues/55
      await pumpAutoSize(
        tester,
        AutoSizeText(
          'Shadowed',
          style: TextStyle(fontSize: 20, shadows: [_shadow]),
        ),
        width: 100,
      );

      expect(paragraphOf(tester).text.style!.shadows, [_shadow]);
    });

    testWidgets('in the widget style of .rich reach the paragraph',
        (tester) async {
      // https://github.com/simc/auto_size_text/issues/55
      await pumpAutoSize(
        tester,
        AutoSizeText.rich(
          TextSpan(text: 'Shadowed'),
          style: TextStyle(fontSize: 20, shadows: [_shadow]),
        ),
        width: 100,
      );

      expect(paragraphOf(tester).text.style!.shadows, [_shadow]);
    });

    testWidgets('in a span style of .rich reach the paragraph', (tester) async {
      // https://github.com/simc/auto_size_text/issues/55
      await pumpAutoSize(
        tester,
        AutoSizeText.rich(
          TextSpan(
            text: 'Shadowed',
            style: TextStyle(shadows: [_shadow]),
          ),
          style: TextStyle(fontSize: 20),
        ),
        width: 100,
      );
      final root = paragraphOf(tester).text as TextSpan;

      expect(root.children!.single.style!.shadows, [_shadow]);
    });
  });
}
