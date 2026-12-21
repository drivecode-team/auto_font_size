## 1.0.1 – 2026-12-22

No change to the library code: font sizes, layout and the API are the same as in 1.0.0. Only the README, this changelog and one test changed.

### Changed
- The README and the 1.0.0 entry below now state two limits of the 1.0 fixes:
  - In a narrow `Chip`, a shrinking label can make the chip a few pixels taller than a `Text` label. The README's Troubleshooting section has the workaround.
  - A `minFontSize` or `maxFontSize` that is not a multiple of `stepGranularity`, such as `16.sp` from `flutter_screenutil` with the default step of 1, still fails the debug assert, as in 3.0.0 ([simc/auto_size_text#145](https://github.com/simc/auto_size_text/issues/145)). Round it to a multiple of the step, for example `16.sp.roundToDouble()`.
- The README has a Commercial support section.
- A regression test now disposes the `DataTableSource` it creates. The leak was in the test, not in the library.

## 1.0.0 – 2026-12-11

First release of auto_font_size, the maintained successor of auto_size_text 3.0.0.

### Migration
- Replace `auto_size_text: ^3.0.0` with `auto_font_size: ^1.0.0` in `pubspec.yaml`, and `import 'package:auto_size_text/auto_size_text.dart';` with `import 'package:auto_font_size/auto_font_size.dart';`.
- Your app needs Dart 3.6 and Flutter 3.27 or newer. Nothing else in your code changes: `AutoSizeText`, `AutoSizeText.rich` and `AutoSizeGroup` keep their names, parameters and defaults. Font sizes stay the same, except where a fix below changes them.

### Added
- `AutoSizeGroupBuilder`, which keeps one `AutoSizeGroup` for the lifetime of its state and passes it to its builder. It was merged into auto_size_text after 3.0.0 but never released (thanks to ravenblackx, [simc/auto_size_text#88](https://github.com/simc/auto_size_text/pull/88)). Its constructor is `const`.

### Changed
- The package is renamed to `auto_font_size`, and its library to `package:auto_font_size/auto_font_size.dart`.
- Rebuilding an `AutoSizeText` with unchanged parameters and constraints no longer measures the text again. The font sizes it picks are unchanged.
- The library uses URIs in its `part of` directives (thanks to David Morgan, [simc/auto_size_text#161](https://github.com/simc/auto_size_text/pull/161)).

### Fixed
- `AutoSizeText` now reports intrinsic and dry layout sizes, so it works inside `Chip`, `DataTable`, `IntrinsicHeight`, `IntrinsicWidth`, `Table` and `AlertDialog`s on screens wider than 360 px, instead of asserting in debug mode and rendering a collapsed or clipped label in release mode ([simc/auto_size_text#77](https://github.com/simc/auto_size_text/issues/77), [#30](https://github.com/simc/auto_size_text/issues/30), [#28](https://github.com/simc/auto_size_text/issues/28), [#37](https://github.com/simc/auto_size_text/issues/37), [#129](https://github.com/simc/auto_size_text/issues/129), [#147](https://github.com/simc/auto_size_text/issues/147)). Based on [simc/auto_size_text#155](https://github.com/simc/auto_size_text/pull/155) by saimskywalker.
- Text is fitted again when a font finishes loading at runtime, for example through `FontLoader` or `google_fonts`, instead of keeping the size it got with the fallback font ([simc/auto_size_text#123](https://github.com/simc/auto_size_text/issues/123)).
- With `wrapWords: false`, words joined by a non-breaking space (U+00A0, U+2007, U+202F, U+FEFF) are measured as one word, so the text shrinks until it fits instead of breaking inside it ([simc/auto_size_text#142](https://github.com/simc/auto_size_text/issues/142); thanks to saimskywalker, [simc/auto_size_text#157](https://github.com/simc/auto_size_text/pull/157)).
- A `minFontSize` or `maxFontSize` that is an exact multiple of a fractional `stepGranularity`, such as 0.3 with a step of 0.1, no longer fails the multiple-of-`stepGranularity` assert because of floating-point rounding, and the text no longer shrinks one step below such a `minFontSize`. A size that is not a multiple of the step, such as 17.3 with the default step of 1, still fails the assert, as in 3.0.0. The `16.sp` size reported in [simc/auto_size_text#145](https://github.com/simc/auto_size_text/issues/145) is such a case.
- An infinite or NaN `fontSize`, from `style` or the ambient `DefaultTextStyle`, now fails a clear assert in debug mode (`The style fontSize must be finite.`) instead of an assert from inside Flutter's text scaling. In release mode, where it could throw during layout, the text is fitted as if no `fontSize` were set, starting from 14 ([simc/auto_size_text#151](https://github.com/simc/auto_size_text/issues/151)).
- The `TextPainter`s used to measure text are disposed, also when layout throws ([simc/auto_size_text#150](https://github.com/simc/auto_size_text/issues/150); thanks to Thiago Marcos P. Santos and saimskywalker, [simc/auto_size_text#160](https://github.com/simc/auto_size_text/pull/160)).

## History of auto_size_text

auto_font_size continues auto_size_text. The versions below are auto_size_text releases.

### 3.0.0
- Upgraded to null safety

### 2.1.0
- Added `textKey` parameter

### 2.0.2+1
- Fixed screenshots

### 2.0.2
- Fixed bug where `textScaleFactor` was not taken into account (thanks @Kavantix)

### 2.0.1
- Allow fractional font sizes again
- Fixed bug with `wrapWords` not working

### 2.0.0+2
- Added logo

### 2.0.0
- Significant performance improvements
- Prevent word wrapping using `wordWrap: false`
- Replacement widget in case of text overflow: `overflowReplacement`
- Added `strutStyle` parameter from `Text`
- Fixed problem in case the `AutoSizeTextGroup` changes
- Improved documentation
- Added many more tests

### 1.1.2
- Fixed bug where system font scale was applied twice (thanks @jeffersonatsafe)

### 1.1.1
- Fixed bug where setting the style of a `TextSpan` to null in `AutoSizeText.rich` didn't work (thanks @Koridev)
- Allow `minFontSize = 0`

### 1.1.0
- Added `group` parameter and `AutoSizeGroup` to synchronize multiple `AutoSizeText`s
- Fixed bug where `minFontSize` was not used correctly
- Improved documentation

### 1.0.0
- Library is used in multiple projects in production and is considered stable now.
- Added more tests

### 0.3.0
- Added textScaleFactor property with fallback to `MediaQuery.textScaleFactorOf()` (thanks @jeroentrappers)

### 0.2.2
- Fixed tests
- Improved documentation

### 0.2.1
- Fixed problem with `minFontSize` and `maxFontSize` (thanks @apaatsio)

### 0.2.0
- Added support for Rich Text using `AutoSizeText.rich()` with one or multiple `TextSpan`s.
- Improved text size calculation (using `textScaleFactor`)

### 0.1.0
- Fixed documentation (thanks @g-balas)
- Added tests

### 0.0.2
- Fixed documentation
- Added example

### 0.0.1
- First Release
