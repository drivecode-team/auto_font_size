import 'package:flutter/widgets.dart';

/// Doubles sizes up to 14 and grows more slowly above, like the nonlinear
/// font scaling of recent Android versions.
class NonlinearScaler extends TextScaler {
  const NonlinearScaler();

  @override
  double scale(double fontSize) =>
      fontSize <= 14 ? fontSize * 2 : 28 + (fontSize - 14) * 1.2;

  @override
  double get textScaleFactor => 2;

  @override
  String toString() => 'NonlinearScaler';
}

/// The Android 14 font scale table for a system font size of 200%.
///
/// Sizes between the published points are interpolated linearly, as Android
/// does. Below the first point the curve starts at zero; above the last point
/// it continues with the last point's ratio. [textScaleFactor] is the nominal
/// factor the platform reports for this setting.
class Android14Scaler extends TextScaler {
  const Android14Scaler();

  static const List<double> _sp = [8, 10, 12, 14, 18, 20, 24, 30, 100];
  static const List<double> _dp = [16, 20, 24, 26, 30, 34, 36, 38, 100];

  @override
  double scale(double fontSize) {
    if (fontSize <= 0) {
      return 0;
    }
    if (fontSize >= _sp.last) {
      return fontSize * _dp.last / _sp.last;
    }
    var startSp = 0.0;
    var startDp = 0.0;
    for (var i = 0; i < _sp.length; i++) {
      if (fontSize <= _sp[i]) {
        final t = (fontSize - startSp) / (_sp[i] - startSp);
        return startDp + t * (_dp[i] - startDp);
      }
      startSp = _sp[i];
      startDp = _dp[i];
    }
    return fontSize;
  }

  @override
  double get textScaleFactor => 2;

  @override
  String toString() => 'Android14Scaler';
}

/// A user scale of 200% clamped by the app to 150%.
final TextScaler clampedScaler =
    const TextScaler.linear(2).clamp(maxScaleFactor: 1.5);

/// The linear scales every sizing test runs on, by name.
final Map<String, TextScaler> linearScales = {
  '1.0': TextScaler.noScaling,
  '1.3': const TextScaler.linear(1.3),
  '2.0': const TextScaler.linear(2),
  'clamp': clampedScaler,
};

/// The nonlinear scales, by name.
const Map<String, TextScaler> nonlinearScales = {
  'nonlinear': NonlinearScaler(),
  'android14': Android14Scaler(),
};
