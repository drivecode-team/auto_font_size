import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] centred in a box of [width] × [height] (unbounded up to the
/// test surface where null) under the given text scale and direction.
///
/// Pumps one extra frame because [AutoSizeGroup] syncs its members in a
/// microtask after layout.
Future<void> pumpAutoSize(
  WidgetTester tester,
  Widget child, {
  double? width,
  double? height,
  TextScaler textScaler = TextScaler.noScaling,
  TextDirection textDirection = TextDirection.ltr,
  bool boldText = false,
}) async {
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(textScaler: textScaler, boldText: boldText),
      child: Directionality(
        textDirection: textDirection,
        child: Center(
          child: SizedBox(width: width, height: height, child: child),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// The paragraph that [autoSizeText] (by default the only [AutoSizeText])
/// renders.
RenderParagraph paragraphOf(WidgetTester tester, [Finder? autoSizeText]) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(
        of: autoSizeText ?? find.byType(AutoSizeText),
        matching: find.byType(RichText),
      ),
    );

/// The font size the root of the rendered paragraph is painted with.
///
/// Read from the paragraph rather than from the [Text] widget, because the
/// unnamed constructor renders a pre-multiplied font size while
/// [AutoSizeText.rich] renders a scale factor.
double effectiveFontSize(WidgetTester tester, [Finder? autoSizeText]) {
  final paragraph = paragraphOf(tester, autoSizeText);
  return paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
}

/// The painted font size of every non-empty [TextSpan] in the paragraph, in
/// reading order.
List<double> spanFontSizes(WidgetTester tester, [Finder? autoSizeText]) {
  final paragraph = paragraphOf(tester, autoSizeText);
  final sizes = <double>[];
  void visit(InlineSpan span, double inherited) {
    final fontSize = span.style?.fontSize ?? inherited;
    if (span is TextSpan) {
      if ((span.text ?? '').isNotEmpty) {
        sizes.add(paragraph.textScaler.scale(fontSize));
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, fontSize);
      }
    }
  }

  visit(paragraph.text, 14);
  return sizes;
}

/// The bottom edge of the painted glyphs, relative to the paragraph.
///
/// The paragraph's own size is clamped to its constraints, so it cannot show
/// text painted below the box.
double textBottom(WidgetTester tester, [Finder? autoSizeText]) {
  final paragraph = paragraphOf(tester, autoSizeText);
  final length = paragraph.text.toPlainText().length;
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: length),
  );
  return boxes.fold<double>(
      0, (bottom, box) => bottom > box.bottom ? bottom : box.bottom);
}

/// Collects every error reported while [body] runs, instead of letting the
/// first one fail the test.
Future<List<FlutterErrorDetails>> collectErrors(
  Future<void> Function() body,
) async {
  final errors = <FlutterErrorDetails>[];
  final previous = FlutterError.onError;
  FlutterError.onError = errors.add;
  try {
    await body();
  } finally {
    FlutterError.onError = previous;
  }
  return errors;
}
