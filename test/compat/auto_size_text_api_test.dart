import 'package:auto_font_size/auto_font_size.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

Text textOf(WidgetTester tester) => tester.widget<Text>(find.byType(Text));

double renderedScaleOf(WidgetTester tester) =>
    paragraphOf(tester).textScaler.scale(1);

Object? assertionMessage(WidgetTester tester) {
  final exception = tester.takeException();
  expect(exception, isAssertionError);
  return (exception as AssertionError).message;
}

void main() {
  // The compatibility contract: these tests use the API the way apps written
  // for auto_size_text 3.0.0 do. Changing one to make a change pass means the
  // change breaks those apps.
  group('AutoSizeText', () {
    group('data', () {
      testWidgets('is rendered by a Text found by type and by text',
          (tester) async {
        await pumpAutoSize(tester, AutoSizeText('Some Text'));

        expect(find.byType(Text), findsOneWidget);
        expect(find.text('Some Text'), findsOneWidget);
        expect(textOf(tester).data, 'Some Text');
        expect(tester.takeException(), isNull);
      });

      testWidgets('is exposed as a field, with textSpan null', (tester) async {
        final widget = AutoSizeText('Some Text');

        expect(widget.data, 'Some Text');
        expect(widget.textSpan, isNull);
      });
    });

    group('textSpan', () {
      testWidgets('is rendered by Text.rich with the same span',
          (tester) async {
        const span = TextSpan(text: 'Some Text');
        await pumpAutoSize(tester, AutoSizeText.rich(span));

        expect(find.byType(Text), findsOneWidget);
        expect(find.text('Some Text'), findsOneWidget);
        expect(textOf(tester).data, isNull);
        expect(textOf(tester).textSpan, same(span));
      });

      testWidgets('is exposed as a field, with data null', (tester) async {
        const span = TextSpan(text: 'Some Text');
        final widget = AutoSizeText.rich(span);

        expect(widget.textSpan, same(span));
        expect(widget.data, isNull);
      });
    });

    group('key', () {
      testWidgets('identifies the AutoSizeText', (tester) async {
        const key = ValueKey('auto');
        await pumpAutoSize(tester, AutoSizeText('Some Text', key: key));
        expect(tester.widget(find.byKey(key)), isA<AutoSizeText>());

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(TextSpan(text: 'Some Text'), key: key),
        );
        expect(tester.widget(find.byKey(key)), isA<AutoSizeText>());
      });
    });

    group('textKey', () {
      testWidgets('finds the built Text', (tester) async {
        const textKey = ValueKey('text');
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', textKey: textKey),
        );
        expect(tester.widget(find.byKey(textKey)), isA<Text>());
        expect(tester.widget<Text>(find.byKey(textKey)).data, 'Some Text');
      });

      testWidgets('finds the built Text.rich', (tester) async {
        const textKey = ValueKey('text');
        await pumpAutoSize(
          tester,
          AutoSizeText.rich(TextSpan(text: 'Some Text'), textKey: textKey),
        );
        expect(tester.widget(find.byKey(textKey)), isA<Text>());
      });

      testWidgets('finds the Text that renders the fitted size',
          (tester) async {
        const textKey = ValueKey('text');
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXX',
            textKey: textKey,
            style: TextStyle(fontSize: 30),
            maxLines: 1,
          ),
          width: 100,
        );
        expect(effectiveFontSize(tester, find.byKey(textKey)), 20);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'XXXXX'),
            textKey: textKey,
            style: TextStyle(fontSize: 30),
            maxLines: 1,
          ),
          width: 100,
        );
        expect(effectiveFontSize(tester, find.byKey(textKey)), 20);
      });
    });

    group('widget tree', () {
      // Apps find the built Text by type, by textKey and through the
      // LayoutBuilder in their tests, so each must stay exactly one per
      // AutoSizeText.
      testWidgets(
          'has one LayoutBuilder, one Text and one textKey per AutoSizeText',
          (tester) async {
        const textKeys = [
          ValueKey('plain'),
          ValueKey('rich'),
          ValueKey('grouped'),
        ];
        await pumpAutoSize(
          tester,
          Column(
            children: [
              AutoSizeText('Plain text', textKey: textKeys[0]),
              AutoSizeText.rich(
                TextSpan(text: 'Rich text'),
                textKey: textKeys[1],
              ),
              AutoSizeText(
                'Grouped text',
                textKey: textKeys[2],
                group: AutoSizeGroup(),
              ),
            ],
          ),
          width: 300,
        );

        final autoSizeTexts = find.byType(AutoSizeText).evaluate().toList();
        expect(autoSizeTexts, hasLength(3));
        for (final (index, element) in autoSizeTexts.indexed) {
          final autoSizeText = find.byWidget(element.widget);
          for (final finder in [
            find.byType(LayoutBuilder),
            find.byType(Text),
            find.byKey(textKeys[index]),
          ]) {
            expect(
              find.descendant(of: autoSizeText, matching: finder),
              findsOneWidget,
            );
          }
        }
        expect(find.byType(LayoutBuilder), findsNWidgets(3));
        expect(find.byType(Text), findsNWidgets(3));
        expect(tester.takeException(), isNull);
      });
    });

    group('style', () {
      testWidgets('sets the font size and reaches the paragraph',
          (tester) async {
        const color = Color(0xFF00AA00);
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'Some Text',
            style: TextStyle(fontSize: 34, color: color),
          ),
        );

        expect(textOf(tester).style!.fontSize, 34);
        expect(effectiveFontSize(tester), 34);
        expect(paragraphOf(tester).text.style!.color, color);
      });

      testWidgets('sets the reference size of .rich', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'Some Text'),
            style: TextStyle(fontSize: 35),
          ),
        );

        expect(textOf(tester).style!.fontSize, 35);
        expect(effectiveFontSize(tester), 35);
      });

      testWidgets('merges with DefaultTextStyle and takes its settings',
          (tester) async {
        const color = Color(0xFFFFEB3B);
        await pumpAutoSize(
          tester,
          DefaultTextStyle(
            style: TextStyle(fontSize: 20, color: color),
            textAlign: TextAlign.right,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            maxLines: 17,
            child: AutoSizeText('AutoSizeText Test'),
          ),
        );
        final richText = tester.widget<RichText>(find.byType(RichText));

        expect(textOf(tester).style!.fontSize, 20);
        expect(textOf(tester).style!.color, color);
        expect(richText.textAlign, TextAlign.right);
        expect(richText.softWrap, false);
        expect(richText.overflow, TextOverflow.ellipsis);
        expect(richText.maxLines, 17);
      });

      testWidgets('replaces DefaultTextStyle when inherit is false',
          (tester) async {
        await pumpAutoSize(
          tester,
          DefaultTextStyle(
            style: TextStyle(fontSize: 20, color: Color(0xFFFFEB3B)),
            child: AutoSizeText(
              'Some Text',
              style: TextStyle(inherit: false, fontSize: 18),
            ),
          ),
        );

        expect(effectiveFontSize(tester), 18);
        expect(textOf(tester).style!.color, isNull);
      });

      testWidgets('without a font size means 14', (tester) async {
        await pumpAutoSize(tester, AutoSizeText('Some Text'));
        expect(textOf(tester).style!.fontSize, 14);
        expect(effectiveFontSize(tester), 14);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(TextSpan(text: 'Some Text')),
        );
        expect(textOf(tester).style!.fontSize, 14);
        expect(effectiveFontSize(tester), 14);
      });
    });

    group('strutStyle', () {
      testWidgets('is passed to the built Text', (tester) async {
        const strut = StrutStyle(fontSize: 20);
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', strutStyle: strut),
        );
        expect(textOf(tester).strutStyle, same(strut));

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(TextSpan(text: 'Some Text'), strutStyle: strut),
        );
        expect(textOf(tester).strutStyle, same(strut));
      });
    });

    group('minFontSize', () {
      testWidgets('is the smallest size used', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'AutoSizeText Test',
            style: TextStyle(fontSize: 25),
            minFontSize: 15,
          ),
          width: 10,
          height: 10,
        );
        expect(effectiveFontSize(tester), 15);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'AutoSizeText Test'),
            style: TextStyle(fontSize: 25),
            minFontSize: 15,
          ),
          width: 10,
          height: 10,
        );
        expect(effectiveFontSize(tester), 15);
      });

      testWidgets('defaults to 12', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXXXXXXX',
            style: TextStyle(fontSize: 30),
            maxLines: 1,
          ),
          width: 50,
        );
        expect(effectiveFontSize(tester), 12);
        expect(paragraphOf(tester).didExceedMaxLines, isTrue);
      });
    });

    group('maxFontSize', () {
      testWidgets('caps an inherited size', (tester) async {
        await pumpAutoSize(
          tester,
          DefaultTextStyle(
            style: TextStyle(fontSize: 30),
            child: AutoSizeText('AutoSizeText Test', maxFontSize: 20),
          ),
        );
        expect(effectiveFontSize(tester), 20);

        await pumpAutoSize(
          tester,
          DefaultTextStyle(
            style: TextStyle(fontSize: 30),
            child: AutoSizeText.rich(
              TextSpan(text: 'AutoSizeText Test'),
              maxFontSize: 20,
            ),
          ),
        );
        expect(effectiveFontSize(tester), 20);
      });

      testWidgets('does not enlarge a smaller style', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'AutoSizeText Test',
            style: TextStyle(fontSize: 20),
            maxFontSize: 30,
          ),
        );
        expect(effectiveFontSize(tester), 20);
      });
    });

    group('stepGranularity', () {
      testWidgets('limits the sizes to multiples of the step', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXX',
            style: TextStyle(fontSize: 40),
            minFontSize: 10,
            stepGranularity: 10,
            maxLines: 1,
          ),
          width: 140,
        );
        expect(effectiveFontSize(tester), 20);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'XXXXX'),
            style: TextStyle(fontSize: 40),
            minFontSize: 10,
            stepGranularity: 10,
            maxLines: 1,
          ),
          width: 140,
        );
        expect(effectiveFontSize(tester), 20);
      });

      testWidgets('accepts fractional steps', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXX',
            style: TextStyle(fontSize: 40),
            minFontSize: 10,
            stepGranularity: 0.5,
            maxLines: 1,
          ),
          width: 139,
        );
        expect(effectiveFontSize(tester), 27.5);
      });

      testWidgets('keeps a fractional style size that fits', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXXX',
            style: TextStyle(fontSize: 33.5),
            maxLines: 1,
          ),
          width: 201,
          height: 40,
        );
        expect(effectiveFontSize(tester), 33.5);
      });
    });

    group('presetFontSizes', () {
      testWidgets('picks the largest preset that fits', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('XXXXX', presetFontSizes: [100, 50, 5]),
          width: 300,
          height: 100,
        );
        expect(effectiveFontSize(tester), 50);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'XXXXX'),
            presetFontSizes: [100, 50, 5],
          ),
          width: 300,
          height: 100,
        );
        expect(effectiveFontSize(tester), 50);
      });

      testWidgets('ignores minFontSize, maxFontSize and stepGranularity',
          (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXX',
            presetFontSizes: [100, 50, 5],
            minFontSize: 60,
            maxFontSize: 70,
            stepGranularity: 7,
          ),
          width: 300,
          height: 100,
        );
        expect(effectiveFontSize(tester), 50);
      });

      testWidgets('falls back to the smallest preset', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('XXXXX', presetFontSizes: [100, 50, 5]),
          width: 20,
          height: 100,
        );
        expect(effectiveFontSize(tester), 5);
      });
    });

    group('group', () {
      testWidgets('gives every member the smallest member size',
          (tester) async {
        final group = AutoSizeGroup();
        await pumpAutoSize(
          tester,
          Column(
            children: [
              SizedBox(
                width: 300,
                height: 100,
                child: AutoSizeText(
                  'XXXXXX',
                  key: ValueKey('wide'),
                  style: TextStyle(fontSize: 60),
                  minFontSize: 1,
                  maxLines: 1,
                  group: group,
                ),
              ),
              SizedBox(
                width: 150,
                height: 100,
                child: AutoSizeText.rich(
                  TextSpan(text: 'XXXXXX'),
                  key: ValueKey('narrow'),
                  style: TextStyle(fontSize: 60),
                  minFontSize: 1,
                  maxLines: 1,
                  group: group,
                ),
              ),
            ],
          ),
        );

        expect(effectiveFontSize(tester, find.byKey(ValueKey('wide'))), 25);
        expect(effectiveFontSize(tester, find.byKey(ValueKey('narrow'))), 25);
      });
    });

    group('textAlign', () {
      testWidgets('is passed to the built Text', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', textAlign: TextAlign.center),
        );
        expect(textOf(tester).textAlign, TextAlign.center);
        expect(paragraphOf(tester).textAlign, TextAlign.center);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'Some Text'),
            textAlign: TextAlign.center,
          ),
        );
        expect(paragraphOf(tester).textAlign, TextAlign.center);
      });
    });

    group('textDirection', () {
      testWidgets('is passed to the built Text', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', textDirection: TextDirection.rtl),
        );
        expect(textOf(tester).textDirection, TextDirection.rtl);
        expect(paragraphOf(tester).textDirection, TextDirection.rtl);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'Some Text'),
            textDirection: TextDirection.rtl,
          ),
        );
        expect(paragraphOf(tester).textDirection, TextDirection.rtl);
      });

      testWidgets('defaults to the ambient Directionality', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text'),
          textDirection: TextDirection.rtl,
        );
        expect(paragraphOf(tester).textDirection, TextDirection.rtl);
      });
    });

    group('locale', () {
      testWidgets('is passed to the built Text', (tester) async {
        const locale = Locale('uk', 'UA');
        await pumpAutoSize(tester, AutoSizeText('Some Text', locale: locale));
        expect(textOf(tester).locale, locale);
        expect(paragraphOf(tester).locale, locale);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(TextSpan(text: 'Some Text'), locale: locale),
        );
        expect(paragraphOf(tester).locale, locale);
      });
    });

    group('softWrap', () {
      testWidgets('is passed to the built Text', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', softWrap: false),
        );
        expect(textOf(tester).softWrap, false);
        expect(paragraphOf(tester).softWrap, false);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(TextSpan(text: 'Some Text'), softWrap: false),
        );
        expect(paragraphOf(tester).softWrap, false);
      });
    });

    group('wrapWords', () {
      testWidgets('true lets a word break across lines', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXXX',
            style: TextStyle(fontSize: 40),
            maxLines: 2,
          ),
          width: 90,
        );
        expect(effectiveFontSize(tester), 30);
        expect(tester.getSize(find.byType(RichText)).height, 60);
      });

      testWidgets('false shrinks until every word fits on a line',
          (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXX XXXXX',
            style: TextStyle(fontSize: 25),
            wrapWords: false,
          ),
          width: 100,
        );
        expect(effectiveFontSize(tester), 20);
        expect(tester.getSize(find.byType(RichText)).height, 40);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'XXXXX XXXXX'),
            style: TextStyle(fontSize: 25),
            wrapWords: false,
          ),
          width: 100,
        );
        expect(effectiveFontSize(tester), 20);
      });
    });

    group('overflow', () {
      testWidgets('is passed to the built Text', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', overflow: TextOverflow.ellipsis),
        );
        expect(textOf(tester).overflow, TextOverflow.ellipsis);
        expect(paragraphOf(tester).overflow, TextOverflow.ellipsis);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'Some Text'),
            overflow: TextOverflow.ellipsis,
          ),
        );
        expect(paragraphOf(tester).overflow, TextOverflow.ellipsis);
      });
    });

    group('overflowReplacement', () {
      testWidgets('is shown when the text does not fit at minFontSize',
          (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXXX',
            minFontSize: 20,
            overflowReplacement: Text('OVERFLOW!'),
          ),
          width: 100,
          height: 20,
        );
        expect(find.text('OVERFLOW!'), findsOneWidget);
        expect(find.text('XXXXXX'), findsNothing);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'XXXXXX'),
            minFontSize: 20,
            overflowReplacement: Text('OVERFLOW!'),
          ),
          width: 100,
          height: 20,
        );
        expect(find.text('OVERFLOW!'), findsOneWidget);
        expect(find.text('XXXXXX'), findsNothing);
      });

      testWidgets('is not shown when the text fits', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXX',
            style: TextStyle(fontSize: 20),
            overflowReplacement: Text('OVERFLOW!'),
          ),
          width: 100,
          height: 20,
        );
        expect(find.text('XXXXX'), findsOneWidget);
        expect(find.text('OVERFLOW!'), findsNothing);
      });
    });

    group('textScaleFactor', () {
      testWidgets('multiplies the size even when it fits', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'Some Text',
            style: TextStyle(fontSize: 15),
            textScaleFactor: 4,
          ),
        );
        expect(effectiveFontSize(tester), 60);
      });

      testWidgets('multiplies the size of .rich', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'Some Text'),
            style: TextStyle(fontSize: 15),
            textScaleFactor: 4,
          ),
        );
        expect(effectiveFontSize(tester), 60);
      });

      testWidgets('defaults to the ambient text scale', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', style: TextStyle(fontSize: 15)),
          textScaler: TextScaler.linear(2),
        );
        expect(effectiveFontSize(tester), 30);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'Some Text'),
            style: TextStyle(fontSize: 15),
          ),
          textScaler: TextScaler.linear(2),
        );
        expect(effectiveFontSize(tester), 30);
      });

      testWidgets('replaces the ambient text scale', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'Some Text',
            style: TextStyle(fontSize: 15),
            textScaleFactor: 1,
          ),
          textScaler: TextScaler.linear(2),
        );
        expect(effectiveFontSize(tester), 15);
      });

      testWidgets('also multiplies minFontSize', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXXXXXXX',
            style: TextStyle(fontSize: 30),
            maxLines: 1,
            textScaleFactor: 2,
          ),
          width: 50,
        );
        expect(effectiveFontSize(tester), 24);
      });

      testWidgets('also multiplies maxFontSize', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXX',
            style: TextStyle(fontSize: 30),
            maxFontSize: 16,
            textScaleFactor: 1.5,
          ),
        );
        expect(effectiveFontSize(tester), 24);
      });

      testWidgets('also multiplies presetFontSizes', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXX',
            presetFontSizes: [40, 20, 14],
            textScaleFactor: 2,
          ),
        );
        expect(effectiveFontSize(tester), 80);

        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXXXXXXX',
            presetFontSizes: [40, 20, 14],
            maxLines: 1,
            textScaleFactor: 2,
          ),
          width: 400,
        );
        expect(effectiveFontSize(tester), 40);
      });
    });

    group('maxLines', () {
      testWidgets('limits the lines and is passed to the built Text',
          (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXX XXX',
            style: TextStyle(fontSize: 25),
            maxLines: 2,
          ),
          width: 75,
        );
        expect(textOf(tester).maxLines, 2);
        expect(tester.getSize(find.byType(RichText)).height, 50);
        expect(effectiveFontSize(tester), 25);

        await pumpAutoSize(
          tester,
          AutoSizeText(
            'XXXXX',
            style: TextStyle(fontSize: 27),
            maxLines: 1,
          ),
        );
        expect(tester.getSize(find.byType(RichText)).height, 27);
      });

      testWidgets('defaults to DefaultTextStyle.maxLines', (tester) async {
        await pumpAutoSize(
          tester,
          DefaultTextStyle(
            style: TextStyle(fontSize: 40),
            maxLines: 1,
            child: AutoSizeText('XXXXX XXXXX'),
          ),
          width: 220,
        );
        expect(effectiveFontSize(tester), 20);
        expect(textOf(tester).maxLines, 1);
      });

      testWidgets('without a limit fills the height', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'XXXXX XXXXX XXXXX'),
            style: TextStyle(fontSize: 30),
          ),
          width: 100,
          height: 60,
        );
        expect(effectiveFontSize(tester), 20);
      });
    });

    group('semanticsLabel', () {
      testWidgets('replaces the text for screen readers', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpAutoSize(
          tester,
          AutoSizeText(r'$$', semanticsLabel: 'Double dollars'),
        );
        expect(textOf(tester).semanticsLabel, 'Double dollars');
        expect(find.bySemanticsLabel('Double dollars'), findsOneWidget);

        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: r'$$'),
            semanticsLabel: 'Double dollars',
          ),
        );
        expect(find.bySemanticsLabel('Double dollars'), findsOneWidget);
        handle.dispose();
      });
    });

    group('defaults', () {
      testWidgets('match the documented values', (tester) async {
        final widgets = [
          AutoSizeText('Some Text'),
          AutoSizeText.rich(TextSpan(text: 'Some Text')),
        ];
        for (final widget in widgets) {
          expect(widget.minFontSize, 12);
          expect(widget.maxFontSize, double.infinity);
          expect(widget.stepGranularity, 1);
          expect(widget.wrapWords, isTrue);
          expect(widget.presetFontSizes, isNull);
          expect(widget.group, isNull);
          expect(widget.textScaleFactor, isNull);
          expect(widget.maxLines, isNull);
          expect(widget.overflowReplacement, isNull);
        }
      });

      testWidgets('constructors are const', (tester) async {
        const widgets = <Widget>[
          AutoSizeText('Some Text', style: TextStyle(fontSize: 20)),
          AutoSizeText.rich(TextSpan(text: 'Some Text')),
        ];
        await pumpAutoSize(tester, Column(children: widgets));
        expect(find.byType(AutoSizeText), findsNWidgets(2));
      });
    });

    group('rich size range', () {
      // README "MinFontSize too large": the range comes from the widget style,
      // not from the span, so the span shrinks at most to 12/14 of its size.
      testWidgets('is relative to the widget style, not the span',
          (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'XXXXX', style: TextStyle(fontSize: 60)),
            maxLines: 1,
          ),
          width: 100,
        );
        expect(effectiveFontSize(tester), 12);
        expect(spanFontSizes(tester), [closeTo(60 * 12 / 14, 1e-9)]);
      });

      testWidgets('reaches the span size with minFontSize 0', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText.rich(
            TextSpan(text: 'XXXXX', style: TextStyle(fontSize: 60)),
            minFontSize: 0,
            stepGranularity: 0.1,
            maxLines: 1,
          ),
          width: 100,
        );
        expect(effectiveFontSize(tester), closeTo(4.6, 1e-9));
        expect(spanFontSizes(tester), [closeTo(60 * 4.6 / 14, 1e-9)]);
        expect(paragraphOf(tester).didExceedMaxLines, isFalse);
      });
    });

    group('asserts', () {
      testWidgets('reject overflow together with overflowReplacement',
          (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'Some Text',
            overflow: TextOverflow.ellipsis,
            overflowReplacement: Text('OVERFLOW!'),
          ),
        );
        expect(
          assertionMessage(tester),
          'Either overflow or overflowReplacement must be null.',
        );
      });

      testWidgets('reject maxLines below 1', (tester) async {
        await pumpAutoSize(tester, AutoSizeText('Some Text', maxLines: 0));
        expect(
          assertionMessage(tester),
          'MaxLines must be greater than or equal to 1.',
        );
      });

      testWidgets('reject a key equal to textKey', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText(
            'Some Text',
            key: ValueKey('same'),
            textKey: ValueKey('same'),
          ),
        );
        expect(assertionMessage(tester), 'Key and textKey must not be equal.');
      });

      testWidgets('reject stepGranularity below 0.1', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', stepGranularity: 0.05),
        );
        expect(
          assertionMessage(tester),
          'StepGranularity must be greater than or equal to 0.1. It is not a '
          'good idea to resize the font with a higher accuracy.',
        );
      });

      testWidgets('reject a negative minFontSize', (tester) async {
        await pumpAutoSize(tester, AutoSizeText('Some Text', minFontSize: -1));
        expect(
          assertionMessage(tester),
          'MinFontSize must be greater than or equal to 0.',
        );
      });

      testWidgets('reject a maxFontSize of 0', (tester) async {
        await pumpAutoSize(tester, AutoSizeText('Some Text', maxFontSize: 0));
        expect(
            assertionMessage(tester), 'MaxFontSize has to be greater than 0.');
      });

      testWidgets('reject minFontSize above maxFontSize', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', minFontSize: 20, maxFontSize: 10),
        );
        expect(
          assertionMessage(tester),
          'MinFontSize must be smaller or equal than maxFontSize.',
        );
      });

      testWidgets('reject a minFontSize off the step grid', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', minFontSize: 17.3),
        );
        expect(
          assertionMessage(tester),
          'MinFontSize must be a multiple of stepGranularity.',
        );
      });

      testWidgets('reject a maxFontSize off the step grid', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', maxFontSize: 20.5),
        );
        expect(
          assertionMessage(tester),
          'MaxFontSize must be a multiple of stepGranularity.',
        );
      });

      testWidgets('reject empty presetFontSizes', (tester) async {
        await pumpAutoSize(
          tester,
          AutoSizeText('Some Text', presetFontSizes: []),
        );
        expect(assertionMessage(tester), 'PresetFontSizes must not be empty.');
      });
    });
  });

  // Records how 3.0.0 builds the Text. Not part of the compatibility contract:
  // the text scaling fix may change it, with a changelog entry.
  group('how 3.0.0 builds the Text (not part of the compatibility contract)',
      () {
    testWidgets('the unnamed constructor puts the fitted size in the style',
        (tester) async {
      const textKey = ValueKey('text');
      await pumpAutoSize(
        tester,
        AutoSizeText(
          'XXXXX',
          textKey: textKey,
          style: TextStyle(fontSize: 30),
          maxLines: 1,
        ),
        width: 100,
      );

      expect(tester.widget<Text>(find.byKey(textKey)).style!.fontSize, 20);
      expect(renderedScaleOf(tester), 1);
    });

    testWidgets('.rich keeps the style and scales by fitted / style size',
        (tester) async {
      const textKey = ValueKey('text');
      await pumpAutoSize(
        tester,
        AutoSizeText.rich(
          TextSpan(text: 'XXXXX'),
          textKey: textKey,
          style: TextStyle(fontSize: 30),
          maxLines: 1,
        ),
        width: 100,
      );

      expect(tester.widget<Text>(find.byKey(textKey)).style!.fontSize, 30);
      expect(renderedScaleOf(tester), closeTo(20 / 30, 1e-9));
    });

    testWidgets('.rich renders a text that fits with scale 1', (tester) async {
      await pumpAutoSize(
        tester,
        AutoSizeText.rich(
          TextSpan(text: 'Some Text'),
          style: TextStyle(fontSize: 35),
        ),
      );

      expect(textOf(tester).style!.fontSize, 35);
      expect(renderedScaleOf(tester), 1);
    });

    testWidgets('textScaleFactor is multiplied into the style', (tester) async {
      await pumpAutoSize(
        tester,
        AutoSizeText(
          'Some Text',
          style: TextStyle(fontSize: 15),
          textScaleFactor: 4,
        ),
      );

      expect(textOf(tester).style!.fontSize, 60);
      expect(renderedScaleOf(tester), 1);
    });

    testWidgets('textScaleFactor is the scale of .rich', (tester) async {
      await pumpAutoSize(
        tester,
        AutoSizeText.rich(
          TextSpan(text: 'Some Text'),
          style: TextStyle(fontSize: 15),
          textScaleFactor: 4,
        ),
      );

      expect(textOf(tester).style!.fontSize, 15);
      expect(renderedScaleOf(tester), 4);
    });
  });
}
