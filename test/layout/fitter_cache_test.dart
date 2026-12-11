import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/late_font.dart';
import '../helpers/pump.dart';
import '../helpers/text_painter_counter.dart';

// AutoSizeText may keep what it measured while its inputs stay the same, so
// that rebuilds and intrinsic queries do not measure the text again. Every
// input of the search and of the rendered paragraph must then invalidate what
// it kept: after any single change, the widget has to render, and report as
// its dry layout, what a freshly mounted widget with the new input does.

const _parentKey = ValueKey('parent');

/// Text that needs two lines of fourteen characters at 14 in a 200 px box.
const _text = 'XXXX XXXX XXXX XXXX XXXX';

/// Every input a case can change, on the AutoSizeText and around it.
class _Setup {
  const _Setup({
    this.data = _text,
    this.span,
    this.style = const TextStyle(fontSize: 30),
    this.maxLines = 2,
    this.textScaleFactor,
    this.minFontSize = 12,
    this.maxFontSize = double.infinity,
    this.stepGranularity = 1,
    this.presetFontSizes,
    this.wrapWords = true,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.strutStyle,
    this.softWrap,
    this.overflow,
    this.defaultStyle = const TextStyle(),
    this.defaultTextAlign,
    this.defaultSoftWrap = true,
    this.defaultOverflow = TextOverflow.clip,
    this.defaultMaxLines,
    this.defaultTextWidthBasis = TextWidthBasis.parent,
    this.defaultTextHeightBehavior,
    this.ambientTextHeightBehavior = const TextHeightBehavior(),
    this.textScaler = TextScaler.noScaling,
    this.boldText = false,
    this.direction = TextDirection.ltr,
    this.ambientLocale = const Locale('en'),
    this.loose = false,
  });

  final String data;

  /// Rendered with [AutoSizeText.rich] when not null.
  final TextSpan? span;
  final TextStyle style;
  final int? maxLines;
  final double? textScaleFactor;
  final double minFontSize;
  final double maxFontSize;
  final double stepGranularity;
  final List<double>? presetFontSizes;
  final bool wrapWords;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final StrutStyle? strutStyle;
  final bool? softWrap;
  final TextOverflow? overflow;

  final TextStyle defaultStyle;
  final TextAlign? defaultTextAlign;
  final bool defaultSoftWrap;
  final TextOverflow defaultOverflow;
  final int? defaultMaxLines;
  final TextWidthBasis defaultTextWidthBasis;
  final TextHeightBehavior? defaultTextHeightBehavior;
  final TextHeightBehavior ambientTextHeightBehavior;
  final TextScaler textScaler;
  final bool boldText;
  final TextDirection direction;
  final Locale ambientLocale;

  /// Whether the parent gives the text loose constraints instead of a tight
  /// width, so that the text can be narrower than its box.
  final bool loose;

  _Setup copyWith({
    TextOverflow? overflow,
    TextOverflow? defaultOverflow,
    bool? boldText,
  }) =>
      _Setup(
        data: data,
        span: span,
        style: style,
        maxLines: maxLines,
        textScaleFactor: textScaleFactor,
        minFontSize: minFontSize,
        maxFontSize: maxFontSize,
        stepGranularity: stepGranularity,
        presetFontSizes: presetFontSizes,
        wrapWords: wrapWords,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        strutStyle: strutStyle,
        softWrap: softWrap,
        overflow: overflow ?? this.overflow,
        defaultStyle: defaultStyle,
        defaultTextAlign: defaultTextAlign,
        defaultSoftWrap: defaultSoftWrap,
        defaultOverflow: defaultOverflow ?? this.defaultOverflow,
        defaultMaxLines: defaultMaxLines,
        defaultTextWidthBasis: defaultTextWidthBasis,
        defaultTextHeightBehavior: defaultTextHeightBehavior,
        ambientTextHeightBehavior: ambientTextHeightBehavior,
        textScaler: textScaler,
        boldText: boldText ?? this.boldText,
        direction: direction,
        ambientLocale: ambientLocale,
        loose: loose,
      );

