import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump.dart';

// Selecting AutoSizeText works through SelectionArea, like any Text
// (simc/auto_size_text#49, simc/auto_size_text#107).

Future<SelectedContent? Function()> _pumpSelectable(
  WidgetTester tester,
  Widget text,
) async {
  SelectedContent? content;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: SelectionArea(
              onSelectionChanged: (value) => content = value,
              child: text,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return () => content;
}

Offset _glyphCenter(WidgetTester tester, int index) {
  final paragraph = paragraphOf(tester);
  final box = paragraph
      .getBoxesForSelection(
        TextSelection(baseOffset: index, extentOffset: index + 1),
      )
      .single;
  return paragraph.localToGlobal(box.toRect().center);
}

Future<void> _expectSelectable(WidgetTester tester, Widget text) async {
  final selected = await _pumpSelectable(tester, text);

  await tester.longPressAt(_glyphCenter(tester, 7));
  await tester.pumpAndSettle();
  expect(selected()?.plainText, 'me');

  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
  expect(selected()?.plainText, 'select me please');

  await tester.tapAt(const Offset(10, 10));
  await tester.pumpAndSettle();

  final gesture = await tester.startGesture(
    _glyphCenter(tester, 0) - const Offset(6, 0),
    kind: PointerDeviceKind.mouse,
  );
  await tester.pump();
  await gesture.moveTo(_glyphCenter(tester, 15) + const Offset(6, 0));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
  expect(selected()?.plainText, 'select me please');

  expect(tester.takeException(), isNull);
}

void main() {
  group('AutoSizeText in a SelectionArea', () {
    testWidgets('selects a word, everything, and a mouse drag', (tester) async {
      await _expectSelectable(
        tester,
        AutoSizeText('select me please', maxLines: 1),
      );
    });

    testWidgets('selects across the spans of .rich', (tester) async {
      await _expectSelectable(
        tester,
        AutoSizeText.rich(
          TextSpan(
            text: 'select ',
            children: [
              TextSpan(
                text: 'me please',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          maxLines: 1,
        ),
      );
    });
  });
}
