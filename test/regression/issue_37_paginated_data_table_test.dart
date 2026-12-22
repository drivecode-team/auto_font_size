import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

class _Source extends DataTableSource {
  _Source({required this.autoSizeCells});

  final bool autoSizeCells;

  @override
  DataRow? getRow(int index) => DataRow(
        cells: [
          DataCell(
            autoSizeCells
                ? AutoSizeText('Row $index value', maxLines: 1)
                : Text('Row $index value'),
          ),
        ],
      );

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => 3;

  @override
  int get selectedRowCount => 0;
}

/// The reporter's layout: a PaginatedDataTable in a SingleChildScrollView.
///
/// Call it from a test body: the source is disposed when the test ends.
Widget _table({
  Widget header = const Text('Table header'),
  Widget columnLabel = const Text('Column label'),
  bool autoSizeCells = false,
}) {
  final source = _Source(autoSizeCells: autoSizeCells);
  addTearDown(source.dispose);
  return SingleChildScrollView(
    child: PaginatedDataTable(
      header: header,
      columns: [DataColumn(label: columnLabel)],
      source: source,
    ),
  );
}

const _scales = {'1.0': TextScaler.noScaling, '2.0': TextScaler.linear(2)};

void main() {
  // simc/auto_size_text#37: AutoSizeText anywhere in a PaginatedDataTable
  // (header, columns, rows) threw "LayoutBuilder does not support returning
  // intrinsic dimensions".
  group('AutoSizeText in a PaginatedDataTable', () {
    // The header is no longer measured with intrinsics on current Flutter, so
    // this already works; it guards the reporter's literal code.
    testWidgets('as the header keeps its style size', (tester) async {
      final errors = await collectErrorsCheckingIntrinsics(() async {
        await pumpMaterial(
          tester,
          _table(
            header: AutoSizeText(
              'Table header',
              maxLines: 1,
              style: TextStyle(fontSize: 22),
            ),
          ),
        );
      });

      expect(summaries(errors), isEmpty);
      expect(effectiveFontSize(tester), 22);
    });

    _scales.forEach((scaleName, scaler) {
      testWidgets('as a column label renders at scale $scaleName',
          (tester) async {
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await pumpMaterial(
            tester,
            _table(columnLabel: AutoSizeText('Column label', maxLines: 1)),
            textScaler: scaler,
          );
        });

        expect(summaries(errors), isEmpty);
        expect(effectiveFontSize(tester), scaler.scale(14));
      });

      testWidgets('in the cells renders at scale $scaleName', (tester) async {
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await pumpMaterial(
            tester,
            _table(autoSizeCells: true),
            textScaler: scaler,
          );
        });

        expect(summaries(errors), isEmpty);
        expect(find.byType(AutoSizeText), findsNWidgets(3));
        for (var i = 0; i < 3; i++) {
          expect(
            effectiveFontSize(
              tester,
              find.widgetWithText(AutoSizeText, 'Row $i value'),
            ),
            scaler.scale(14),
          );
        }
      });
    });
  });
}
