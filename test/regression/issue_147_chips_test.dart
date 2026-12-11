import 'package:auto_font_size/auto_font_size.dart';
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
            'equal to its layout and a dry baseline like a Text label',
            (tester) async {
          final errors = await collectErrors(() async {
            await pumpMaterial(
              tester,
              Center(child: chip(AutoSizeText(_label, maxLines: 1))),
              textScaler: scaler,
            );
          });
          expect(summaries(errors), isEmpty);
          final box = tester.renderObject<RenderBox>(find.byKey(_chipKey));

          expect(box.getDryLayout(box.constraints), box.size);
          final dryBaseline = _dryBaseline(box);
          final layoutBaseline = realBaseline(box, TextBaseline.alphabetic);

          // A new subtree, so that the Text label is not measured by render
          // objects that a failed dry baseline above left mid-computation.
          await pumpMaterial(
            tester,
            Center(
              child: KeyedSubtree(
                key: const ValueKey('Text label'),
                child: chip(Text(_label, maxLines: 1)),
              ),
            ),
            textScaler: scaler,
          );
          final textDryBaseline = _dryBaseline(
            tester.renderObject<RenderBox>(find.byKey(_chipKey)),
          );

          // Flutter 3.27 has no dry baseline for Align, which chips use, so
          // there the chip fails the same way whatever its label.
          if (textDryBaseline.error == null) {
            expect(dryBaseline.error, isNull);
            expect(dryBaseline.baseline, layoutBaseline);
          } else {
            expect(dryBaseline.error, textDryBaseline.error);
          }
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

/// The alphabetic dry baseline of [box] under its current constraints, or the
/// summary of the error thrown when the SDK cannot compute it.
({double? baseline, String? error}) _dryBaseline(RenderBox box) {
  try {
    return (
      baseline: box.getDryBaseline(box.constraints, TextBaseline.alphabetic),
      error: null,
    );
  } on FlutterError catch (error) {
    return (baseline: null, error: error.message.split('\n').first);
  }
}
