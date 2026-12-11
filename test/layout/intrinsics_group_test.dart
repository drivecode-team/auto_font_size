import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

// An intrinsic parent asks a group member for its size before the member's
// layout registers it with the group. The answer has to use the size the
// group is going to give the member, and the question must not change the
// group (simc/auto_size_text#77).
//
// Like any group, the first frame may show sizes from before the sync; the
// tests check the state after the sync frame, with the intrinsic checks on.

const _style = TextStyle(fontSize: 40);

/// A member in a box of [width], beside a bar, either in an IntrinsicHeight
/// or not.
Widget _row(
  String text,
  double width,
  AutoSizeGroup group, {
  bool intrinsicHeight = true,
}) {
  final row = Row(
    children: [
      Expanded(
        child: AutoSizeText(text, group: group, maxLines: 1, style: _style),
      ),
      Container(width: 10, color: Colors.red),
    ],
  );
  return SizedBox(
    width: width,
    child: intrinsicHeight ? IntrinsicHeight(child: row) : row,
  );
}

/// The rendered font size of every AutoSizeText, in tree order.
List<double> _fontSizes(WidgetTester tester) => [
      for (final element in find.byType(AutoSizeText).evaluate())
        effectiveFontSize(tester, find.byWidget(element.widget)),
    ];

/// Lays out and paints the whole app again with the intrinsic checks on and
/// returns what they report.
Future<List<String>> _relayoutCheckingIntrinsics(WidgetTester tester) async {
  markSubtreeDirty(tester.renderObject(find.byType(Scaffold)));
  final errors = await collectErrorsCheckingIntrinsics(() => tester.pump());
  return summaries(errors);
}

void main() {
  group('AutoSizeGroup with members in intrinsic parents', () {
    testWidgets(
        'members in separate IntrinsicHeight rows settle after the sync frame '
        'on the sizes they get without IntrinsicHeight', (tester) async {
      Widget build(AutoSizeGroup group, {required bool intrinsicHeight}) =>
          Column(
            children: [
              _row('short', 400, group, intrinsicHeight: intrinsicHeight),
              _row('a longer text', 200, group,
                  intrinsicHeight: intrinsicHeight),
            ],
          );

      final errors = await collectErrors(() async {
        await pumpMaterial(
          tester,
          build(AutoSizeGroup(), intrinsicHeight: true),
        );
      });
      expect(summaries(errors), isEmpty);
      expect(tester.binding.hasScheduledFrame, isFalse);
      final sizes = _fontSizes(tester);
      expect(await _relayoutCheckingIntrinsics(tester), isEmpty);

      await pumpMaterial(
        tester,
        build(AutoSizeGroup(), intrinsicHeight: false),
      );

      expect(sizes, _fontSizes(tester));
      expect(sizes.toSet(), hasLength(1));
      expect(sizes.first, lessThan(40));
    });

    testWidgets(
        'members across DataTable cells of different widths settle on one '
        'size after the sync frame', (tester) async {
      final group = AutoSizeGroup();
      final errors = await collectErrors(() async {
        await pumpMaterial(
          tester,
          SizedBox(
            width: 500,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Name')),
                DataColumn(label: Text('Value')),
              ],
              rows: [
                for (var i = 0; i < 6; i++)
                  DataRow(
                    cells: [
                      DataCell(
                        SizedBox(
                          width: 60.0 + 30 * i,
                          child: AutoSizeText(
                            'Row $i name text',
                            group: group,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                      DataCell(
                        AutoSizeText(
                          'Value $i',
                          group: group,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          surface: const Size(500, 1200),
        );
      });
      expect(summaries(errors), isEmpty);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(await _relayoutCheckingIntrinsics(tester), isEmpty);

      final sizes = _fontSizes(tester);
      expect(sizes, hasLength(12));
      expect(sizes.toSet(), hasLength(1));
      expect(sizes.first, lessThan(24));
    });

    testWidgets(
        'answers a direct intrinsic query with the group size and changes '
        'no member', (tester) async {
      final group = AutoSizeGroup();
      await pumpMaterial(
        tester,
        Column(
          children: [
            SizedBox(
              width: 300,
              child: AutoSizeText(
                'XXXX',
                key: const ValueKey('wide'),
                group: group,
                maxLines: 1,
                style: _style,
              ),
            ),
            SizedBox(
              width: 100,
              child: AutoSizeText(
                'XXXXXXXX',
                group: group,
                maxLines: 1,
                style: _style,
              ),
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
      final sizes = _fontSizes(tester);
      expect(sizes.toSet(), hasLength(1));
      final wide = find.byKey(const ValueKey('wide'));
      final box = tester.renderObject<RenderBox>(wide);

      final height = box.getMaxIntrinsicHeight(1000);

      expect(height, paragraphOf(tester, wide).size.height);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump();
      expect(_fontSizes(tester), sizes);
    });

    testWidgets(
        'a member moved to another group inside IntrinsicHeight '
        'settles on its new group size', (tester) async {
      final first = AutoSizeGroup();
      final errors = await collectErrors(() async {
        await pumpMaterial(
          tester,
          Column(
            children: [
              _row('short', 400, first),
              _row('a longer text', 200, first),
            ],
          ),
        );
        await pumpMaterial(
          tester,
          Column(
            children: [
              _row('short', 400, AutoSizeGroup()),
              _row('a longer text', 200, first),
            ],
          ),
        );
      });
      expect(summaries(errors), isEmpty);
      expect(tester.binding.hasScheduledFrame, isFalse);
      final sizes = _fontSizes(tester);
      expect(await _relayoutCheckingIntrinsics(tester), isEmpty);

      await pumpMaterial(
        tester,
        Column(
          children: [
            _row('short', 400, AutoSizeGroup(), intrinsicHeight: false),
            _row('a longer text', 200, AutoSizeGroup(), intrinsicHeight: false),
          ],
        ),
      );

      expect(sizes, _fontSizes(tester));
      expect(sizes.first, 40);
    });

    // The first frame lays both members out and schedules the group sync;
    // the second member is disposed in the next frame, before its sync
    // rebuild runs.
    testWidgets(
        'a member disposed while a sync is pending leaves the other '
        'on its own size', (tester) async {
      final group = AutoSizeGroup();
      setSurfaceSize(tester, const Size(800, 600));
      final errors = await collectErrors(() async {
        await tester.pumpWidget(
          materialApp(
            Column(
              children: [
                _row('short', 400, group),
                _row('a longer text', 200, group),
              ],
            ),
          ),
        );
        await tester.pumpWidget(
          materialApp(Column(children: [_row('short', 400, group)])),
        );
        await tester.pump();
      });
      expect(summaries(errors), isEmpty);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(await _relayoutCheckingIntrinsics(tester), isEmpty);

      expect(_fontSizes(tester), [40]);
    });
  });
}
