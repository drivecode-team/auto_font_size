import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

const _first = ValueKey('first');
const _second = ValueKey('second');

Widget member(Key key, double width, AutoSizeGroup? group) => SizedBox(
      width: width,
      height: 100,
      child: AutoSizeText(
        'XXXXXX',
        key: key,
        style: TextStyle(fontSize: 60),
        minFontSize: 1,
        maxLines: 1,
        group: group,
      ),
    );

double sizeOf(WidgetTester tester, Key key) =>
    effectiveFontSize(tester, find.byKey(key));

void main() {
  group('AutoSizeGroup', () {
    testWidgets('gives every member the smallest member size', (tester) async {
      final group = AutoSizeGroup();
      await pumpAutoSize(
        tester,
        Column(children: [
          member(_first, 300, group),
          member(_second, 150, group)
        ]),
      );

      expect(sizeOf(tester, _first), 25);
      expect(sizeOf(tester, _second), 25);
    });

    testWidgets('follows a member that shrinks and grows again',
        (tester) async {
      final group = AutoSizeGroup();
      Future<void> pumpWidths(double first, double second) => pumpAutoSize(
            tester,
            Column(
              children: [
                member(_first, first, group),
                member(_second, second, group)
              ],
            ),
          );

      await pumpWidths(300, 300);
      expect(sizeOf(tester, _first), 50);

      await pumpWidths(200, 300);
      expect(sizeOf(tester, _second), 33);

      await pumpWidths(200, 100);
      expect(sizeOf(tester, _first), 16);

      await pumpWidths(300, 300);
      await tester.pump();
      expect(sizeOf(tester, _first), 50);
      expect(sizeOf(tester, _second), 50);
    });

    testWidgets('releases the size of a member that is removed',
        (tester) async {
      final group = AutoSizeGroup();
      await pumpAutoSize(
        tester,
        Column(children: [
          member(_first, 300, group),
          member(_second, 150, group)
        ]),
      );
      expect(sizeOf(tester, _first), 25);

      await pumpAutoSize(
          tester, Column(children: [member(_first, 300, group)]));
      await tester.pump();
      expect(sizeOf(tester, _first), 50);
    });

    testWidgets('lets a member leave by switching to another group',
        (tester) async {
      final group = AutoSizeGroup();
      await pumpAutoSize(
        tester,
        Column(children: [
          member(_first, 300, group),
          member(_second, 150, group)
        ]),
      );
      expect(sizeOf(tester, _first), 25);

      await pumpAutoSize(
        tester,
        Column(
          children: [
            member(_first, 300, group),
            member(_second, 150, AutoSizeGroup()),
          ],
        ),
      );
      await tester.pump();
      expect(sizeOf(tester, _first), 50);
      expect(sizeOf(tester, _second), 25);
    });

    testWidgets('is not shared by widgets without a group', (tester) async {
      await pumpAutoSize(
        tester,
        Column(
            children: [member(_first, 300, null), member(_second, 150, null)]),
      );

      expect(sizeOf(tester, _first), 50);
      expect(sizeOf(tester, _second), 25);
    });
  });

  // AutoSizeGroupBuilder is not in the published auto_size_text 3.0.0; it is
  // covered here so the addition keeps working the same way.
  group('AutoSizeGroupBuilder', () {
    Widget build(double first, double second) => AutoSizeGroupBuilder(
          builder: (context, group) => Column(
            children: [
              member(_first, first, group),
              member(_second, second, group)
            ],
          ),
        );

    testWidgets('gives its members one group', (tester) async {
      await pumpAutoSize(tester, build(300, 150));

      expect(sizeOf(tester, _first), 25);
      expect(sizeOf(tester, _second), 25);
    });

    testWidgets('keeps the same group across rebuilds', (tester) async {
      final groups = <AutoSizeGroup>[];
      Widget recording() => AutoSizeGroupBuilder(
            builder: (context, group) {
              groups.add(group);
              return member(_first, 300, group);
            },
          );

      await pumpAutoSize(tester, recording());
      await pumpAutoSize(tester, recording());

      expect(groups.length, greaterThanOrEqualTo(2));
      expect(groups.toSet().length, 1);
    });

    testWidgets('exposes its builder', (tester) async {
      Widget builder(BuildContext context, AutoSizeGroup group) =>
          member(_first, 300, group);
      final widget = AutoSizeGroupBuilder(builder: builder);

      expect(widget.builder, same(builder));
    });
  });
}
