import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';
import '../helpers/scalers.dart';

// The sizes auto_size_text 3.0.0 picks, recorded with the test font (every
// glyph is one em wide and one em tall).
//
// Rows at scale 1.0 are frozen: they are the contract with existing apps and
// must not change in 1.x. Rows at other scales are recorded, not frozen: the
// text scaling fixes are expected to change some of them, and every changed
// row needs a changelog entry that says who sees the difference.
//
// Frozen rows may pin a known bug; such rows carry a comment that names the
// bug.

// Glyph boxes are snapped to whole pixels, and the snapping may differ between
// engine versions, so the text bottom is compared to the nearest half pixel.
const _bottomTolerance = 0.5;

// Run with --dart-define=RECORD_PINS=true to print the observed rows in the
// format below. Copy a frozen row back only together with a changelog entry.
const _recording = bool.fromEnvironment('RECORD_PINS');

class _Case {
  const _Case(
    this.id,
    this.text, {
    this.fontSize,
    this.width,
    this.height,
    this.minFontSize = 12,
    this.maxFontSize = double.infinity,
    this.stepGranularity = 1,
    this.presetFontSizes,
    this.maxLines,
    this.wrapWords = true,
    this.strutStyle,
  });

  final String id;
  final String text;
  final double? fontSize;
  final double? width;
  final double? height;
  final double minFontSize;
  final double maxFontSize;
  final double stepGranularity;
  final List<double>? presetFontSizes;
  final int? maxLines;
  final bool wrapWords;
  final StrutStyle? strutStyle;

  Widget build({required bool rich, Key? key, AutoSizeGroup? group}) {
    final style = fontSize == null ? null : TextStyle(fontSize: fontSize);
    if (rich) {
      return AutoSizeText.rich(
        TextSpan(text: text),
        key: key,
        style: style,
        minFontSize: minFontSize,
        maxFontSize: maxFontSize,
        stepGranularity: stepGranularity,
        presetFontSizes: presetFontSizes,
        maxLines: maxLines,
        wrapWords: wrapWords,
        strutStyle: strutStyle,
        group: group,
      );
    }
    return AutoSizeText(
      text,
      key: key,
      style: style,
      minFontSize: minFontSize,
      maxFontSize: maxFontSize,
      stepGranularity: stepGranularity,
      presetFontSizes: presetFontSizes,
      maxLines: maxLines,
      wrapWords: wrapWords,
      strutStyle: strutStyle,
      group: group,
    );
  }
}

const _cases = [
  _Case('fits/ample-room', 'XXXX', fontSize: 20, width: 1000, height: 1000),
  _Case(
    'steps/one-line-min-6',
    'XXXXXXXXXX',
    fontSize: 30,
    minFontSize: 6,
    maxLines: 1,
    width: 210,
  ),
  _Case(
    'steps/one-line-default-min',
    'XXXXXXXXXX',
    fontSize: 30,
    maxLines: 1,
    width: 200,
  ),
  _Case(
    'steps/two-lines-in-box',
    'XXXXX XXXXX',
    fontSize: 40,
    minFontSize: 6,
    maxLines: 2,
    width: 100,
    height: 50,
  ),
  _Case(
    'steps/height-bound',
    'XXXXX',
    fontSize: 60,
    maxLines: 1,
    height: 30,
  ),
  _Case(
    'steps/no-max-lines-in-box',
    'XXXXX XXXXX XXXXX',
    fontSize: 30,
    width: 100,
    height: 60,
  ),
  _Case(
    'steps/word-breaks-without-height',
    'XXXXX',
    fontSize: 30,
    width: 100,
  ),
  _Case(
    'steps/granularity-10',
    'XXXXX',
    fontSize: 40,
    minFontSize: 10,
    stepGranularity: 10,
    maxLines: 1,
    width: 140,
  ),
  _Case(
    'steps/granularity-0.5',
    'XXXXX',
    fontSize: 40,
    minFontSize: 10,
    stepGranularity: 0.5,
    maxLines: 1,
    width: 139,
  ),
  _Case(
    'steps/fractional-style-size',
    'XXXXXX',
    fontSize: 33.5,
    maxLines: 1,
    width: 200.9,
    height: 40,
  ),
  _Case(
    'steps/max-font-size',
    'XXXX',
    fontSize: 30,
    maxFontSize: 16,
    width: 1000,
    height: 1000,
  ),
  _Case(
    'steps/overflow-at-min',
    'XXXXXXXXXX',
    fontSize: 30,
    maxLines: 1,
    width: 50,
  ),
  _Case(
    'presets/fits-up-to-25',
    'XXXXXXXXXX',
    presetFontSizes: [30, 20, 10],
    maxLines: 1,
    width: 250,
  ),
  _Case(
    'presets/ample-room',
    'XXXX',
    presetFontSizes: [40, 20, 14],
    width: 1000,
    height: 1000,
  ),
  _Case(
    'presets/smallest',
    'XXXXX',
    presetFontSizes: [100, 50, 5],
    width: 20,
    height: 100,
  ),
  _Case(
    'maxLines/three-lines',
    'XXXXX XXXXX XXXXX',
    fontSize: 30,
    maxLines: 3,
    width: 100,
  ),
  _Case(
    'wrapWords/false-two-words',
    'XXXXX XXXXX',
    fontSize: 25,
    wrapWords: false,
    width: 100,
  ),
  _Case(
    'wrapWords/false-long-word',
    'XXXXXXXXXX XX',
    fontSize: 30,
    minFontSize: 1,
    maxLines: 3,
    wrapWords: false,
    width: 100,
  ),
  _Case(
    'strut/forced-two-lines',
    'Two words here',
    fontSize: 30,
    minFontSize: 1,
    maxLines: 2,
    strutStyle: StrutStyle(fontSize: 30, forceStrutHeight: true),
    width: 150,
    height: 40,
  ),
  _Case(
    'strut/forced-three-lines',
    'XXXX XXXX XXXX',
    fontSize: 20,
    maxLines: 3,
    strutStyle: StrutStyle(fontSize: 20, forceStrutHeight: true),
    width: 200,
    height: 100,
  ),
  _Case(
    'strut/not-forced',
    'XXXX XXXX XXXX',
    fontSize: 20,
    maxLines: 3,
    strutStyle: StrutStyle(fontSize: 24),
    width: 200,
    height: 100,
  ),
];

