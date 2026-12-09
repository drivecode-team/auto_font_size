import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

class _LanguagePicker extends StatefulWidget {
  @override
  _LanguagePickerState createState() => _LanguagePickerState();
}

class _LanguagePickerState extends State<_LanguagePicker> {
  String selected = 'Deutsch';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButton<String>(
          value: selected,
          items: ['Deutsch', 'English', 'Українська']
              .map(
                (language) => DropdownMenuItem(
                  value: language,
                  child: AutoSizeText(language, maxLines: 1),
                ),
              )
              .toList(),
          onChanged: (language) => setState(() => selected = language!),
        ),
        TextField(),
      ],
    );
  }
}

void main() {
  group('AutoSizeText in a DropdownButton', () {
    testWidgets('survives open, select, dismiss and typing elsewhere',
        (tester) async {
      // https://github.com/simc/auto_size_text/issues/52
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: _LanguagePicker())),
      );

      await tester.tap(find.text('Deutsch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .state<_LanguagePickerState>(find.byType(_LanguagePicker))
            .selected,
        'English',
      );

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(780, 580));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'hello');
      await tester.pumpAndSettle();

      expect(find.text('hello'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shrinks inside a narrow expanded button', (tester) async {
      // https://github.com/simc/auto_size_text/issues/52
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 120,
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: 'Українська мова',
                  items: [
                    DropdownMenuItem(
                      value: 'Українська мова',
                      child: AutoSizeText(
                        'Українська мова',
                        minFontSize: 4,
                        maxLines: 1,
                      ),
                    ),
                  ],
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      final paragraph = paragraphOf(tester);

      expect(tester.takeException(), isNull);
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(paragraph.text.style!.fontSize, lessThan(16));
    });
  });
}
