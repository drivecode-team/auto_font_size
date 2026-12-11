import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/intrinsics.dart';
import '../helpers/material_host.dart';
import '../helpers/pump.dart';

const _label = 'Hello chip label';
const _chipKey = ValueKey('chip');

typedef _ChipBuilder = Widget Function(Widget label);

final Map<String, _ChipBuilder> _chips = {
  'Chip': (label) => Chip(key: _chipKey, label: label),
  'FilterChip': (label) =>
      FilterChip(key: _chipKey, label: label, onSelected: (_) {}),
  'InputChip': (label) =>
      InputChip(key: _chipKey, label: label, onPressed: () {}),
  'ChoiceChip': (label) =>
      ChoiceChip(key: _chipKey, label: label, selected: true),
  'ActionChip': (label) =>
      ActionChip(key: _chipKey, label: label, onPressed: () {}),
};

const _scales = {'1.0': TextScaler.noScaling, '2.0': TextScaler.linear(2)};

void main() {
  // simc/auto_size_text#147: since Flutter 3.24 a chip measures its label
  // with a dry layout first, which a LayoutBuilder cannot answer.
  group('AutoSizeText as a chip label', () {
    _chips.forEach((name, chip) {
      _scales.forEach((scaleName, scaler) {
        testWidgets(
            'inside $name at scale $scaleName renders like a Text label',
            (tester) async {
          final errors = await collectErrorsCheckingIntrinsics(() async {
            await pumpMaterial(
              tester,
              Center(child: chip(AutoSizeText(_label, maxLines: 1))),
              textScaler: scaler,
            );
          });
          expect(summaries(errors), isEmpty);
          final fontSize = effectiveFontSize(tester);
          final chipSize = tester.getSize(find.byKey(_chipKey));

          await pumpMaterial(
            tester,
            Center(child: chip(Text(_label, maxLines: 1))),
            textScaler: scaler,
          );
          final textFontSize = effectiveFontSize(tester, find.byType(Text));

          expect(textFontSize, scaler.scale(14));
          expect(fontSize, textFontSize);
          expect(chipSize, tester.getSize(find.byKey(_chipKey)));
        });

        testWidgets(
            'inside $name at scale $scaleName gives the chip a dry layout '
            'and baseline equal to its layout', (tester) async {
          final errors = await collectErrors(() async {
            await pumpMaterial(
              tester,
              Center(child: chip(AutoSizeText(_label, maxLines: 1))),
              textScaler: scaler,
            );
          });
          expect(summaries(errors), isEmpty);
          final box = tester.renderObject<RenderBox>(find.byKey(_chipKey));
          final constraints = box.constraints;

          expect(box.getDryLayout(constraints), box.size);
          expect(
            box.getDryBaseline(constraints, TextBaseline.alphabetic),
            realBaseline(box, TextBaseline.alphabetic),
          );
        });
      });
    });

    _scales.forEach((scaleName, scaler) {
      testWidgets(
          'too long for a narrow Chip shrinks to fit it, scale $scaleName',
          (tester) async {
        final errors = await collectErrorsCheckingIntrinsics(() async {
          await pumpMaterial(
            tester,
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Chip(
                  key: _chipKey,
                  label: AutoSizeText(
                    'A chip label that is far too long',
                    maxLines: 1,
                    minFontSize: 1,
                  ),
                ),
              ),
            ),
            textScaler: scaler,
          );
        });

        expect(summaries(errors), isEmpty);
        expect(effectiveFontSize(tester), lessThan(scaler.scale(14)));
        expect(paragraphOf(tester).didExceedMaxLines, isFalse);
        expect(
            tester.getSize(find.byKey(_chipKey)).width, lessThanOrEqualTo(150));
      });
    });
  });
}
