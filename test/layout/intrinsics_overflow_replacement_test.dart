import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

const _text = 'Way too long to fit here';
const _boxKey = ValueKey('box');

Widget _row(Widget text) => SizedBox(
      width: 60,
      child: IntrinsicHeight(
        key: _boxKey,
        child: Row(
          children: [
            Expanded(child: text),
            Container(width: 10, color: Colors.red),
          ],
        ),
      ),
    );

const _scales = {'1.0': TextScaler.noScaling, '2.0': TextScaler.linear(2)};

void main() {
  // The replacement is built during layout, once the text is known not to
  // fit, so an intrinsic parent that asks first gets the size of the text at
  // its smallest size instead. This pins that documented limitation: the
  // replacement is shown, nothing throws, and it gets that height.
  group('AutoSizeText overflowReplacement inside IntrinsicHeight', () {
    _scales.forEach((scaleName, scaler) {
      testWidgets(
          'is shown at the height of the text at minFontSize, '
          'scale $scaleName', (tester) async {
        final errors = await collectErrors(() async {
          await pumpMaterial(
            tester,
            _row(
              AutoSizeText(
                _text,
                maxLines: 1,
                overflowReplacement: SizedBox(height: 50, child: Text('…')),
              ),
            ),
            textScaler: scaler,
          );
        });
        expect(summaries(errors), isEmpty);
        expect(find.text('…'), findsOneWidget);
        expect(find.text(_text), findsNothing);
        final height = tester.getSize(find.byKey(_boxKey)).height;

        await pumpMaterial(
          tester,
          _row(
            const Text(
              _text,
              maxLines: 1,
              style: TextStyle(fontSize: 12),
            ),
          ),
          textScaler: scaler,
        );

        expect(height, tester.getSize(find.byKey(_boxKey)).height);
      });
    });
  });
}
