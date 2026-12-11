import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts `TextPainter`s created and disposed while it is listening.
///
/// It relies on [FlutterMemoryAllocations], which reports these events in
/// debug builds, so it needs no dependency beyond the Flutter SDK. Every
/// `RenderParagraph` owns a painter too: compare against a tree of plain
/// `Text` widgets, or unmount the tree before reading [undisposed].
class TextPainterCounter {
  TextPainterCounter._();

  /// Starts counting and stops automatically when the current test ends.
  factory TextPainterCounter.start() {
    final counter = TextPainterCounter._();
    FlutterMemoryAllocations.instance.addListener(counter._onEvent);
    addTearDown(counter.stop);
    return counter;
  }

  final Set<Object> _alive = Set<Object>.identity();
  var _listening = true;

  /// The number of painters created since [TextPainterCounter.start] or the last [reset].
  int created = 0;

  /// The number of counted painters disposed since [TextPainterCounter.start] or the last
  /// [reset].
  int disposed = 0;

  /// The number of counted painters that are not disposed yet.
  int get undisposed => _alive.length;

  /// Forgets everything counted so far.
  void reset() {
    created = 0;
    disposed = 0;
    _alive.clear();
  }

  /// Stops listening; the counts stay readable.
  void stop() {
    if (_listening) {
      _listening = false;
      FlutterMemoryAllocations.instance.removeListener(_onEvent);
    }
  }

  void _onEvent(ObjectEvent event) {
    if (event is ObjectCreated &&
        event.library == 'package:flutter/painting.dart' &&
        event.className == 'TextPainter') {
      created++;
      _alive.add(event.object);
    } else if (event is ObjectDisposed && _alive.remove(event.object)) {
      disposed++;
    }
  }
}