const _groupCase = _Case(
  'group/smallest-wins',
  'XXXXXX',
  fontSize: 60,
  minFontSize: 1,
  maxLines: 1,
);

class _Observed {
  _Observed(this.size, this.exceeded, this.bottom, [this.spans]);

  final double size;
  final bool exceeded;
  final double bottom;
  final List<double>? spans;

  @override
  String toString() {
    String n(double value) => double.parse(value.toStringAsFixed(4)).toString();
    final spanText =
        spans == null ? '' : ', spans: [${spans!.map(n).join(', ')}]';
    return '${n(size)}, ${n(bottom)}${exceeded ? ', exceeded: true' : ''}$spanText';
  }
}

class _Pin {
  const _Pin(
    this.id,
    this.constructor,
    this.scale,
    this.size,
    this.bottom, {
    this.exceeded = false,
    this.spans,
  });

  final String id;
  final String constructor;
  final String scale;
  final double size;
  final double bottom;
  final bool exceeded;
  final List<double>? spans;

  String get key => '$id|$constructor|$scale';
}

Future<_Observed> _observe(
  WidgetTester tester,
  _Case c,
  bool rich,
  TextScaler scaler,
) async {
  await pumpAutoSize(
    tester,
    c.build(rich: rich),
    width: c.width,
    height: c.height,
    textScaler: scaler,
  );
  expect(tester.takeException(), isNull);
  final paragraph = paragraphOf(tester);
  return _Observed(
    effectiveFontSize(tester),
    paragraph.didExceedMaxLines,
    textBottom(tester),
  );
}

Future<_Observed> _observeGroup(
    WidgetTester tester, bool rich, TextScaler scaler) async {
  final group = AutoSizeGroup();
  await pumpAutoSize(
    tester,
    Column(
      children: [
        SizedBox(
          width: 300,
          height: 100,
          child: _groupCase.build(
              rich: rich, key: const ValueKey('wide'), group: group),
        ),
        SizedBox(
          width: 150,
          height: 100,
          child: _groupCase.build(
              rich: rich, key: const ValueKey('narrow'), group: group),
        ),
      ],
    ),
    textScaler: scaler,
  );
  expect(tester.takeException(), isNull);
  final narrow = find.byKey(const ValueKey('narrow'));
  final wide = find.byKey(const ValueKey('wide'));
  expect(effectiveFontSize(tester, wide), effectiveFontSize(tester, narrow));
  return _Observed(
    effectiveFontSize(tester, narrow),
    paragraphOf(tester, narrow).didExceedMaxLines,
    textBottom(tester, narrow),
  );
}

Future<_Observed> _observeMixedSpans(
    WidgetTester tester, TextScaler scaler) async {
  await pumpAutoSize(
    tester,
    AutoSizeText.rich(
      TextSpan(
        children: [
          TextSpan(text: 'XX', style: TextStyle(fontSize: 10)),
          TextSpan(text: 'XX', style: TextStyle(fontSize: 30)),
        ],
      ),
      style: TextStyle(fontSize: 20),
    ),
    width: 1000,
    height: 1000,
    textScaler: scaler,
  );
  expect(tester.takeException(), isNull);
  return _Observed(
    effectiveFontSize(tester),
    paragraphOf(tester).didExceedMaxLines,
    textBottom(tester),
    spanFontSizes(tester),
  );
}

Future<_Observed> _observeSpanStyleRange(
    WidgetTester tester, TextScaler scaler) async {
  await pumpAutoSize(
    tester,
    AutoSizeText.rich(
      TextSpan(text: 'XXXXX', style: TextStyle(fontSize: 60)),
      maxLines: 1,
    ),
    width: 100,
    textScaler: scaler,
  );
  expect(tester.takeException(), isNull);
  return _Observed(
    effectiveFontSize(tester),
    paragraphOf(tester).didExceedMaxLines,
    textBottom(tester),
    spanFontSizes(tester),
  );
}

