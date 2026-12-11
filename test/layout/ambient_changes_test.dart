import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

// An inherited value can change while the AutoSizeText element and its box
// stay the same. Then nothing but the inherited dependency triggers a new
// search, so the same widget instance is pumped again and the size it settles
// on must equal the size of a freshly mounted widget.

/// The inherited values a test changes under the widget.
class _Ambient {
  const _Ambient({
    this.fontSize = 15,
    this.maxLines,
    this.textScaler = TextScaler.noScaling,
    this.boldText = false,
    this.textDirection = TextDirection.ltr,
  });

  final double fontSize;
  final int? maxLines;
  final TextScaler textScaler;
  final bool boldText;
  final TextDirection textDirection;
}

/// Pumps [text] in a 200 × 100 box under [ambient].
Future<void> _pumpUnder(
  WidgetTester tester,
  Widget text,
  _Ambient ambient,
) async {
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        textScaler: ambient.textScaler,
        boldText: ambient.boldText,
      ),
      child: Directionality(
        textDirection: ambient.textDirection,
        child: DefaultTextStyle(
          style: TextStyle(fontSize: ambient.fontSize),
          maxLines: ambient.maxLines,
          child: Center(
            child: SizedBox(width: 200, height: 100, child: text),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull);
}

/// The fitted size of [build]'s widget after the ambient values change from
/// [before] to [after] under the same element, together with the size before
/// the change and the size a fresh widget gets under [after].
Future<({double before, double after, double fresh})> _sizes(
  WidgetTester tester,
  Widget Function() build,
  _Ambient before,
  _Ambient after,
) async {
  final widget = build();
  await _pumpUnder(tester, widget, before);
  final state = tester.state(find.byType(AutoSizeText));
  final sizeBefore = effectiveFontSize(tester);

  await _pumpUnder(tester, widget, after);
  expect(tester.state(find.byType(AutoSizeText)), same(state));
  final sizeAfter = effectiveFontSize(tester);

  await tester.pumpWidget(const SizedBox());
  await _pumpUnder(tester, build(), after);
  return (
    before: sizeBefore,
    after: sizeAfter,
    fresh: effectiveFontSize(tester)
  );
}

void main() {
  final constructors = <String, Widget Function(String text)>{
    'AutoSizeText': AutoSizeText.new,
    'AutoSizeText.rich': (text) => AutoSizeText.rich(TextSpan(text: text)),
  };

  constructors.forEach((name, build) {
    group('$name on the same element follows', () {
      testWidgets('a new DefaultTextStyle font size', (tester) async {
        final sizes = await _sizes(
          tester,
          () => build('XXXXXXXXXX'),
          const _Ambient(maxLines: 1),
          const _Ambient(fontSize: 40, maxLines: 1),
        );

        expect(sizes.before, 15);
        expect(sizes.after, 20);
        expect(sizes.after, sizes.fresh);
      });

      testWidgets('a new DefaultTextStyle maxLines', (tester) async {
        final sizes = await _sizes(
          tester,
          () => build('XXXXX XXXXX'),
          const _Ambient(fontSize: 40),
          const _Ambient(fontSize: 40, maxLines: 1),
        );

        expect(sizes.before, 40);
        expect(sizes.after, 18);
        expect(sizes.after, sizes.fresh);
      });

      testWidgets('a new MediaQuery text scale', (tester) async {
        final sizes = await _sizes(
          tester,
          () => build('XXXX'),
          const _Ambient(fontSize: 30, maxLines: 1),
          const _Ambient(
            fontSize: 30,
            maxLines: 1,
            textScaler: TextScaler.linear(2),
          ),
        );

        expect(sizes.before, 30);
        expect(sizes.after, 50);
        expect(sizes.after, sizes.fresh);
      });

      // Guard only: 1.0 does not measure with bold glyphs, so Bold Text does
      // not change the fitted size. The rendered weight shows that the
      // element did rebuild.
      testWidgets('MediaQuery boldText without a size change', (tester) async {
        final sizes = await _sizes(
          tester,
          () => build('XXXXXXXXXX'),
          const _Ambient(maxLines: 1),
          const _Ambient(maxLines: 1, boldText: true),
        );

        expect(paragraphOf(tester).text.style!.fontWeight, FontWeight.bold);
        expect(sizes.after, sizes.before);
        expect(sizes.after, sizes.fresh);
      });

      // Guard only: 1.0 measures left to right whatever the ambient
      // direction is. The rendered direction shows that the element did
      // rebuild.
      testWidgets('Directionality without a size change', (tester) async {
        final sizes = await _sizes(
          tester,
          () => build('XXXXX XXXXX'),
          const _Ambient(fontSize: 40, maxLines: 1),
          const _Ambient(
            fontSize: 40,
            maxLines: 1,
            textDirection: TextDirection.rtl,
          ),
        );

        expect(paragraphOf(tester).textDirection, TextDirection.rtl);
        expect(sizes.after, sizes.before);
        expect(sizes.after, sizes.fresh);
      });
    });
  });

  group('AutoSizeGroup with a member disposed before the sync microtask', () {
    const first = ValueKey('first');
    const second = ValueKey('second');
    const third = ValueKey('third');

    Widget member(Key key, double width, AutoSizeGroup group) => SizedBox(
          key: key,
          width: width,
          height: 100,
          child: AutoSizeText(
            'XXXXXX',
            style: TextStyle(fontSize: 60),
            minFontSize: 1,
            maxLines: 1,
            group: group,
          ),
        );

    double sizeOf(WidgetTester tester, Key key) => effectiveFontSize(
          tester,
          find.descendant(
              of: find.byKey(key), matching: find.byType(AutoSizeText)),
        );

    Future<void> pumpMembers(WidgetTester tester, List<Widget> members) =>
        tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(children: members),
          ),
        );

    testWidgets('lets a survivor that shrank in that frame settle',
        (tester) async {
      final group = AutoSizeGroup();
      await pumpMembers(
          tester, [member(first, 300, group), member(second, 150, group)]);
      await tester.pump();
      expect(sizeOf(tester, first), 25);

      // The first member's layout schedules the sync; the second one is
      // disposed at the end of the same frame, before the microtask runs.
      await pumpMembers(tester, [member(first, 100, group)]);
      expect(tester.takeException(), isNull);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(sizeOf(tester, first), 16);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('lets survivors grow when the smallest member leaves',
        (tester) async {
      final group = AutoSizeGroup();
      await pumpMembers(
          tester, [member(first, 300, group), member(second, 150, group)]);
      await tester.pump();
      expect(sizeOf(tester, first), 25);

      // A new member is laid out in the frame that disposes the smallest one.
      await pumpMembers(
          tester, [member(first, 300, group), member(third, 200, group)]);
      expect(tester.takeException(), isNull);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(sizeOf(tester, first), 33);
      expect(sizeOf(tester, third), 33);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });
}
