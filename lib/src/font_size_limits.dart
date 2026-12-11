/// The first rule that the font size limits of an `AutoSizeText` break, as
/// the message its debug assert reports, or null when they are valid.
///
/// Without [presetFontSizes], [stepGranularity] must be at least 0.1,
/// [minFontSize] must not be negative and not above a positive [maxFontSize],
/// and both must be multiples of [stepGranularity] (an infinite [maxFontSize]
/// is exempt). With [presetFontSizes], the other limits are ignored and the
/// presets must not be empty.
String? fontSizeLimitsError({
  required double minFontSize,
  required double maxFontSize,
  required double stepGranularity,
  required List<double>? presetFontSizes,
}) {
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
  if (minFontSize / stepGranularity % 1 != 0) {
    return 'MinFontSize must be a multiple of stepGranularity.';
  }
  if (maxFontSize != double.infinity &&
      maxFontSize / stepGranularity % 1 != 0) {
    return 'MaxFontSize must be a multiple of stepGranularity.';
  }
  return null;
}