final Map<String, TextScaler> _allScales = {
  ...linearScales,
  ...nonlinearScales
};

void _expectPin(_Observed observed, _Pin pin) {
  expect(observed.size, closeTo(pin.size, 1e-3), reason: 'effective font size');
  expect(
    observed.bottom,
    closeTo(pin.bottom, _bottomTolerance),
    reason: 'text bottom',
  );
  expect(observed.exceeded, pin.exceeded, reason: 'didExceedMaxLines');
  if (pin.spans != null) {
    expect(observed.spans!.length, pin.spans!.length);
    for (var i = 0; i < pin.spans!.length; i++) {
      expect(observed.spans![i], closeTo(pin.spans![i], 1e-3),
          reason: 'span $i');
    }
  }
}

void main() {
  final pins = {for (final pin in _pins) pin.key: pin};
  final ids =
      <String, Future<_Observed> Function(WidgetTester, String, TextScaler)>{
    for (final c in _cases)
      c.id: (tester, constructor, scaler) =>
          _observe(tester, c, constructor == 'rich', scaler),
    _groupCase.id: (tester, constructor, scaler) =>
        _observeGroup(tester, constructor == 'rich', scaler),
    'rich/mixed-span-sizes': (tester, constructor, scaler) =>
        _observeMixedSpans(tester, scaler),
    'rich/range-from-widget-style': (tester, constructor, scaler) =>
        _observeSpanStyleRange(tester, scaler),
  };

  ids.forEach((id, observe) {
    final constructors = id.startsWith('rich/') ? ['rich'] : ['plain', 'rich'];
    for (final constructor in constructors) {
      _allScales.forEach((scaleName, scaler) {
        final frozen = scaleName == '1.0';
        final label = frozen ? 'frozen' : 'recorded';
        testWidgets('[$label] $id, $constructor, scale $scaleName',
            (tester) async {
          final observed = await observe(tester, constructor, scaler);
          final key = '$id|$constructor|$scaleName';
          if (_recording) {
            // Recording mode exists to print new rows; avoid_print flags it
            // once flutter_lints is enabled.
            // ignore: avoid_print
            print(
                "RECORD  _Pin('$id', '$constructor', '$scaleName', $observed),");
            return;
          }
          final pin = pins[key];
          expect(pin, isNotNull, reason: 'no pinned row for $key');
          _expectPin(observed, pin!);
        });
      });
    }
  });
}

