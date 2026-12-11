/// The first rule that the font size limits of an `AutoSizeText` break, as
/// the message its debug assert reports, or null when they are valid.
///
/// [styleFontSize], the font size of the style merged with the ambient
/// default, must be finite when it is set. Without [presetFontSizes],
/// [stepGranularity] must be at least 0.1, [minFontSize] must not be negative
/// and not above a positive [maxFontSize], and both must be multiples of
/// [stepGranularity] as [gridSteps] counts them (an infinite [maxFontSize] is
/// exempt). With [presetFontSizes], the other limits are ignored and the
/// presets must not be empty.
String? fontSizeLimitsError({
  required double? styleFontSize,
  required double minFontSize,
  required double maxFontSize,
  required double stepGranularity,
  required List<double>? presetFontSizes,
}) {
  if (styleFontSize != null && !styleFontSize.isFinite) {
    return 'The style fontSize must be finite.';
  }
  if (presetFontSizes != null) {
    return presetFontSizes.isEmpty
        ? 'PresetFontSizes must not be empty.'
        : null;
  }
  // Negated rather than inverted, so that NaN breaks a rule.
  if (!(stepGranularity >= 0.1)) {
    return 'StepGranularity must be greater than or equal to 0.1. It is not a '
        'good idea to resize the font with a higher accuracy.';
  }
  if (!(minFontSize >= 0)) {
    return 'MinFontSize must be greater than or equal to 0.';
  }
  if (!(maxFontSize > 0)) {
    return 'MaxFontSize has to be greater than 0.';
  }
  if (!(minFontSize <= maxFontSize)) {
    return 'MinFontSize must be smaller or equal than maxFontSize.';
  }
  if (gridSteps(minFontSize, stepGranularity) % 1 != 0) {
    return 'MinFontSize must be a multiple of stepGranularity.';
  }
  if (maxFontSize != double.infinity &&
      gridSteps(maxFontSize, stepGranularity) % 1 != 0) {
    return 'MaxFontSize must be a multiple of stepGranularity.';
  }
  return null;
}

/// The number of [stepGranularity] steps in [fontSize], rounded to a whole
/// number when it is off one by no more than floating-point error.
///
/// In doubles 0.3 / 0.1 is 2.9999999999999996 and 2.1 / 0.3 is
/// 7.000000000000001, so without the rounding these sizes would be off the
/// step grid, and flooring or ceiling them would go one step too far.
double gridSteps(double fontSize, double stepGranularity) {
  final steps = fontSize / stepGranularity;
  final wholeSteps = steps.roundToDouble();
  // Sizes and steps written as decimals miss a whole number of steps by a few
  // units in the last place, which stays below 1e-9 up to a million steps. A
  // size really off the grid, such as 0.35 with a step of 0.1, misses it by
  // far more.
  return (steps - wholeSteps).abs() < 1e-9 ? wholeSteps : steps;
}

/// The font size to fit from: [styleFontSize] when it is finite, else
/// [fallback].
///
/// A missing size starts from the default. So does an infinite or NaN one,
/// which the debug assert of [fontSizeLimitsError] rejects: without asserts
/// the search would throw rounding it to a number of steps.
double fittableFontSize(double? styleFontSize, {required double fallback}) =>
    styleFontSize != null && styleFontSize.isFinite ? styleFontSize : fallback;
