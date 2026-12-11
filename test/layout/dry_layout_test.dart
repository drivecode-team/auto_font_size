import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';

// Parents such as Chip and IntrinsicHeight size themselves from the dry
// layout of their children before laying them out, so AutoSizeText has to
// answer a dry layout with exactly the size and baselines its real layout
// produces (simc/auto_size_text#77).
//
// Every row lays the text out in a loose box with the intrinsic checks on, so
// the framework verifies the size and both baselines as well, then compares
// getDryLayout and getDryBaseline with the real layout itself. The plain and
// .rich texts run the full grid of maxLines × wrapWords × height × width
// under every ambient setting and scale; the other variants run the same grid
// at every scale and rotate through the ambient settings row by row.

typedef _TextBuilder = Widget Function(
  Key key,
  int? maxLines,
  bool wrapWords,
  double scale,
);

class _Ambient {
  const _Ambient(
    this.name, {
    this.textDirection = TextDirection.ltr,
    this.boldText = false,
    this.textHeightBehavior,
  });

  final String name;
  final TextDirection textDirection;
  final bool boldText;
  final TextHeightBehavior? textHeightBehavior;
}

const _ambients = [
  _Ambient('LTR'),
  _Ambient('RTL', textDirection: TextDirection.rtl),
  // Bold glyphs have the same metrics as regular ones in the test font, so
  // this row only guards against exceptions. fitter_cache_test checks Bold
  // Text with a real font.
  _Ambient('Bold Text', boldText: true),
  _Ambient(
    'DefaultTextHeightBehavior with height 1.4',
    textHeightBehavior: TextHeightBehavior(
      applyHeightToFirstAscent: false,
      applyHeightToLastDescent: false,
    ),
  ),
];

const _scales = [1.0, 1.3, 2.0];
const _maxLines = <int?>[null, 1, 2];
const _heights = [double.infinity, 30.0, 61.0];
final _widths = [for (var width = 30.0; width <= 400; width += 53) width];

const _style = TextStyle(fontSize: 30);

final Map<String, _TextBuilder> _core = {
  'plain': (key, maxLines, wrapWords, _) => AutoSizeText(
        'Some text that wraps here',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        style: _style,
      ),
  '.rich': (key, maxLines, wrapWords, _) => AutoSizeText.rich(
        const TextSpan(
          text: 'Some ',
          children: [
            TextSpan(text: 'rich text here', style: TextStyle(fontSize: 20)),
          ],
        ),
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        style: _style,
      ),
};

final Map<String, _TextBuilder> _variants = {
  'fractional metrics': (key, maxLines, wrapWords, _) => AutoSizeText(
        'Fractional metrics text',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        stepGranularity: 0.5,
        minFontSize: 6,
        style: const TextStyle(
          fontSize: 13.7,
          letterSpacing: 0.37,
          height: 1.13,
        ),
      ),
  'softWrap: false': (key, maxLines, wrapWords, _) => AutoSizeText(
        'No soft wrap text here',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        softWrap: false,
        style: _style,
      ),
  'overflow: ellipsis': (key, maxLines, wrapWords, _) => AutoSizeText(
        'Ellipsis overflow text here',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        overflow: TextOverflow.ellipsis,
        style: _style,
      ),
  'style overflow: ellipsis': (key, maxLines, wrapWords, _) => AutoSizeText(
        'Style ellipsis text here',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        style: const TextStyle(fontSize: 30, overflow: TextOverflow.ellipsis),
      ),
  'textAlign: center': (key, maxLines, wrapWords, _) => AutoSizeText(
        'Centered text that wraps',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        textAlign: TextAlign.center,
        style: _style,
      ),
  'strutStyle': (key, maxLines, wrapWords, _) => AutoSizeText(
        'Strut text that wraps',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        strutStyle: const StrutStyle(fontSize: 30, forceStrutHeight: true),
        style: _style,
      ),
  'fractional presetFontSizes': (key, maxLines, wrapWords, _) => AutoSizeText(
        'Preset sizes text here',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        presetFontSizes: const [40, 25.5, 16, 9.5],
      ),
};

// These replace the ambient scale, so they run under an ambient scale of 2.
final Map<String, _TextBuilder> _explicitScaleVariants = {
  'explicit textScaleFactor': (key, maxLines, wrapWords, scale) => AutoSizeText(
        'Explicit scale text here',
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        textScaleFactor: scale,
        style: _style,
      ),
  '.rich with explicit textScaleFactor': (key, maxLines, wrapWords, scale) =>
      AutoSizeText.rich(
        const TextSpan(
          text: 'Explicit ',
          children: [
            TextSpan(text: 'rich scale', style: TextStyle(fontSize: 20)),
          ],
        ),
        key: key,
        maxLines: maxLines,
        wrapWords: wrapWords,
        textScaleFactor: scale,
        style: _style,
      ),
};