const _pins = [
  _Pin('fits/ample-room', 'plain', '1.0', 20.0, 20.0),
  _Pin('fits/ample-room', 'plain', '1.3', 26.0, 26.0),
  _Pin('fits/ample-room', 'plain', '2.0', 40.0, 40.0),
  _Pin('fits/ample-room', 'plain', 'clamp', 30.0, 30.0),
  _Pin('fits/ample-room', 'plain', 'nonlinear', 40.0, 40.0),
  _Pin('fits/ample-room', 'plain', 'android14', 40.0, 40.0),
  _Pin('fits/ample-room', 'rich', '1.0', 20.0, 20.0),
  _Pin('fits/ample-room', 'rich', '1.3', 26.0, 26.0),
  _Pin('fits/ample-room', 'rich', '2.0', 40.0, 40.0),
  _Pin('fits/ample-room', 'rich', 'clamp', 30.0, 30.0),
  _Pin('fits/ample-room', 'rich', 'nonlinear', 40.0, 40.0),
  _Pin('fits/ample-room', 'rich', 'android14', 40.0, 40.0),
  _Pin('steps/one-line-min-6', 'plain', '1.0', 21.0, 21.0),
  _Pin('steps/one-line-min-6', 'plain', '1.3', 20.8, 21.0),
  _Pin('steps/one-line-min-6', 'plain', '2.0', 20.0, 20.0),
  _Pin('steps/one-line-min-6', 'plain', 'clamp', 21.0, 21.0),
  _Pin('steps/one-line-min-6', 'plain', 'nonlinear', 20.0, 20.0),
  _Pin('steps/one-line-min-6', 'plain', 'android14', 20.0, 20.0),
  _Pin('steps/one-line-min-6', 'rich', '1.0', 21.0, 21.0),
  _Pin('steps/one-line-min-6', 'rich', '1.3', 20.8, 21.0),
  _Pin('steps/one-line-min-6', 'rich', '2.0', 20.0, 20.0),
  _Pin('steps/one-line-min-6', 'rich', 'clamp', 21.0, 21.0),
  _Pin('steps/one-line-min-6', 'rich', 'nonlinear', 20.0, 20.0),
  _Pin('steps/one-line-min-6', 'rich', 'android14', 20.0, 20.0),
  _Pin('steps/one-line-default-min', 'plain', '1.0', 20.0, 20.0),
  _Pin('steps/one-line-default-min', 'plain', '1.3', 19.5, 20.0),
  _Pin('steps/one-line-default-min', 'plain', '2.0', 24.0, 24.0,
      exceeded: true),
  _Pin('steps/one-line-default-min', 'plain', 'clamp', 19.5, 20.0),
  _Pin('steps/one-line-default-min', 'plain', 'nonlinear', 24.0, 24.0,
      exceeded: true),
  _Pin('steps/one-line-default-min', 'plain', 'android14', 24.0, 24.0,
      exceeded: true),
  _Pin('steps/one-line-default-min', 'rich', '1.0', 20.0, 20.0),
  _Pin('steps/one-line-default-min', 'rich', '1.3', 19.5, 20.0),
  _Pin('steps/one-line-default-min', 'rich', '2.0', 24.0, 24.0, exceeded: true),
  _Pin('steps/one-line-default-min', 'rich', 'clamp', 19.5, 20.0),
  _Pin('steps/one-line-default-min', 'rich', 'nonlinear', 24.0, 24.0,
      exceeded: true),
  _Pin('steps/one-line-default-min', 'rich', 'android14', 24.0, 24.0,
      exceeded: true),
  _Pin('steps/two-lines-in-box', 'plain', '1.0', 20.0, 40.0),
  _Pin('steps/two-lines-in-box', 'plain', '1.3', 19.5, 40.0),
  _Pin('steps/two-lines-in-box', 'plain', '2.0', 20.0, 40.0),
  _Pin('steps/two-lines-in-box', 'plain', 'clamp', 19.5, 40.0),
  _Pin('steps/two-lines-in-box', 'plain', 'nonlinear', 20.0, 40.0),
  _Pin('steps/two-lines-in-box', 'plain', 'android14', 20.0, 40.0),
  _Pin('steps/two-lines-in-box', 'rich', '1.0', 20.0, 40.0),
  _Pin('steps/two-lines-in-box', 'rich', '1.3', 19.5, 40.0),
  _Pin('steps/two-lines-in-box', 'rich', '2.0', 20.0, 40.0),
  _Pin('steps/two-lines-in-box', 'rich', 'clamp', 19.5, 40.0),
  _Pin('steps/two-lines-in-box', 'rich', 'nonlinear', 20.0, 40.0),
  _Pin('steps/two-lines-in-box', 'rich', 'android14', 20.0, 40.0),
  _Pin('steps/height-bound', 'plain', '1.0', 30.0, 30.0),
  _Pin('steps/height-bound', 'plain', '1.3', 29.9, 30.0),
  _Pin('steps/height-bound', 'plain', '2.0', 30.0, 30.0),
  _Pin('steps/height-bound', 'plain', 'clamp', 30.0, 30.0),
  _Pin('steps/height-bound', 'plain', 'nonlinear', 30.0, 30.0),
  _Pin('steps/height-bound', 'plain', 'android14', 30.0, 30.0),
  _Pin('steps/height-bound', 'rich', '1.0', 30.0, 30.0),
  _Pin('steps/height-bound', 'rich', '1.3', 29.9, 30.0),
  _Pin('steps/height-bound', 'rich', '2.0', 30.0, 30.0),
  _Pin('steps/height-bound', 'rich', 'clamp', 30.0, 30.0),
  _Pin('steps/height-bound', 'rich', 'nonlinear', 30.0, 30.0),
  _Pin('steps/height-bound', 'rich', 'android14', 30.0, 30.0),
  _Pin('steps/no-max-lines-in-box', 'plain', '1.0', 20.0, 60.0),
  _Pin('steps/no-max-lines-in-box', 'plain', '1.3', 19.5, 60.0),
  _Pin('steps/no-max-lines-in-box', 'plain', '2.0', 24.0, 120.0),
  _Pin('steps/no-max-lines-in-box', 'plain', 'clamp', 19.5, 60.0),
  _Pin('steps/no-max-lines-in-box', 'plain', 'nonlinear', 24.0, 120.0),
  _Pin('steps/no-max-lines-in-box', 'plain', 'android14', 24.0, 120.0),
  _Pin('steps/no-max-lines-in-box', 'rich', '1.0', 20.0, 60.0),
  _Pin('steps/no-max-lines-in-box', 'rich', '1.3', 19.5, 60.0),
  _Pin('steps/no-max-lines-in-box', 'rich', '2.0', 24.0, 120.0),
  _Pin('steps/no-max-lines-in-box', 'rich', 'clamp', 19.5, 60.0),
  _Pin('steps/no-max-lines-in-box', 'rich', 'nonlinear', 24.0, 120.0),
  _Pin('steps/no-max-lines-in-box', 'rich', 'android14', 24.0, 120.0),
  _Pin('steps/word-breaks-without-height', 'plain', '1.0', 30.0, 60.0),
  _Pin('steps/word-breaks-without-height', 'plain', '1.3', 39.0, 117.0),
  _Pin('steps/word-breaks-without-height', 'plain', '2.0', 60.0, 300.0),
  _Pin('steps/word-breaks-without-height', 'plain', 'clamp', 45.0, 135.0),
  _Pin('steps/word-breaks-without-height', 'plain', 'nonlinear', 60.0, 300.0),
  _Pin('steps/word-breaks-without-height', 'plain', 'android14', 60.0, 300.0),
  _Pin('steps/word-breaks-without-height', 'rich', '1.0', 30.0, 60.0),
  _Pin('steps/word-breaks-without-height', 'rich', '1.3', 39.0, 117.0),
  _Pin('steps/word-breaks-without-height', 'rich', '2.0', 60.0, 300.0),
  _Pin('steps/word-breaks-without-height', 'rich', 'clamp', 45.0, 135.0),
  _Pin('steps/word-breaks-without-height', 'rich', 'nonlinear', 60.0, 300.0),
  _Pin('steps/word-breaks-without-height', 'rich', 'android14', 60.0, 300.0),
  _Pin('steps/granularity-10', 'plain', '1.0', 20.0, 20.0),
  _Pin('steps/granularity-10', 'plain', '1.3', 26.0, 26.0),
  _Pin('steps/granularity-10', 'plain', '2.0', 20.0, 20.0),
  _Pin('steps/granularity-10', 'plain', 'clamp', 15.0, 15.0),
  _Pin('steps/granularity-10', 'plain', 'nonlinear', 20.0, 20.0),
  _Pin('steps/granularity-10', 'plain', 'android14', 20.0, 20.0),
  _Pin('steps/granularity-10', 'rich', '1.0', 20.0, 20.0),
  _Pin('steps/granularity-10', 'rich', '1.3', 26.0, 26.0),
  _Pin('steps/granularity-10', 'rich', '2.0', 20.0, 20.0),
  _Pin('steps/granularity-10', 'rich', 'clamp', 15.0, 15.0),
  _Pin('steps/granularity-10', 'rich', 'nonlinear', 20.0, 20.0),
  _Pin('steps/granularity-10', 'rich', 'android14', 20.0, 20.0),
  _Pin('steps/granularity-0.5', 'plain', '1.0', 27.5, 28.0),
  _Pin('steps/granularity-0.5', 'plain', '1.3', 27.3, 27.0),
  _Pin('steps/granularity-0.5', 'plain', '2.0', 27.0, 27.0),
  _Pin('steps/granularity-0.5', 'plain', 'clamp', 27.75, 28.0),
  _Pin('steps/granularity-0.5', 'plain', 'nonlinear', 27.0, 27.0),
  _Pin('steps/granularity-0.5', 'plain', 'android14', 27.0, 27.0),
  _Pin('steps/granularity-0.5', 'rich', '1.0', 27.5, 28.0),
  _Pin('steps/granularity-0.5', 'rich', '1.3', 27.3, 27.0),
  _Pin('steps/granularity-0.5', 'rich', '2.0', 27.0, 27.0),
  _Pin('steps/granularity-0.5', 'rich', 'clamp', 27.75, 28.0),
  _Pin('steps/granularity-0.5', 'rich', 'nonlinear', 27.0, 27.0),
  _Pin('steps/granularity-0.5', 'rich', 'android14', 27.0, 27.0),
  _Pin('steps/fractional-style-size', 'plain', '1.0', 33.0, 33.0),
  _Pin('steps/fractional-style-size', 'plain', '1.3', 32.5, 33.0),
  _Pin('steps/fractional-style-size', 'plain', '2.0', 32.0, 32.0),
  _Pin('steps/fractional-style-size', 'plain', 'clamp', 33.0, 33.0),
  _Pin('steps/fractional-style-size', 'plain', 'nonlinear', 32.0, 32.0),
  _Pin('steps/fractional-style-size', 'plain', 'android14', 32.0, 32.0),
  _Pin('steps/fractional-style-size', 'rich', '1.0', 33.0, 33.0),
  _Pin('steps/fractional-style-size', 'rich', '1.3', 32.5, 33.0),
  _Pin('steps/fractional-style-size', 'rich', '2.0', 32.0, 32.0),
  _Pin('steps/fractional-style-size', 'rich', 'clamp', 33.0, 33.0),
  _Pin('steps/fractional-style-size', 'rich', 'nonlinear', 32.0, 32.0),
  _Pin('steps/fractional-style-size', 'rich', 'android14', 32.0, 32.0),
  _Pin('steps/max-font-size', 'plain', '1.0', 16.0, 16.0),
  _Pin('steps/max-font-size', 'plain', '1.3', 20.8, 21.0),
  _Pin('steps/max-font-size', 'plain', '2.0', 32.0, 32.0),
  _Pin('steps/max-font-size', 'plain', 'clamp', 24.0, 24.0),
  _Pin('steps/max-font-size', 'plain', 'nonlinear', 32.0, 32.0),
  _Pin('steps/max-font-size', 'plain', 'android14', 32.0, 32.0),
  _Pin('steps/max-font-size', 'rich', '1.0', 16.0, 16.0),
  _Pin('steps/max-font-size', 'rich', '1.3', 20.8, 21.0),
  _Pin('steps/max-font-size', 'rich', '2.0', 32.0, 32.0),
  _Pin('steps/max-font-size', 'rich', 'clamp', 24.0, 24.0),
  _Pin('steps/max-font-size', 'rich', 'nonlinear', 32.0, 32.0),
  _Pin('steps/max-font-size', 'rich', 'android14', 32.0, 32.0),
  _Pin('steps/overflow-at-min', 'plain', '1.0', 12.0, 12.0, exceeded: true),
  _Pin('steps/overflow-at-min', 'plain', '1.3', 15.6, 16.0, exceeded: true),
  _Pin('steps/overflow-at-min', 'plain', '2.0', 24.0, 24.0, exceeded: true),
  _Pin('steps/overflow-at-min', 'plain', 'clamp', 18.0, 18.0, exceeded: true),
  _Pin('steps/overflow-at-min', 'plain', 'nonlinear', 24.0, 24.0,
      exceeded: true),
  _Pin('steps/overflow-at-min', 'plain', 'android14', 24.0, 24.0,
      exceeded: true),
  _Pin('steps/overflow-at-min', 'rich', '1.0', 12.0, 12.0, exceeded: true),
  _Pin('steps/overflow-at-min', 'rich', '1.3', 15.6, 16.0, exceeded: true),
  _Pin('steps/overflow-at-min', 'rich', '2.0', 24.0, 24.0, exceeded: true),
  _Pin('steps/overflow-at-min', 'rich', 'clamp', 18.0, 18.0, exceeded: true),
  _Pin('steps/overflow-at-min', 'rich', 'nonlinear', 24.0, 24.0,
      exceeded: true),
  _Pin('steps/overflow-at-min', 'rich', 'android14', 24.0, 24.0,
      exceeded: true),
  _Pin('presets/fits-up-to-25', 'plain', '1.0', 20.0, 20.0),
  _Pin('presets/fits-up-to-25', 'plain', '1.3', 13.0, 13.0),
  _Pin('presets/fits-up-to-25', 'plain', '2.0', 20.0, 20.0),
  _Pin('presets/fits-up-to-25', 'plain', 'clamp', 15.0, 15.0),
  _Pin('presets/fits-up-to-25', 'plain', 'nonlinear', 20.0, 20.0),
  _Pin('presets/fits-up-to-25', 'plain', 'android14', 20.0, 20.0),
  _Pin('presets/fits-up-to-25', 'rich', '1.0', 20.0, 20.0),
  _Pin('presets/fits-up-to-25', 'rich', '1.3', 13.0, 13.0),
  _Pin('presets/fits-up-to-25', 'rich', '2.0', 20.0, 20.0),
  _Pin('presets/fits-up-to-25', 'rich', 'clamp', 15.0, 15.0),
  _Pin('presets/fits-up-to-25', 'rich', 'nonlinear', 20.0, 20.0),
  _Pin('presets/fits-up-to-25', 'rich', 'android14', 20.0, 20.0),
  _Pin('presets/ample-room', 'plain', '1.0', 40.0, 40.0),
  _Pin('presets/ample-room', 'plain', '1.3', 52.0, 52.0),
  _Pin('presets/ample-room', 'plain', '2.0', 80.0, 80.0),
  _Pin('presets/ample-room', 'plain', 'clamp', 60.0, 60.0),
  _Pin('presets/ample-room', 'plain', 'nonlinear', 80.0, 80.0),
  _Pin('presets/ample-room', 'plain', 'android14', 80.0, 80.0),
  _Pin('presets/ample-room', 'rich', '1.0', 40.0, 40.0),
  _Pin('presets/ample-room', 'rich', '1.3', 52.0, 52.0),
  _Pin('presets/ample-room', 'rich', '2.0', 80.0, 80.0),
  _Pin('presets/ample-room', 'rich', 'clamp', 60.0, 60.0),
  _Pin('presets/ample-room', 'rich', 'nonlinear', 80.0, 80.0),
  _Pin('presets/ample-room', 'rich', 'android14', 80.0, 80.0),
  _Pin('presets/smallest', 'plain', '1.0', 5.0, 10.0),
  _Pin('presets/smallest', 'plain', '1.3', 6.5, 14.0),
  _Pin('presets/smallest', 'plain', '2.0', 10.0, 30.0),
  _Pin('presets/smallest', 'plain', 'clamp', 7.5, 24.0),
  _Pin('presets/smallest', 'plain', 'nonlinear', 10.0, 30.0),
  _Pin('presets/smallest', 'plain', 'android14', 10.0, 30.0),
  _Pin('presets/smallest', 'rich', '1.0', 5.0, 10.0),
  _Pin('presets/smallest', 'rich', '1.3', 6.5, 14.0),
  _Pin('presets/smallest', 'rich', '2.0', 10.0, 30.0),
  _Pin('presets/smallest', 'rich', 'clamp', 7.5, 24.0),
  _Pin('presets/smallest', 'rich', 'nonlinear', 10.0, 30.0),
  _Pin('presets/smallest', 'rich', 'android14', 10.0, 30.0),
  _Pin('maxLines/three-lines', 'plain', '1.0', 20.0, 60.0),
  _Pin('maxLines/three-lines', 'plain', '1.3', 19.5, 60.0),
  _Pin('maxLines/three-lines', 'plain', '2.0', 24.0, 72.0, exceeded: true),
  _Pin('maxLines/three-lines', 'plain', 'clamp', 19.5, 60.0),
  _Pin('maxLines/three-lines', 'plain', 'nonlinear', 24.0, 72.0,
      exceeded: true),
  _Pin('maxLines/three-lines', 'plain', 'android14', 24.0, 72.0,
      exceeded: true),
  _Pin('maxLines/three-lines', 'rich', '1.0', 20.0, 60.0),
  _Pin('maxLines/three-lines', 'rich', '1.3', 19.5, 60.0),
  _Pin('maxLines/three-lines', 'rich', '2.0', 24.0, 72.0, exceeded: true),
  _Pin('maxLines/three-lines', 'rich', 'clamp', 19.5, 60.0),
  _Pin('maxLines/three-lines', 'rich', 'nonlinear', 24.0, 72.0, exceeded: true),
  _Pin('maxLines/three-lines', 'rich', 'android14', 24.0, 72.0, exceeded: true),
  _Pin('wrapWords/false-two-words', 'plain', '1.0', 20.0, 40.0),
  _Pin('wrapWords/false-two-words', 'plain', '1.3', 19.5, 40.0),
  _Pin('wrapWords/false-two-words', 'plain', '2.0', 24.0, 96.0),
  _Pin('wrapWords/false-two-words', 'plain', 'clamp', 19.5, 40.0),
  _Pin('wrapWords/false-two-words', 'plain', 'nonlinear', 24.0, 96.0),
  _Pin('wrapWords/false-two-words', 'plain', 'android14', 24.0, 96.0),
  _Pin('wrapWords/false-two-words', 'rich', '1.0', 20.0, 40.0),
  _Pin('wrapWords/false-two-words', 'rich', '1.3', 19.5, 40.0),
  _Pin('wrapWords/false-two-words', 'rich', '2.0', 24.0, 96.0),
  _Pin('wrapWords/false-two-words', 'rich', 'clamp', 19.5, 40.0),
  _Pin('wrapWords/false-two-words', 'rich', 'nonlinear', 24.0, 96.0),
  _Pin('wrapWords/false-two-words', 'rich', 'android14', 24.0, 96.0),
  _Pin('wrapWords/false-long-word', 'plain', '1.0', 10.0, 20.0),
  _Pin('wrapWords/false-long-word', 'plain', '1.3', 9.1, 18.0),
  _Pin('wrapWords/false-long-word', 'plain', '2.0', 10.0, 20.0),
  _Pin('wrapWords/false-long-word', 'plain', 'clamp', 9.0, 18.0),
  _Pin('wrapWords/false-long-word', 'plain', 'nonlinear', 10.0, 20.0),
  _Pin('wrapWords/false-long-word', 'plain', 'android14', 10.0, 20.0),
  _Pin('wrapWords/false-long-word', 'rich', '1.0', 10.0, 20.0),
  _Pin('wrapWords/false-long-word', 'rich', '1.3', 9.1, 18.0),
  _Pin('wrapWords/false-long-word', 'rich', '2.0', 10.0, 20.0),
  _Pin('wrapWords/false-long-word', 'rich', 'clamp', 9.0, 18.0),
  _Pin('wrapWords/false-long-word', 'rich', 'nonlinear', 10.0, 20.0),
  _Pin('wrapWords/false-long-word', 'rich', 'android14', 10.0, 20.0),
  // Known bug: the plain constructor measures the strut scaled to the candidate
  // size but renders it at full size, so the glyphs end at 56.5 in a 40 px
  // box. Fixing the strut changes this frozen row; that fix needs a changelog
  // entry.
  _Pin('strut/forced-two-lines', 'plain', '1.0', 16.0, 56.5),
  _Pin('strut/forced-two-lines', 'plain', '1.3', 15.6, 56.4),
  _Pin('strut/forced-two-lines', 'plain', '2.0', 16.0, 56.5),
  _Pin('strut/forced-two-lines', 'plain', 'clamp', 16.5, 56.625),
  _Pin('strut/forced-two-lines', 'plain', 'nonlinear', 16.0, 56.5),
  _Pin('strut/forced-two-lines', 'plain', 'android14', 16.0, 56.5),
  _Pin('strut/forced-two-lines', 'rich', '1.0', 16.0, 32.0),
  _Pin('strut/forced-two-lines', 'rich', '1.3', 15.6, 32.0),
  _Pin('strut/forced-two-lines', 'rich', '2.0', 16.0, 32.0),
  _Pin('strut/forced-two-lines', 'rich', 'clamp', 16.5, 34.0),
  _Pin('strut/forced-two-lines', 'rich', 'nonlinear', 16.0, 32.0),
  _Pin('strut/forced-two-lines', 'rich', 'android14', 16.0, 32.0),
  _Pin('strut/forced-three-lines', 'plain', '1.0', 20.0, 40.0),
  _Pin('strut/forced-three-lines', 'plain', '1.3', 26.0, 61.5),
  _Pin('strut/forced-three-lines', 'plain', '2.0', 32.0, 63.0),
  _Pin('strut/forced-three-lines', 'plain', 'clamp', 30.0, 62.5),
  _Pin('strut/forced-three-lines', 'plain', 'nonlinear', 32.0, 63.0),
  _Pin('strut/forced-three-lines', 'plain', 'android14', 32.0, 63.0),
  _Pin('strut/forced-three-lines', 'rich', '1.0', 20.0, 40.0),
  _Pin('strut/forced-three-lines', 'rich', '1.3', 26.0, 78.0),
  _Pin('strut/forced-three-lines', 'rich', '2.0', 32.0, 96.0),
  _Pin('strut/forced-three-lines', 'rich', 'clamp', 30.0, 90.0),
  _Pin('strut/forced-three-lines', 'rich', 'nonlinear', 32.0, 96.0),
  _Pin('strut/forced-three-lines', 'rich', 'android14', 32.0, 96.0),
  _Pin('strut/not-forced', 'plain', '1.0', 20.0, 47.0),
  _Pin('strut/not-forced', 'plain', '1.3', 26.0, 78.0),
  _Pin('strut/not-forced', 'plain', '2.0', 26.0, 78.0),
  _Pin('strut/not-forced', 'plain', 'clamp', 27.0, 81.0),
  _Pin('strut/not-forced', 'plain', 'nonlinear', 26.0, 78.0),
  _Pin('strut/not-forced', 'plain', 'android14', 26.0, 78.0),
  _Pin('strut/not-forced', 'rich', '1.0', 20.0, 47.0),
  _Pin('strut/not-forced', 'rich', '1.3', 26.0, 91.7),
  _Pin('strut/not-forced', 'rich', '2.0', 26.0, 91.7),
  _Pin('strut/not-forced', 'rich', 'clamp', 27.0, 94.65),
  _Pin('strut/not-forced', 'rich', 'nonlinear', 26.0, 91.7),
  _Pin('strut/not-forced', 'rich', 'android14', 26.0, 91.7),
  _Pin('group/smallest-wins', 'plain', '1.0', 25.0, 25.0),
  _Pin('group/smallest-wins', 'plain', '1.3', 24.7, 25.0),
  _Pin('group/smallest-wins', 'plain', '2.0', 24.0, 24.0),
  _Pin('group/smallest-wins', 'plain', 'clamp', 24.0, 24.0),
  _Pin('group/smallest-wins', 'plain', 'nonlinear', 24.0, 24.0),
  _Pin('group/smallest-wins', 'plain', 'android14', 24.0, 24.0),
  _Pin('group/smallest-wins', 'rich', '1.0', 25.0, 25.0),
  _Pin('group/smallest-wins', 'rich', '1.3', 24.7, 25.0),
  _Pin('group/smallest-wins', 'rich', '2.0', 24.0, 24.0),
  _Pin('group/smallest-wins', 'rich', 'clamp', 24.0, 24.0),
  _Pin('group/smallest-wins', 'rich', 'nonlinear', 24.0, 24.0),
  _Pin('group/smallest-wins', 'rich', 'android14', 24.0, 24.0),
  _Pin('rich/mixed-span-sizes', 'rich', '1.0', 20.0, 30.0, spans: [10.0, 30.0]),
  _Pin('rich/mixed-span-sizes', 'rich', '1.3', 26.0, 39.0, spans: [13.0, 39.0]),
  _Pin('rich/mixed-span-sizes', 'rich', '2.0', 40.0, 60.0, spans: [20.0, 60.0]),
  _Pin('rich/mixed-span-sizes', 'rich', 'clamp', 30.0, 45.0,
      spans: [15.0, 45.0]),
  _Pin('rich/mixed-span-sizes', 'rich', 'nonlinear', 40.0, 60.0,
      spans: [20.0, 60.0]),
  _Pin('rich/mixed-span-sizes', 'rich', 'android14', 40.0, 60.0,
      spans: [20.0, 60.0]),
  _Pin('rich/range-from-widget-style', 'rich', '1.0', 12.0, 51.0,
      exceeded: true, spans: [51.4286]),
  _Pin('rich/range-from-widget-style', 'rich', '1.3', 15.6, 67.0,
      exceeded: true, spans: [66.8571]),
  _Pin('rich/range-from-widget-style', 'rich', '2.0', 24.0, 103.0,
      exceeded: true, spans: [102.8571]),
  _Pin('rich/range-from-widget-style', 'rich', 'clamp', 18.0, 77.0,
      exceeded: true, spans: [77.1429]),
  _Pin('rich/range-from-widget-style', 'rich', 'nonlinear', 24.0, 103.0,
      exceeded: true, spans: [102.8571]),
  _Pin('rich/range-from-widget-style', 'rich', 'android14', 24.0, 103.0,
      exceeded: true, spans: [102.8571]),
];