  Widget autoSizeText({Key? key}) {
    final text = _autoSizeText(key);
    return loose
        ? Align(alignment: AlignmentDirectional.topStart, child: text)
        : text;
  }

  Widget _autoSizeText(Key? key) {
    final span = this.span;
    if (span != null) {
      return AutoSizeText.rich(
        span,
        key: key,
        style: style,
        maxLines: maxLines,
        textScaleFactor: textScaleFactor,
        minFontSize: minFontSize,
        maxFontSize: maxFontSize,
        stepGranularity: stepGranularity,
        presetFontSizes: presetFontSizes,
        wrapWords: wrapWords,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        strutStyle: strutStyle,
        softWrap: softWrap,
        overflow: overflow,
      );
    }
    return AutoSizeText(
      data,
      key: key,
      style: style,
      maxLines: maxLines,
      textScaleFactor: textScaleFactor,
      minFontSize: minFontSize,
      maxFontSize: maxFontSize,
      stepGranularity: stepGranularity,
      presetFontSizes: presetFontSizes,
      wrapWords: wrapWords,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      strutStyle: strutStyle,
      softWrap: softWrap,
      overflow: overflow,
    );
  }

  /// Wraps [child] in the ambient values, keeping the same widget types for
  /// every setup so that a change keeps the AutoSizeText element.
  Widget ambient(Widget child) => MediaQuery(
        data: MediaQueryData(textScaler: textScaler, boldText: boldText),
        child: Localizations(
          locale: ambientLocale,
          delegates: const [DefaultWidgetsLocalizations.delegate],
          child: Directionality(
            textDirection: direction,
            child: DefaultTextHeightBehavior(
              textHeightBehavior: ambientTextHeightBehavior,
              child: DefaultTextStyle(
                style: defaultStyle,
                textAlign: defaultTextAlign,
                softWrap: defaultSoftWrap,
                overflow: defaultOverflow,
                maxLines: defaultMaxLines,
                textWidthBasis: defaultTextWidthBasis,
                textHeightBehavior: defaultTextHeightBehavior,
                child: child,
              ),
            ),
          ),
        ),
      );
}

/// One line that does not fit even at the smallest size, sized by its
/// longest line, so that how it is cut changes the size of the text.
const _cutLine = _Setup(
  maxLines: 1,
  loose: true,
  defaultTextWidthBasis: TextWidthBasis.longestLine,
);

/// A parent that lays the text out at the size it reports as its intrinsic
/// height, and one that does not ask for intrinsic sizes at all.
enum _Parent {
  intrinsicHeight,
  plain;

  Widget wrap(Widget text) => switch (this) {
        _Parent.intrinsicHeight => Center(
            child: SizedBox(
              width: 200,
              child: IntrinsicHeight(
                key: _parentKey,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: text),
                    const SizedBox(width: 10),
                  ],
                ),
              ),
            ),
          ),
        _Parent.plain => Center(
            child: SizedBox(
              key: _parentKey,
              width: 200,
              height: 60,
              child: text,
            ),
          ),
      };
}

/// What the user sees of the AutoSizeText, and what it reports as its dry
/// layout for the constraints it was laid out with.
typedef _Rendered = ({
  double fontSize,
  Size size,
  Size paragraph,
  Rect glyphs,
  Size parent,
  Size dry,
  double? dryBaseline,
  double? baseline,
});

_Rendered _read(WidgetTester tester) {
  final box = tester.renderObject<RenderBox>(find.byType(AutoSizeText));
  final paragraph = paragraphOf(tester);
  final glyphs = paragraph
      .getBoxesForSelection(
        TextSelection(
          baseOffset: 0,
          extentOffset: paragraph.text.toPlainText().length,
        ),
      )
      .map((box) => box.toRect())
      .fold<Rect?>(null, (all, rect) => all?.expandToInclude(rect) ?? rect);
  return (
    fontSize: effectiveFontSize(tester),
    size: box.size,
    paragraph: paragraph.size,
    glyphs: glyphs ?? Rect.zero,
    parent: tester.getSize(find.byKey(_parentKey)),
    dry: box.getDryLayout(box.constraints),
    dryBaseline: box.getDryBaseline(box.constraints, TextBaseline.alphabetic),
    baseline: realBaseline(box, TextBaseline.alphabetic),
  );
}

