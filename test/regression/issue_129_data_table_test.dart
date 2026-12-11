import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

const _scales = {'1.0': TextScaler.noScaling, '2.0': TextScaler.linear(2)};

/// A table with AutoSizeText column labels and cells, three rows of a long
/// name and a short value.
Widget _table({required double width, bool expandedLabels = false}) {
  Widget label(String text) {
    final label = AutoSizeText(text, maxLines: 1);
    return expandedLabels ? Expanded(child: label) : label;
  }

  return SizedBox(
    width: width,
    child: DataTable(
      columns: [
        DataColumn(label: label('Name column')),
        DataColumn(label: label('Value')),
      ],
      rows: [
        for (var i = 0; i < 3; i++)
          DataRow(
            cells: [
              DataCell(
                  AutoSizeText('Row number $i long-ish name', maxLines: 1)),
              DataCell(AutoSizeText('$i', maxLines: 1)),
            ],
          ),
      ],
    ),
  );
}

List<double> _fontSizes(WidgetTester tester) => [
      for (final element in find.byType(AutoSizeText).evaluate())
        effectiveFontSize(tester, find.byWidget(element.widget)),
    ];

void main() {
  // simc/auto_size_text#129: DataTable sizes its columns from the intrinsic
  // widths of the labels and cells, which a LayoutBuilder cannot answer.
  group('AutoSizeText in a DataTable', () {
    _scales.forEach((scaleName, scaler) {
      testWidgets(
          'with room keeps every label and cell at the style size, '
          'scale $scaleName', (tester) async {
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await pumpMaterial(
            tester,
            _table(width: 1200),
            surface: const Size(1200, 600),
            textScaler: scaler,
          );
        });

        expect(summaries(errors), isEmpty);
        expect(find.byType(AutoSizeText), findsNWidgets(8));
        expect(_fontSizes(tester), everyElement(scaler.scale(14)));
      });
    });

    testWidgets(
        'narrower than its content, with Expanded labels, shrinks the cells '
        'to the table width', (tester) async {
      final errors = await collectErrorsCheckingIntrinsics(() async {
        await pumpMaterial(
          tester,
          _table(width: 300, expandedLabels: true),
          surface: const Size(300, 600),
        );
      });

      expect(summaries(errors), isEmpty);
      expect(tester.getSize(find.byType(Table)).width, 300);
      for (var i = 0; i < 3; i++) {
        expect(
          effectiveFontSize(
            tester,
            find.widgetWithText(AutoSizeText, 'Row number $i long-ish name'),
          ),
          lessThan(14),
        );
      }
    });

    // A documented limitation, not a goal: DataTable lays a column label out
    // at an unbounded width, where it cannot shrink, so a label wider than
    // its column overflows the label's Row. Wrapping the label in Expanded
    // avoids it (previous test). Pinned so a change is noticed.
    testWidgets(
        'narrower than its content, with bare labels, only overflows the '
        'label row', (tester) async {
      final errors = await collectErrorsCheckingIntrinsics(() async {
        await pumpMaterial(
          tester,
          _table(width: 300),
          surface: const Size(300, 600),
        );
      });

      expect(
        summaries(errors),
        everyElement(startsWith('A RenderFlex overflowed by')),
      );
    });
  });
}
