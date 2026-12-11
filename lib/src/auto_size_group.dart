part of '../auto_font_size.dart';

/// Controller to synchronize the fontSize of multiple AutoSizeTexts.
class AutoSizeGroup {
  final _sizes = GroupFontSizes<_AutoSizeTextState>();
  var _widgetsNotified = false;

  double get _fontSize => _sizes.fontSize;

  void _register(_AutoSizeTextState text) {
    _sizes.add(text);
  }

  void _updateFontSize(_AutoSizeTextState text, double maxFontSize) {
    if (_sizes.update(text, maxFontSize)) {
      _scheduleNotification();
    }
  }

  double _fontSizeFor(_AutoSizeTextState text, double fontSize) =>
      _sizes.fontSizeFor(text, fontSize);

  void _scheduleNotification() {
    _widgetsNotified = false;
    scheduleMicrotask(_notifyListeners);
  }

  void _notifyListeners() {
    if (_widgetsNotified) {
      return;
    } else {
      _widgetsNotified = true;
    }

    for (final textState in _sizes.members) {
      if (textState.mounted) {
        textState._notifySync();
      }
    }
  }

  void _remove(_AutoSizeTextState text) {
    if (_sizes.remove(text)) {
      _scheduleNotification();
    }
  }
}