/// Runs [body] with the intrinsic checks on and expects no error, so that a
/// failing layout is reported before anything reads what it rendered.
Future<void> _checked(Future<void> Function() body) async {
  final errors = await collectErrorsCheckingIntrinsics(body);
  expect(summaries(errors), isEmpty);
}

Future<void> _pump(WidgetTester tester, _Parent parent, _Setup setup) =>
    _checked(() async {
      await tester.pumpWidget(setup.ambient(parent.wrap(setup.autoSizeText())));
      await tester.pump();
    });

/// Changes [before] to [after] under the same AutoSizeText element and
/// expects what a fresh widget with [after] renders and reports.
///
/// When [visible] is true the change must also be visible, so that the case
/// would catch a widget that kept what it rendered before.
Future<void> _expectChangeLikeFresh(
  WidgetTester tester,
  _Parent parent,
  _Setup before,
  _Setup after, {
  bool visible = true,
}) async {
  await _pump(tester, parent, before);
  final rendered = _read(tester);
  final state = tester.state(find.byType(AutoSizeText));

  await _pump(tester, parent, after);
  expect(tester.state(find.byType(AutoSizeText)), same(state));
  // Lays everything out and paints it again, so that the framework checks
  // the sizes and baselines the text reports now.
  await _checked(() async {
    markSubtreeDirty(tester.renderObject(find.byKey(_parentKey)));
    await tester.pump();
  });
  final changed = _read(tester);

  await tester.pumpWidget(const SizedBox());
  await _pump(tester, parent, after);
  final fresh = _read(tester);

  expect(changed, fresh);
  expect(changed.dry, changed.size);
  expect(changed.dryBaseline, changed.baseline);
  if (visible) {
    expect(rendered, isNot(fresh), reason: 'the change is not visible');
  }
}

/// The number of painters the widget [text] builds creates when it is
/// rebuilt with equal values, less the number a Text in its place creates.
Future<int> _paintersOnRebuild(
  WidgetTester tester,
  _Parent parent,
  Widget Function(bool control) text,
) async {
  Future<int> count(bool control) async {
    Widget tree() => Directionality(
          textDirection: TextDirection.ltr,
          child: parent.wrap(text(control)),
        );
    await tester.pumpWidget(tree());
    await tester.pump();
    final counter = TextPainterCounter.start();
    await tester.pumpWidget(tree());
    await tester.pump();
    counter.stop();
    await tester.pumpWidget(const SizedBox());
    return counter.created;
  }

  final control = await count(true);
  return await count(false) - control;
}

