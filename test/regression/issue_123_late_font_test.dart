import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/late_font.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

// A font loaded at runtime (google_fonts, FontLoader) often arrives after the
// first frame, so AutoSizeText first fits the text with the fallback font.
// Once the font is there, the text has to look as if it had been there from
// the start, whatever the parent: one that asks for intrinsic sizes (Chip,
// IntrinsicHeight) and one that gives fixed constraints (SizedBox,
// OverflowBar).

const _parentKey = ValueKey('parent');

/// Parents of the late-font text.
enum _Parent {
  chip('a Chip'),
  intrinsicHeight('an IntrinsicHeight row'),
  sizedBox('a fixed SizedBox'),
  overflowBar('an OverflowBar');

  const _Parent(this.description);

  final String description;

  Widget wrap(Widget text) => switch (this) {
        _Parent.chip => Center(
            child: SizedBox(
              width: 260,
              child: Align(child: Chip(key: _parentKey, label: text)),
            ),
          ),
        _Parent.intrinsicHeight => SizedBox(
            width: 300,
            child: IntrinsicHeight(
              key: _parentKey,
              child: Row(
                children: [
                  Expanded(child: text),
                  const SizedBox(width: 10),
                ],
              ),
            ),
          ),
        _Parent.sizedBox => Center(
            child:
                SizedBox(key: _parentKey, width: 260, height: 50, child: text),
          ),
        _Parent.overflowBar => Center(
            child: SizedBox(
              width: 260,
              child: OverflowBar(key: _parentKey, children: [text]),
            ),
          ),
      };
}

Widget _body(_Parent parent, String family) => parent.wrap(
      DefaultTextStyle.merge(
        style: TextStyle(fontFamily: family),
        child: AutoSizeText(
          'Late font label text',
          style: const TextStyle(fontSize: 30),
          maxLines: 1,
        ),
      ),
    );

/// What the user sees of the text and its parent.
typedef _Rendered = ({double fontSize, Size size, Size parent});

_Rendered _read(WidgetTester tester) => (
      fontSize: effectiveFontSize(tester),
      size: tester.getSize(find.byType(AutoSizeText)),
      parent: tester.getSize(find.byKey(_parentKey)),
    );

/// The dry layout and dry baseline of the text for the constraints it was
/// laid out with, next to its real ones.
typedef _DryAndReal = ({
  Size dry,
  Size real,
  double? dryBaseline,
  double? realBaseline,
});

/// Reads the [_DryAndReal] of the text, or the first line of the error that
/// says why the text cannot report a dry layout.
Object _dryAndReal(WidgetTester tester) {
  final box = tester.renderObject<RenderBox>(find.byType(AutoSizeText));
  final constraints = box.constraints;
  try {
    return (
      dry: box.getDryLayout(constraints),
      real: box.size,
      dryBaseline: box.getDryBaseline(constraints, TextBaseline.alphabetic),
      realBaseline: realBaseline(box, TextBaseline.alphabetic),
    );
  } on FlutterError catch (error) {
    return error.message.split('\n').first;
  }
}

/// Runs [body] with the intrinsic checks on and expects no error.
Future<void> _checked(Future<void> Function() body) async {
  final errors = await collectErrorsCheckingIntrinsics(body);
  expect(summaries(errors), isEmpty);
}

void main() {
  group('AutoSizeText refits the text when its font loads late in', () {
    for (final parent in _Parent.values) {
      testWidgets(parent.description, (tester) async {
        // https://github.com/simc/auto_size_text/issues/123
        final family = 'Late font in ${parent.name}';
        await _checked(() => pumpMaterial(tester, _body(parent, family)));
        final withFallback = _read(tester);

        // One frame after the font change, as an app gets it. The errors are
        // checked after what the user sees, which is the bug itself.
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await loadSdkFont(tester, family);
          await tester.pump();
        });
        final loaded = _read(tester);
        final loadedDry = _dryAndReal(tester);
        // Lays everything out and paints it again, so that the framework
        // checks the sizes and baselines the text reports now.
        errors.addAll(
          await collectErrorsCheckingIntrinsics(() async {
            markSubtreeDirty(tester.renderObject(find.byKey(_parentKey)));
            await tester.pump();
          }),
        );

        await tester.pumpWidget(const SizedBox());
        await _checked(() => pumpMaterial(tester, _body(parent, family)));
        final fresh = _read(tester);

        expect(
          withFallback.fontSize,
          isNot(fresh.fontSize),
          reason: 'the fallback font fits the same size as the loaded one',
        );
        expect(loaded, fresh);
        expect(summaries(errors), isEmpty);
        if (loadedDry is! _DryAndReal) {
          fail('no dry layout: $loadedDry');
        }
        expect(loadedDry.dry, loadedDry.real);
        expect(loadedDry.dryBaseline, loadedDry.realBaseline);
      });
    }
  });
}
