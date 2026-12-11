import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

const _width = 300.0;
const _height = 200.0;

/// The tree from simc/auto_size_text#142, with [space] after `FAVOURITE`.
Widget _issueText(String space, {required bool rich}) {
  final text = 'FAVOURITE${space}ENERGY CONTROL';
  const style = TextStyle(fontSize: 32);
  return rich
      ? AutoSizeText.rich(
          TextSpan(text: text),
          wrapWords: false,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: style,
        )
      : AutoSizeText(
          text,
          wrapWords: false,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: style,
        );
}

/// The tops of the lines that the characters in [start, end) are painted on.
Set<double> _lineTops(WidgetTester tester, int start, int end) =>
    paragraphOf(tester)
        .getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: end),
        )
        .map((box) => box.top)
        .toSet();

void main() {
  // The test font draws letters, U+00A0 and U+2007 1 em wide, and U+202F and
  // U+2009 about 0.2 em wide. The joined word `FAVOURITE ENERGY` has to fit
  // one 300 px line: 16 em fits at 18 but not at 19, 15.2 em fits at 19 but
  // not at 20.
  const nonBreaking = {
    'U+00A0 no-break space': ('\u00A0', 18.0),
    'U+2007 figure space': ('\u2007', 18.0),
    'U+202F narrow no-break space': ('\u202F', 19.0),
  };
  const joinedWordLength = 'FAVOURITE ENERGY'.length;

  group('with wrapWords: false', () {
    for (final rich in [false, true]) {
      final kind = rich ? '.rich' : 'plain';

      nonBreaking.forEach((name, spec) {
        final (space, fontSize) = spec;

        testWidgets('a $name keeps the words together ($kind)', (tester) async {
          // https://github.com/simc/auto_size_text/issues/142
          await pumpAutoSize(
            tester,
            _issueText(space, rich: rich),
            width: _width,
            height: _height,
          );

          expect(tester.takeException(), isNull);
          expect(effectiveFontSize(tester), fontSize);
          expect(
            _lineTops(tester, 0, joinedWordLength),
            hasLength(1),
            reason: 'the joined word is broken across lines',
          );
          expect(paragraphOf(tester).didExceedMaxLines, isFalse);
          expect(textBottom(tester), 2 * fontSize);
        });
      });

      testWidgets('a U+2009 thin space still breaks ($kind)', (tester) async {
        // https://github.com/simc/auto_size_text/issues/142
        await pumpAutoSize(
          tester,
          _issueText('\u2009', rich: rich),
          width: _width,
          height: _height,
        );

        // Measured as one word, `FAVOURITE ENERGY` would cap the size at 19;
        // as two, the longer line `ENERGY CONTROL` (14 em) allows 21.
        expect(tester.takeException(), isNull);
        expect(effectiveFontSize(tester), 21);
        expect(
          _lineTops(tester, 0, 'FAVOURITE'.length),
          isNot(_lineTops(tester, 'FAVOURITE '.length, joinedWordLength)),
          reason: 'the line breaks at the thin space',
        );
        expect(paragraphOf(tester).didExceedMaxLines, isFalse);
        expect(textBottom(tester), 2 * 21);
      });
    }
  });
}
