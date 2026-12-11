import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

const _text = 'XXXX';
const _message = 'The style fontSize must be finite.';

/// How the non-finite size reaches the widget.
enum _Source { style, defaultTextStyle }

Widget _autoSizeText({
  required double fontSize,
  required _Source source,
  required bool rich,
  double maxFontSize = double.infinity,
  List<double>? presetFontSizes,
}) {
  final style = TextStyle(fontSize: fontSize);
  final widgetStyle = source == _Source.style ? style : null;
  final autoSizeText = rich
      ? AutoSizeText.rich(
          const TextSpan(text: _text),
          style: widgetStyle,
          maxLines: 1,
          maxFontSize: maxFontSize,
          presetFontSizes: presetFontSizes,
        )
      : AutoSizeText(
          _text,
          style: widgetStyle,
          maxLines: 1,
          maxFontSize: maxFontSize,
          presetFontSizes: presetFontSizes,
        );
  return source == _Source.defaultTextStyle
      ? DefaultTextStyle(style: style, child: autoSizeText)
      : autoSizeText;
}

/// The message of every error reported while [child] is pumped, or the
/// first line of the error where it has no message.
Future<List<Object?>> _errorsWhilePumping(
  WidgetTester tester,
  Widget child,
) async {
  final errors = await collectErrors(
    () => pumpAutoSize(tester, child, width: 200, height: 100),
  );
  return [
    for (final error in errors)
      switch (error.exception) {
        AssertionError(:final message?) => message,
        _ => error.exceptionAsString().split('\n').first,
      },
  ];
}

void main() {
  // Asserts are always compiled into flutter_test, so the release fallback
  // cannot be pumped here: without asserts a non-finite size is meant to fit
  // like a style without a fontSize (14), which keeps the search finite.
  const nonFinite = {'infinity': double.infinity, 'NaN': double.nan};

  group('a non-finite style fontSize', () {
    nonFinite.forEach((name, fontSize) {
      for (final source in _Source.values) {
        for (final rich in [false, true]) {
          final kind = rich ? '.rich' : 'plain';
          final from =
              source == _Source.style ? 'the style' : 'a DefaultTextStyle';

          testWidgets(
              '$name from $from asserts with a package message '
              '($kind)', (tester) async {
            // https://github.com/simc/auto_size_text/issues/151
            final messages = await _errorsWhilePumping(
              tester,
              _autoSizeText(fontSize: fontSize, source: source, rich: rich),
            );
            expect(messages, [_message]);
          });

          testWidgets(
              '$name from $from asserts with a finite maxFontSize '
              '($kind)', (tester) async {
            // https://github.com/simc/auto_size_text/issues/151
            final messages = await _errorsWhilePumping(
              tester,
              _autoSizeText(
                fontSize: fontSize,
                source: source,
                rich: rich,
                maxFontSize: 30,
              ),
            );
            expect(messages, [_message]);
          });
        }
      }

      testWidgets('$name asserts with presetFontSizes', (tester) async {
        // https://github.com/simc/auto_size_text/issues/151
        final messages = await _errorsWhilePumping(
          tester,
          _autoSizeText(
            fontSize: fontSize,
            source: _Source.style,
            rich: false,
            presetFontSizes: const [30, 20, 10],
          ),
        );
        expect(messages, [_message]);
      });
    });
  });

  group('a finite style fontSize is fitted as before', () {
    for (final rich in [false, true]) {
      final kind = rich ? '.rich' : 'plain';

      testWidgets('with room to spare ($kind)', (tester) async {
        await pumpAutoSize(
          tester,
          _autoSizeText(fontSize: 20, source: _Source.style, rich: rich),
          width: 200,
          height: 100,
        );
        expect(tester.takeException(), isNull);
        expect(effectiveFontSize(tester), 20);
      });

      testWidgets('when it has to shrink a large size ($kind)', (tester) async {
        await pumpAutoSize(
          tester,
          _autoSizeText(fontSize: 100000, source: _Source.style, rich: rich),
          width: 210,
          height: 100,
        );
        expect(tester.takeException(), isNull);
        expect(effectiveFontSize(tester), closeTo(52, 1e-9));
      });

      testWidgets(
          'when the widget style overrides a non-finite '
          'DefaultTextStyle ($kind)', (tester) async {
        // https://github.com/simc/auto_size_text/issues/151
        await pumpAutoSize(
          tester,
          DefaultTextStyle(
            style: const TextStyle(fontSize: double.infinity),
            child: _autoSizeText(
              fontSize: 20,
              source: _Source.style,
              rich: rich,
            ),
          ),
          width: 200,
          height: 100,
        );
        expect(tester.takeException(), isNull);
        expect(effectiveFontSize(tester), 20);
      });
    }

    testWidgets('without a fontSize, at the 14 default', (tester) async {
      await pumpAutoSize(
        tester,
        AutoSizeText(_text, maxLines: 1),
        width: 200,
        height: 100,
      );
      expect(tester.takeException(), isNull);
      expect(effectiveFontSize(tester), 14);
    });
  });
}
