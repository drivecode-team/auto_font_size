import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A font file from the Material fonts of the Flutter SDK running the tests.
///
/// Every Flutter SDK downloads these fonts with its artifacts, so tests can
/// load a real font at runtime without a font file in this repository.
File sdkFont(String fileName) {
  final root = Platform.environment['FLUTTER_ROOT'] ?? _rootOfTester();
  final file = File(
    [root, 'bin', 'cache', 'artifacts', 'material_fonts', fileName]
        .join(Platform.pathSeparator),
  );
  if (!file.existsSync()) {
    throw StateError(
      '${file.path} not found; run `flutter precache` to download the '
      'Material fonts.',
    );
  }
  return file;
}

// flutter_tester lives in <root>/bin/cache/artifacts/engine/<platform>/.
String _rootOfTester() {
  final separator = Platform.pathSeparator;
  final executable = Platform.resolvedExecutable;
  final cache = executable.lastIndexOf('${separator}bin${separator}cache');
  if (cache < 0) {
    throw StateError('Cannot find the Flutter SDK from $executable.');
  }
  return executable.substring(0, cache);
}

/// Loads the SDK fonts [fileNames] (by default Roboto Regular) as [family],
/// the way an app loads a font at runtime.
///
/// The engine then reports a font change, as it does when google_fonts or a
/// [FontLoader] finishes loading. Under flutter_test every family that is
/// not loaded falls back to the test font, so a family loaded here renders
/// with different metrics than it did before.
Future<void> loadSdkFont(
  WidgetTester tester,
  String family, {
  List<String> fileNames = const ['Roboto-Regular.ttf'],
}) async {
  final fonts = [
    for (final fileName in fileNames) sdkFont(fileName).readAsBytesSync(),
  ];
  // The futures are created inside runAsync: a completed future notifies its
  // listeners in the zone it was created in, and the fake async zone of the
  // test is not run while runAsync waits.
  await tester.runAsync(() async {
    final loader = FontLoader(family);
    for (final font in fonts) {
      loader.addFont(Future.value(ByteData.sublistView(font)));
    }
    await loader.load();
  });
}