/// Lays out one row and describes how its dry layout differs from its real
/// layout, or returns null when they agree.
Future<String?> _checkRow(
  WidgetTester tester, {
  required _TextBuilder text,
  required int? maxLines,
  required bool wrapWords,
  required double width,
  required double height,
  required double scale,
  required _Ambient ambient,
  required bool explicitScale,
}) async {
  final key = GlobalKey();
  Widget child = Align(
    alignment: AlignmentDirectional.topStart,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width, maxHeight: height),
      child: text(key, maxLines, wrapWords, scale),
    ),
  );
  final textHeightBehavior = ambient.textHeightBehavior;
  if (textHeightBehavior != null) {
    // The behavior only changes anything for a line height other than the
    // font's, so the ambient style sets one.
    child = DefaultTextHeightBehavior(
      textHeightBehavior: textHeightBehavior,
      child: DefaultTextStyle.merge(
        style: const TextStyle(height: 1.4),
        child: child,
      ),
    );
  }
  final errors = await collectErrorsCheckingIntrinsics(() async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(explicitScale ? 2 : scale),
          boldText: ambient.boldText,
        ),
        child: Directionality(
          textDirection: ambient.textDirection,
          child: child,
        ),
      ),
    );
  });

  final row = 'maxLines: $maxLines, wrapWords: $wrapWords, '
      'width: $width, height: $height, scale: $scale, ${ambient.name}';
  if (errors.isNotEmpty) {
    return '$row: ${summaries(errors).first}';
  }

  final box = key.currentContext!.findRenderObject()! as RenderBox;
  final constraints = box.constraints;
  try {
    final drySize = box.getDryLayout(constraints);
    final dryAlphabetic =
        box.getDryBaseline(constraints, TextBaseline.alphabetic);
    final dryIdeographic =
        box.getDryBaseline(constraints, TextBaseline.ideographic);
    final realAlphabetic = realBaseline(box, TextBaseline.alphabetic);
    final realIdeographic = realBaseline(box, TextBaseline.ideographic);
    if (drySize != box.size ||
        dryAlphabetic != realAlphabetic ||
        dryIdeographic != realIdeographic) {
      return '$row: dry $drySize, alphabetic $dryAlphabetic, ideographic '
          '$dryIdeographic; real ${box.size}, alphabetic $realAlphabetic, '
          'ideographic $realIdeographic';
    }
  } on FlutterError catch (error) {
    return '$row: ${error.message.split('\n').first}';
  }
  return null;
}

void _expectNoDifferences(List<String> differences, int rows) {
  if (differences.isNotEmpty) {
    fail('${differences.length} of $rows rows differ, for example:\n'
        '${differences.take(3).join('\n')}');
  }
}

/// Runs [text] through maxLines × wrapWords × height × width, taking the
/// scale and ambient setting of each row from [scaleOf] and [ambientOf].
Future<void> _checkGrid(
  WidgetTester tester,
  _TextBuilder text, {
  required double Function(int row) scaleOf,
  required _Ambient Function(int row) ambientOf,
  bool explicitScale = false,
}) async {
  final differences = <String>[];
  var rows = 0;
  for (final maxLines in _maxLines) {
    for (final wrapWords in [true, false]) {
      for (final height in _heights) {
        for (final width in _widths) {
          final difference = await _checkRow(
            tester,
            text: text,
            maxLines: maxLines,
            wrapWords: wrapWords,
            width: width,
            height: height,
            scale: scaleOf(rows),
            ambient: ambientOf(rows),
            explicitScale: explicitScale,
          );
          if (difference != null) {
            differences.add(difference);
          }
          rows++;
        }
      }
    }
  }
  _expectNoDifferences(differences, rows);
}

void main() {
  group('AutoSizeText dry layout equals its real layout', () {
    for (final ambient in _ambients) {
      for (final scale in _scales) {
        _core.forEach((name, text) {
          testWidgets('$name under ${ambient.name} at scale $scale',
              (tester) async {
            await _checkGrid(
              tester,
              text,
              scaleOf: (_) => scale,
              ambientOf: (_) => ambient,
            );
          });
        });
      }
    }

    for (final (variants, explicitScale) in [
      (_variants, false),
      (_explicitScaleVariants, true),
    ]) {
      variants.forEach((name, text) {
        for (final scale in _scales) {
          testWidgets('$name at scale $scale', (tester) async {
            await _checkGrid(
              tester,
              text,
              scaleOf: (_) => scale,
              ambientOf: (row) => _ambients[row % _ambients.length],
              explicitScale: explicitScale,
            );
          });
        }
      });
    }
  });
}
