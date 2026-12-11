import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

const _barKey = ValueKey('bar');

/// The reporter's list: cards of an IntrinsicHeight around a stretched Row.
Widget _list(Widget text, {double? barHeight}) => ListView.builder(
      itemCount: 3,
      itemBuilder: (context, _) => Card(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                key: _barKey,
                height: barHeight,
                width: 20,
                color: Colors.amber,
              ),
              Expanded(child: text),
            ],
          ),
        ),
      ),
    );

/// The height of each Row and of the bar beside its text.
({List<double> rows, List<double> bars}) _heights(WidgetTester tester) => (
      rows: [
        for (final row in tester.renderObjectList<RenderBox>(find.byType(Row)))
          row.size.height,
      ],
      bars: [
        for (final bar
            in tester.renderObjectList<RenderBox>(find.byKey(_barKey)))
          bar.size.height,
      ],
    );

const _scales = {'1.0': TextScaler.noScaling, '2.0': TextScaler.linear(2)};

void main() {
  // simc/auto_size_text#30: "Does not work inside an IntrinsicHeight and
  // row". In debug it threw; in release the rows collapsed to zero height.
  group('AutoSizeText in an IntrinsicHeight Row', () {
    _scales.forEach((scaleName, scaler) {
      testWidgets(
          'of the reporter, beside a 40 px bar, renders like a Text, '
          'scale $scaleName', (tester) async {
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await pumpMaterial(
            tester,
            _list(AutoSizeText('hello'), barHeight: 40),
            textScaler: scaler,
          );
        });
        expect(summaries(errors), isEmpty);
        final heights = _heights(tester);
        final fontSize =
            effectiveFontSize(tester, find.byType(AutoSizeText).first);

        await pumpMaterial(
          tester,
          _list(const Text('hello'), barHeight: 40),
          textScaler: scaler,
        );
        final textHeights = _heights(tester);

        expect(heights.rows, [40, 40, 40]);
        expect(heights.bars, heights.rows);
        expect(fontSize, scaler.scale(14));
        expect(heights.rows, textHeights.rows);
      });

      testWidgets(
          'taller than its sibling gives the Row and the sibling its height, '
          'scale $scaleName', (tester) async {
        const style = TextStyle(fontSize: 30);
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await pumpMaterial(
            tester,
            _list(AutoSizeText('hello', maxLines: 1, style: style)),
            textScaler: scaler,
          );
        });
        expect(summaries(errors), isEmpty);
        final heights = _heights(tester);
        final fontSize =
            effectiveFontSize(tester, find.byType(AutoSizeText).first);

        await pumpMaterial(
          tester,
          _list(const Text('hello', maxLines: 1, style: style)),
          textScaler: scaler,
        );
        final textHeights = _heights(tester);

        expect(heights.rows, hasLength(3));
        expect(heights.rows, everyElement(greaterThan(0)));
        expect(heights.bars, heights.rows);
        expect(fontSize, scaler.scale(30));
        expect(heights.rows, textHeights.rows);
      });
    });
  });
}
