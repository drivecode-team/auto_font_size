/// The size each member of a group needs and the smallest of them.
class GroupFontSizes<K extends Object> {
  final _sizes = <K, double>{};
  var _fontSize = double.infinity;

  /// The smallest registered size; infinity while no member has reported one.
  double get fontSize => _fontSize;

  /// The members in registration order.
  Iterable<K> get members => _sizes.keys;

  /// Registers [member] without a size.
  void add(K member) {
    _sizes[member] = double.infinity;
  }

  /// Records [size] for [member] and returns whether [fontSize] changed.
  bool update(K member, double size) {
    final oldFontSize = _fontSize;
    if (size <= _fontSize) {
      _fontSize = size;
      _sizes[member] = size;
    } else if (_sizes[member] == _fontSize) {
      _sizes[member] = size;
      _fontSize = double.infinity;
      for (final memberSize in _sizes.values) {
        if (memberSize < _fontSize) _fontSize = memberSize;
      }
    } else {
      _sizes[member] = size;
    }

    return oldFontSize != _fontSize;
  }

  /// The [fontSize] there would be if [member] recorded [size], without
  /// recording it.
  double fontSizeFor(K member, double size) {
    var fontSize = size;
    for (final MapEntry(key: other, value: otherSize) in _sizes.entries) {
      if (other != member && otherSize < fontSize) fontSize = otherSize;
    }
    return fontSize;
  }

  /// Forgets [member] and returns whether [fontSize] changed.
  bool remove(K member) {
    final fontSizeChanged = update(member, double.infinity);
    _sizes.remove(member);
    return fontSizeChanged;
  }
}
