# auto_font_size

[![pub package](https://img.shields.io/pub/v/auto_font_size.svg)](https://pub.dev/packages/auto_font_size) ![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)

A Flutter widget that shrinks the font size of its text until the text fits its bounds.

![](https://raw.githubusercontent.com/drivecode-team/auto_font_size/main/.github/art/maxlines.gif)

## Why this package

`auto_font_size` is the maintained successor of [auto_size_text](https://pub.dev/packages/auto_size_text), which has had no release since 3.0.0 in October 2021. It keeps the same API and picks the same font sizes, except where 1.0 fixes one of the bugs [below](#where-auto_size_text-300-fails). The most visible fix: inside `Chip`, `DataTable`, `IntrinsicHeight` and other parents that ask for intrinsic sizes, the text no longer throws in debug builds or gets clipped or disappears in release builds. It has no dependencies beyond the Flutter SDK.

## Migration

Replace the dependency:

```yaml
dependencies:
  auto_font_size: ^1.0.1 # was auto_size_text: ^3.0.0
```

and the import:

```dart
import 'package:auto_font_size/auto_font_size.dart'; // was package:auto_size_text/auto_size_text.dart
```

Your app needs Dart 3.6 and Flutter 3.27 or later. Nothing else in your code changes: `AutoSizeText`, `AutoSizeText.rich` and `AutoSizeGroup` keep their names, parameters and defaults, and still build a `Text` that carries your `textKey`. Font sizes stay the same, except where 1.0 fixes one of the bugs below.

## Where auto_size_text 3.0.0 fails

1.0 fixes each case below, and regression tests cover them. The fixes have two limits:

- In a narrow `Chip`, a label that shrinks can make the chip a few pixels taller than a `Text` label. See [Shrinking label in a narrow Chip](#shrinking-label-in-a-narrow-chip).
- A `minFontSize` or `maxFontSize` that is not a multiple of `stepGranularity` still fails a debug assert, as in 3.0.0. This is the case in [#145](https://github.com/simc/auto_size_text/issues/145): `16.sp` from `flutter_screenutil` can be fractional, and the default step is 1. Round the size to a multiple of the step, for example `minFontSize: 16.sp.roundToDouble()`.

| Case | auto_size_text 3.0.0 | Issue |
|---|---|---|
| Label of `Chip`, `FilterChip`, `InputChip`, `ChoiceChip`, `ActionChip` | Debug: `LayoutBuilder does not support returning intrinsic dimensions`. Release: the label drops to `minFontSize` and is clipped | [#147](https://github.com/simc/auto_size_text/issues/147) |
| `DataTable` and `PaginatedDataTable` cells and column labels | The same assertion | [#129](https://github.com/simc/auto_size_text/issues/129), [#37](https://github.com/simc/auto_size_text/issues/37) |
| `IntrinsicHeight` around a `Row` | The same assertion. Release: the row collapses to zero height | [#30](https://github.com/simc/auto_size_text/issues/30) |
| `IntrinsicWidth`, `Table` with `IntrinsicColumnWidth` | The same assertion | [#77](https://github.com/simc/auto_size_text/issues/77) |
| `Expanded` in a `Row` inside an `AlertDialog`, on screens wider than 360 px | The same assertion | [#28](https://github.com/simc/auto_size_text/issues/28) |
| A font that loads after the first frame (`google_fonts`, `FontLoader`) | Keeps the size it got with the fallback font | [#123](https://github.com/simc/auto_size_text/issues/123) |
| `wrapWords: false` with non-breaking spaces | Breaks the text at the non-breaking space instead of shrinking it | [#142](https://github.com/simc/auto_size_text/issues/142) |
| `minFontSize: 0.3` with `stepGranularity: 0.1` | Fails the "multiple of stepGranularity" assert through floating-point rounding | [#145](https://github.com/simc/auto_size_text/issues/145) |
| A style with `fontSize: double.infinity` or `double.nan` | Debug: an unclear assert from inside Flutter. Release: throws `Infinity or NaN toInt`. 1.0 asserts `The style fontSize must be finite.` and in release starts from 14 | [#151](https://github.com/simc/auto_size_text/issues/151) |
| Every `AutoSizeText` | Never disposes the `TextPainter`s it measures with | [#150](https://github.com/simc/auto_size_text/issues/150) |

## Usage

`AutoSizeText` takes most of the parameters of `Text` (see [Parameters](#parameters)). It starts at the `fontSize` of its `style`, or of the inherited text style, or 14 if neither sets one. Then it shrinks the text until it fits its bounds.

```dart
AutoSizeText(
  'The text to display',
  style: TextStyle(fontSize: 20),
  maxLines: 2,
)
```

`AutoSizeText` needs bounded constraints to resize the text. See [Troubleshooting](#troubleshooting).

### maxLines

Works like `maxLines` on `Text`. Without it, the text is fitted to the available width and height only.

```dart
AutoSizeText(
  'A really long String',
  style: TextStyle(fontSize: 30),
  maxLines: 2,
)
```

### minFontSize and maxFontSize

`minFontSize` (default 12) is the smallest size the text may get. If it still doesn't fit, `overflow` decides what happens. `maxFontSize` caps the size, which helps when the style inherits a large font size.

```dart
AutoSizeText(
  'A really long String',
  style: TextStyle(fontSize: 30),
  minFontSize: 18,
  maxLines: 4,
  overflow: TextOverflow.ellipsis,
)
```

![](https://raw.githubusercontent.com/drivecode-team/auto_font_size/main/.github/art/minfontsize.gif)

### group

Texts that share an `AutoSizeGroup` all get the size of the member that needs the smallest one. This holds even when that size is below a member's own `minFontSize`.

Create the group once, not in every build: keep it in a `State`, or let `AutoSizeGroupBuilder` keep it for you.

```dart
AutoSizeGroupBuilder(
  builder: (context, group) => Column(
    children: [
      AutoSizeText('Text 1', group: group, maxLines: 1),
      AutoSizeText('Text 2', group: group, maxLines: 1),
    ],
  ),
)
```

![](https://raw.githubusercontent.com/drivecode-team/auto_font_size/main/.github/art/group.gif)

### stepGranularity

When the text has to shrink, the font size goes down in steps of `stepGranularity` (default 1, at least 0.1), and the text gets the largest step that fits. `minFontSize` and `maxFontSize` must be multiples of it.

```dart
AutoSizeText(
  'A really long String',
  style: TextStyle(fontSize: 40),
  minFontSize: 10,
  stepGranularity: 10,
  maxLines: 4,
  overflow: TextOverflow.ellipsis,
)
```

![](https://raw.githubusercontent.com/drivecode-team/auto_font_size/main/.github/art/stepgranularity.gif)

### presetFontSizes

Allows only the listed sizes, in descending order. `minFontSize`, `maxFontSize` and `stepGranularity` are then ignored.

```dart
AutoSizeText(
  'A really long String',
  presetFontSizes: [40, 20, 14],
  maxLines: 4,
)
```

![](https://raw.githubusercontent.com/drivecode-team/auto_font_size/main/.github/art/presetfontsizes.gif)

### overflowReplacement

Shown instead of the text when the text doesn't fit even at its smallest size, so it never becomes unreadably small. Set either `overflow` or `overflowReplacement`, not both.

```dart
AutoSizeText(
  'A String too long to display without extreme scaling or overflow.',
  maxLines: 1,
  overflowReplacement: Text('Sorry String too long'),
)
```

![](https://raw.githubusercontent.com/drivecode-team/auto_font_size/main/.github/art/overflowreplacement.gif)

## Rich text

`AutoSizeText.rich()` works like `Text.rich()`. The size range is computed from the `fontSize` of the widget's own `style` (or the inherited one), and every `TextSpan` is scaled by the same factor:

```dart
AutoSizeText.rich(
  TextSpan(text: 'A really long String'),
  style: TextStyle(fontSize: 20),
  minFontSize: 5,
)
```

Here the text can shrink to 1/4 of its size (5 / 20) and no further. A span with its own font size below 20 then ends up below 5. See also [minFontSize too large](#minfontsize-too-large).

A `WidgetSpan` inside `AutoSizeText.rich()` is not supported yet: it throws while the text is measured ([#61](https://github.com/simc/auto_size_text/issues/61)).

![](https://raw.githubusercontent.com/drivecode-team/auto_font_size/main/.github/art/maxlines_rich.gif)

## Parameters

| Parameter | Description |
|---|---|
| `key`* | Controls how one widget replaces another in the tree. |
| `textKey` | The key of the `Text` that `AutoSizeText` builds. |
| `style`* | The text style. Its `fontSize` is where the search starts. |
| `strutStyle`* | The strut style. |
| `minFontSize` | The smallest font size. Default 12. Ignored with `presetFontSizes`. |
| `maxFontSize` | The largest font size. Default unlimited. Ignored with `presetFontSizes`. |
| `stepGranularity` | The step in which the font size changes. Default 1. Ignored with `presetFontSizes`. |
| `presetFontSizes` | The only font sizes allowed, in descending order. |
| `group` | Gives several `AutoSizeText`s the same font size. |
| `textAlign`* | How the text is aligned horizontally. |
| `textDirection`* | The direction of the text. |
| `locale`* | Selects a font when a character renders differently per locale. |
| `softWrap`* | Whether the text breaks at soft line breaks. |
| `wrapWords` | Whether words that don't fit on one line may be broken. Default `true`, like `Text`. |
| `overflow`* | How visual overflow is handled. |
| `overflowReplacement` | Shown instead of the text when it doesn't fit at its smallest size. |
| `textScaleFactor`* | Font pixels per logical pixel; defaults to the ambient text scale. Also scales `minFontSize`, `maxFontSize` and `presetFontSizes`. |
| `maxLines` | The maximum number of lines. |
| `semanticsLabel`* | An alternative semantics label for the text. |

Parameters marked with * behave as they do on `Text`.

## Performance

Each layout finds the size with a binary search over the allowed sizes, measuring the text once per probed size (twice with `wrapWords: false`). Rebuilds with the same inputs and constraints reuse earlier measurements. Keep the range realistic: don't set `fontSize: 1000` for text that never gets larger than 30, and for a very wide range prefer a larger `stepGranularity`.

## Troubleshooting

### Missing bounds

`AutoSizeText` can only shrink text to fit a bounded width (and height). `Row`, `Column`, `ListView` and similar parents don't bound their children in the main axis, so this overflows like a `Text` would ([#136](https://github.com/simc/auto_size_text/issues/136)):

```dart
Row(
  children: [
    AutoSizeText(
      'Here is a very long text, which should be resized',
      maxLines: 1,
    ),
  ],
)
```

Wrap it in `Expanded` (in a `Row` or `Column`) or in a `SizedBox` with a fixed size:

```dart
Row(
  children: [
    Expanded(
      child: AutoSizeText(
        'Here is a very long text, which should be resized',
        maxLines: 1,
      ),
    ),
  ],
)
```

### minFontSize too large

`AutoSizeText` never goes below `minFontSize` (default 12). With `AutoSizeText.rich()` this happens easily:

```dart
AutoSizeText.rich(
  TextSpan(
    text: 'Text that will not be resized correctly in some cases',
    style: TextStyle(fontSize: 200),
  ),
)
```

The widget itself has no style, so the range is computed from the default font size (usually 14). With the default `minFontSize` of 12, the text can shrink to 12 / 14 = 86% of its size at most. Set `minFontSize: 0`, or give the `AutoSizeText` itself `style: TextStyle(fontSize: 200)`. With the first option, also lower `stepGranularity`, otherwise the steps are very large:

```dart
AutoSizeText.rich(
  TextSpan(
    text: 'Text that will be resized correctly',
    style: TextStyle(fontSize: 200),
  ),
  minFontSize: 0,
  stepGranularity: 0.1,
)
```

### DataColumn label in a narrow table

`DataTable` lays out a `DataColumn` label with unbounded width, so the label cannot shrink and overflows when the table is narrower than its content. Wrap the label in `Expanded`:

```dart
DataColumn(label: Expanded(child: AutoSizeText('Name', maxLines: 1)))
```

### Shrinking label in a narrow Chip

In a `Chip` with limited width, a label that shrinks can make the chip a few pixels taller than a `Text` label at the same font size, with the text slightly above the centre. `Chip` measures the label at the whole chip width, where it fits a larger font size, and keeps that taller height when it lays the label out in the narrower space left for it. Give the label a fixed width that fits inside the chip, so it is measured and laid out at the same width:

```dart
Chip(label: SizedBox(width: 100, child: AutoSizeText('Long label', maxLines: 1)))
```

### overflowReplacement inside intrinsic parents

`IntrinsicHeight` and other parents that ask for intrinsic sizes do so before the replacement is built. They get the size of the text at its smallest font size, and the replacement is laid out in that space.

### Large or bold system text

1.0 handles the system text size and Bold Text exactly as auto_size_text 3.0.0 does. Two known gaps remain, to be fixed in a later release:

- On Android 14 and later, a large system text size is applied as one factor instead of the platform's curve. Large text can come out bigger than a `Text` with the same style, so it shrinks or gets cut off sooner.
- With Bold Text turned on, the size is chosen for regular text but the text is drawn bold, so its end can be cut off ([#119](https://github.com/simc/auto_size_text/issues/119)).

## Credits

auto_size_text was created by Simon Leier and published under the MIT license. This package continues it and includes work from these upstream pull requests:

- David Morgan: URIs in `part of` directives ([#161](https://github.com/simc/auto_size_text/pull/161))
- Thiago Marcos P. Santos and saimskywalker: disposing `TextPainter`s ([#160](https://github.com/simc/auto_size_text/pull/160))
- saimskywalker: intrinsic dimensions, which the `Chip` and `DataTable` fix is based on ([#155](https://github.com/simc/auto_size_text/pull/155)), and non-breaking spaces with `wrapWords: false` ([#157](https://github.com/simc/auto_size_text/pull/157))
- ravenblackx: `AutoSizeGroupBuilder` ([#88](https://github.com/simc/auto_size_text/pull/88))

Found a bug? [Open an issue](https://github.com/drivecode-team/auto_font_size/issues).

## Commercial support

`auto_font_size` is maintained by [DriveCode](https://drivecode.ai), a Flutter studio. For commercial support, custom features or app development, [get in touch](https://drivecode.ai/#contact).

## License

MIT. See [LICENSE](LICENSE).

---

Crafted with ❤️ by [DriveCode](https://drivecode.ai)
