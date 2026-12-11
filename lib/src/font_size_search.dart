import 'font_size_limits.dart';

/// The font size a search settled on and whether the text fits at it.
typedef FontSizeFit = ({double fontSize, bool textFits});

/// Finds the largest candidate size for which [fits] holds, probing exactly
/// like auto_size_text 3.0.0: the style size first, then a binary search over
/// the step grid or the presets.
///
/// Without [presetFontSizes], [styleFontSize] clamped to [minFontSize] and
/// [maxFontSize] is probed first and returned when the text fits at it.
/// Otherwise the candidates are the multiples of [stepGranularity] between
/// [minFontSize] and that clamped size, both rounded outward to the step grid.
/// With [presetFontSizes], the candidates are the presets, which are expected
/// in descending order.
///
/// [fits] receives the scale relative to [styleFontSize] that a measuring
/// painter applies. The returned size includes [userScale]. When no candidate
/// fits, the smallest one is returned with `textFits: false`.
FontSizeFit searchFontSize({
  required double styleFontSize,
  required double userScale,
  required double minFontSize,
  required double maxFontSize,
  required double stepGranularity,
  required List<double>? presetFontSizes,
  required bool Function(double scale) fits,
}) {
  int left;
  int right;

  final reversedPresets = presetFontSizes?.reversed.toList();
  if (reversedPresets == null) {
    final defaultFontSize = styleFontSize.clamp(minFontSize, maxFontSize);
    final defaultScale = defaultFontSize * userScale / styleFontSize;
    if (fits(defaultScale)) {
      return (fontSize: defaultFontSize * userScale, textFits: true);
    }

    left = gridSteps(minFontSize, stepGranularity).floor();
    right = gridSteps(defaultFontSize, stepGranularity).ceil();
  } else {
    left = 0;
    right = reversedPresets.length - 1;
  }

  var lastValueFits = false;
  while (left <= right) {
    final mid = (left + (right - left) / 2).floor();
    double scale;
    if (reversedPresets == null) {
      scale = mid * userScale * stepGranularity / styleFontSize;
    } else {
      scale = reversedPresets[mid] * userScale / styleFontSize;
    }
    if (fits(scale)) {
      left = mid + 1;
      lastValueFits = true;
    } else {
      right = mid - 1;
    }
  }

  if (!lastValueFits) {
    right += 1;
  }

  double fontSize;
  if (reversedPresets == null) {
    fontSize = right * userScale * stepGranularity;
  } else {
    fontSize = reversedPresets[right] * userScale;
  }

  return (fontSize: fontSize, textFits: lastValueFits);
}