void main() {
  for (final parent in _Parent.values) {
    group('AutoSizeText in ${parent.name} renders like a fresh widget after',
        () {
      group('a change of', () {
        testWidgets('the data', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(data: 'XXXX XXXX'),
          );
        });

        testWidgets('the text of the span', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(span: TextSpan(text: _text)),
            const _Setup(span: TextSpan(text: 'XXXX XXXX')),
          );
        });

        testWidgets('the style of a child span', (tester) async {
          TextSpan span(double fontSize) => TextSpan(
                children: [
                  TextSpan(
                    text: 'XXXX XXXX',
                    style: TextStyle(fontSize: fontSize),
                  ),
                ],
              );
          await _expectChangeLikeFresh(
            tester,
            parent,
            _Setup(span: span(20)),
            _Setup(span: span(40)),
          );
        });

        // A recognizer does not change any size; the case guards that a
        // span which is never equal to the previous one still renders right.
        testWidgets('the recognizer of the span', (tester) async {
          TextSpan span() {
            final recognizer = TapGestureRecognizer();
            addTearDown(recognizer.dispose);
            return TextSpan(text: _text, recognizer: recognizer);
          }

          await _expectChangeLikeFresh(
            tester,
            parent,
            _Setup(span: span()),
            _Setup(span: span()),
            visible: false,
          );
        });

        testWidgets('the style', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(style: TextStyle(fontSize: 12)),
          );
        });

        testWidgets('the style to one that does not inherit', (tester) async {
          const spaced = TextStyle(letterSpacing: 4);
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(defaultStyle: spaced),
            const _Setup(
              defaultStyle: spaced,
              style: TextStyle(inherit: false, fontSize: 30),
            ),
          );
        });

        testWidgets('maxLines', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(maxLines: 1),
          );
        });

        testWidgets('textScaleFactor', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(textScaleFactor: 1.5),
          );
        });

        testWidgets('the text scale of the MediaQuery', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(textScaler: TextScaler.linear(1.5)),
          );
        });

        testWidgets('minFontSize', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(minFontSize: 16),
          );
        });

        testWidgets('maxFontSize', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(maxFontSize: 12),
          );
        });

        testWidgets('stepGranularity', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(stepGranularity: 4),
          );
        });

        testWidgets('presetFontSizes', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(presetFontSizes: [30, 14, 10]),
            const _Setup(presetFontSizes: [30, 12, 10]),
          );
        });

        testWidgets('wrapWords', (tester) async {
          const word = 'XXXXXXXXXXXXXXXXXXXX';
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(data: word),
            const _Setup(data: word, wrapWords: false),
          );
        });

        testWidgets('textAlign', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(textAlign: TextAlign.right),
          );
        });

        testWidgets('textDirection', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(textDirection: TextDirection.rtl),
          );
        });

        // The test font has the same metrics in every locale.
        testWidgets('locale', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(locale: Locale('en')),
            const _Setup(locale: Locale('ja')),
            visible: false,
          );
        });

        testWidgets('strutStyle', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(
              strutStyle: StrutStyle(fontSize: 20, forceStrutHeight: true),
            ),
          );
        });

        testWidgets('softWrap', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(maxLines: null),
            const _Setup(maxLines: null, softWrap: false),
          );
        });

        // An ellipsis cuts the line inside a word where clipping breaks it
        // after a word, so the longest line has another width.
        testWidgets('overflow', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            _cutLine,
            _cutLine.copyWith(overflow: TextOverflow.ellipsis),
          );
        });
      });

      group('a change of the ambient', () {
        testWidgets('DefaultTextStyle style', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(defaultStyle: TextStyle(letterSpacing: 2)),
          );
        });

        testWidgets('DefaultTextStyle textAlign', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(defaultTextAlign: TextAlign.right),
          );
        });

        testWidgets('DefaultTextStyle softWrap', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(maxLines: null),
            const _Setup(maxLines: null, defaultSoftWrap: false),
          );
        });

        testWidgets('DefaultTextStyle overflow', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            _cutLine,
            _cutLine.copyWith(defaultOverflow: TextOverflow.ellipsis),
          );
        });

        testWidgets('DefaultTextStyle maxLines', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(maxLines: null),
            const _Setup(maxLines: null, defaultMaxLines: 1),
          );
        });

        testWidgets('DefaultTextStyle textWidthBasis', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(loose: true),
            const _Setup(
              loose: true,
              defaultTextWidthBasis: TextWidthBasis.longestLine,
            ),
          );
        });

        testWidgets('DefaultTextStyle textHeightBehavior', (tester) async {
          const tall = TextStyle(fontSize: 30, height: 2);
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(style: tall),
            const _Setup(
              style: tall,
              defaultTextHeightBehavior: TextHeightBehavior(
                applyHeightToFirstAscent: false,
              ),
            ),
          );
        });

        testWidgets('DefaultTextHeightBehavior', (tester) async {
          const tall = TextStyle(fontSize: 30, height: 2);
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(style: tall),
            const _Setup(
              style: tall,
              ambientTextHeightBehavior: TextHeightBehavior(
                applyHeightToFirstAscent: false,
              ),
            ),
          );
        });

        // The test font has the same metrics in bold, Roboto Bold is wider
        // than Roboto Regular.
        testWidgets('MediaQuery boldText', (tester) async {
          final family = 'Roboto for boldText in ${parent.name}';
          await loadSdkFont(
            tester,
            family,
            fileNames: ['Roboto-Regular.ttf', 'Roboto-Bold.ttf'],
          );
          final roboto = _Setup(
            loose: true,
            defaultStyle: TextStyle(fontFamily: family),
            defaultTextWidthBasis: TextWidthBasis.longestLine,
          );
          await _expectChangeLikeFresh(
            tester,
            parent,
            roboto,
            roboto.copyWith(boldText: true),
          );
        });

        testWidgets('Directionality', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(direction: TextDirection.rtl),
          );
        });

        // The test font has the same metrics in every locale.
        testWidgets('Localizations locale', (tester) async {
          await _expectChangeLikeFresh(
            tester,
            parent,
            const _Setup(),
            const _Setup(ambientLocale: Locale('ja')),
            visible: false,
          );
        });
      });
    });

    group('AutoSizeText in ${parent.name} measures nothing again', () {
      testWidgets('when rebuilt with an equal but new preset list',
          (tester) async {
        Widget text(bool control) => control
            ? const Text(_text, style: TextStyle(fontSize: 14), maxLines: 2)
            : AutoSizeText(
                _text,
                style: const TextStyle(fontSize: 30),
                maxLines: 2,
                presetFontSizes: List.of(const [30.0, 14.0, 10.0]),
              );

        final painters = await _paintersOnRebuild(tester, parent, text);

        expect(painters, 0);
      });

      testWidgets('when rebuilt with an equal but new span', (tester) async {
        Widget text(bool control) => control
            ? const Text(_text, style: TextStyle(fontSize: 14), maxLines: 2)
            : AutoSizeText.rich(
                TextSpan(text: _text, style: TextStyle(letterSpacing: 0)),
                style: const TextStyle(fontSize: 30),
                maxLines: 2,
              );

        final painters = await _paintersOnRebuild(tester, parent, text);

        expect(painters, 0);
      });
    });
  }

  group('AutoSizeText moved with a GlobalKey renders like a fresh widget', () {
    /// Pumps [setup] in [parent], keyed with [key] when given, and reads it.
    Future<_Rendered> pumpIn(
      WidgetTester tester,
      _Parent parent,
      _Setup setup, [
      Key? key,
    ]) async {
      await _checked(() async {
        await tester.pumpWidget(
          setup.ambient(parent.wrap(setup.autoSizeText(key: key))),
        );
        await tester.pump();
      });
      return _read(tester);
    }

    Future<void> expectMovesLikeFresh(
      WidgetTester tester,
      _Setup intrinsicSetup,
      _Setup plainSetup,
    ) async {
      final inRow =
          await pumpIn(tester, _Parent.intrinsicHeight, intrinsicSetup);
      await tester.pumpWidget(const SizedBox());
      final inBox = await pumpIn(tester, _Parent.plain, plainSetup);
      await tester.pumpWidget(const SizedBox());
      expect(inRow, isNot(inBox), reason: 'the move is not visible');

      final key = GlobalKey();
      final moved = [
        await pumpIn(tester, _Parent.intrinsicHeight, intrinsicSetup, key),
      ];
      final state = tester.state(find.byKey(key));
      moved.add(await pumpIn(tester, _Parent.plain, plainSetup, key));
      expect(tester.state(find.byKey(key)), same(state));
      moved.add(
        await pumpIn(tester, _Parent.intrinsicHeight, intrinsicSetup, key),
      );
      expect(tester.state(find.byKey(key)), same(state));

      expect(moved, [inRow, inBox, inRow]);
      for (final rendered in moved) {
        expect(rendered.dry, rendered.size);
        expect(rendered.dryBaseline, rendered.baseline);
      }
    }

    testWidgets(
        'from an IntrinsicHeight row to a plain box and back under the same '
        'ambient values', (tester) async {
      await expectMovesLikeFresh(tester, const _Setup(), const _Setup());
    });

    testWidgets(
        'from an IntrinsicHeight row to a plain box with another '
        'DefaultTextStyle and back', (tester) async {
      await expectMovesLikeFresh(
        tester,
        const _Setup(),
        const _Setup(defaultStyle: TextStyle(letterSpacing: 2)),
      );
    });
  });
}
