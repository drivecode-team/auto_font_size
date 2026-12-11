import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

/// The reporter's row: an icon and an Expanded AutoSizeText.
Widget _reporterRow({Widget? text}) => Row(
      children: [
        const Expanded(child: Icon(Icons.camera, color: Colors.black)),
        Expanded(
          flex: 6,
          child: Container(
            padding: const EdgeInsets.only(left: 10),
            child: text ??
                AutoSizeText(
                  'Product Image',
                  maxLines: 2,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  minFontSize: 12,
                  maxFontSize: double.infinity,
                ),
          ),
        ),
      ],
    );

Widget _titleRow(Widget text) => Row(
      children: [
        Expanded(child: text),
        const Text('X'),
      ],
    );

void main() {
  // simc/auto_size_text#28: "works on small devices, not on tablets". Above
  // 360 px the dialog gives its IntrinsicWidth loose constraints, which then
  // asks the Expanded AutoSizeText for its intrinsic width.
  group('AutoSizeText in an Expanded inside a Row', () {
    // At 360 px the dialog is too narrow for the title at its style size, and
    // its IntrinsicWidth gets tight constraints, so this already works; it
    // guards the case that made the bug look device-dependent.
    testWidgets('in an AlertDialog title shrinks to fit, screen width 360',
        (tester) async {
      final errors = await collectErrorsCheckingIntrinsics(() async {
        await pumpMaterial(
          tester,
          AlertDialog(
            title: _titleRow(AutoSizeText('Dialog title text', maxLines: 1)),
          ),
          surface: const Size(360, 800),
        );
      });

      expect(summaries(errors), isEmpty);
      expect(effectiveFontSize(tester), lessThan(24));
      expect(paragraphOf(tester).didExceedMaxLines, isFalse);
    });

    testWidgets(
        'in an AlertDialog title keeps the size of a Text, screen width 1024',
        (tester) async {
      final errors = await collectErrorsCheckingIntrinsics(() async {
        await pumpMaterial(
          tester,
          AlertDialog(
            title: _titleRow(AutoSizeText('Dialog title text', maxLines: 1)),
          ),
          surface: const Size(1024, 800),
        );
      });
      expect(summaries(errors), isEmpty);
      final fontSize = effectiveFontSize(tester);
      final titleSize = tester.getSize(find.byType(Row));

      await pumpMaterial(
        tester,
        AlertDialog(
          title: _titleRow(const Text('Dialog title text', maxLines: 1)),
        ),
        surface: const Size(1024, 800),
      );
      final textFontSize =
          effectiveFontSize(tester, find.text('Dialog title text'));

      expect(textFontSize, 24);
      expect(fontSize, textFontSize);
      expect(titleSize, tester.getSize(find.byType(Row)));
    });

    for (final width in [360.0, 1024.0]) {
      testWidgets(
          'of the reporter, in an AlertDialog content, keeps the '
          'size of a Text, screen width ${width.toInt()}', (tester) async {
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await pumpMaterial(
            tester,
            AlertDialog(content: _reporterRow()),
            surface: Size(width, 800),
          );
        });
        expect(summaries(errors), isEmpty);
        final fontSize = effectiveFontSize(tester);

        await pumpMaterial(
          tester,
          AlertDialog(
            content: _reporterRow(
              text: const Text(
                'Product Image',
                maxLines: 2,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          surface: Size(width, 800),
        );
        expect(fontSize, effectiveFontSize(tester, find.text('Product Image')));
      });

      // Without an intrinsic parent this never threw; guards the plain case.
      testWidgets(
          'of the reporter, on a page, keeps its style size, screen '
          'width ${width.toInt()}', (tester) async {
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await pumpMaterial(
            tester,
            _reporterRow(),
            surface: Size(width, 800),
          );
        });

        expect(summaries(errors), isEmpty);
        expect(effectiveFontSize(tester), 14);
      });
    }
  });
}
