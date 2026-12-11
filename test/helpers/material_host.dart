import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'intrinsics.dart';

/// A [MaterialApp] that shows [body] in a [Scaffold], under [textScaler].
Widget materialApp(
  Widget body, {
  TextScaler textScaler = TextScaler.noScaling,
}) =>
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      ),
      home: Scaffold(body: body),
    );

/// Pumps [body] as the body of a [Scaffold] in a [MaterialApp] on a surface
/// of [surface] logical pixels, under [textScaler].
///
/// Pumps one extra frame because `AutoSizeGroup` syncs its members in a
/// microtask after layout.
Future<void> pumpMaterial(
  WidgetTester tester,
  Widget body, {
  Size surface = const Size(800, 600),
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  setSurfaceSize(tester, surface);
  await tester.pumpWidget(materialApp(body, textScaler: textScaler));
  await tester.pump();
}
