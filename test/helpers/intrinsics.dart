import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump.dart';

/// Runs [body] with [debugCheckIntrinsicSizes] on and returns every error
/// reported meanwhile.
///
/// With the flag on, every render box verifies after its layout that its
/// intrinsic sizes are consistent and that its dry layout equals its real
/// size, and after its paint that its dry baselines equal its real ones. The
/// framework is then the oracle for "dry layout equals real layout".
Future<List<FlutterErrorDetails>> collectErrorsCheckingIntrinsics(
  Future<void> Function() body,
) async {
  debugCheckIntrinsicSizes = true;
  try {
    return await collectErrors(body);
  } finally {
    debugCheckIntrinsicSizes = false;
  }
}

/// The first line of every error in [errors], so that a failing expectation
/// shows what was reported.
List<String> summaries(List<FlutterErrorDetails> errors) => [
      for (final error in errors) error.exceptionAsString().split('\n').first,
    ];

/// The distance from the top of [box] to its [baseline] after its real
/// layout.
///
/// Read the way the framework reads it when it verifies a dry baseline:
/// outside of layout a baseline may only be asked for while intrinsics are
/// being checked.
double? realBaseline(RenderBox box, TextBaseline baseline) {
  RenderObject.debugCheckingIntrinsics = true;
  try {
    return box.getDistanceToBaseline(baseline, onlyReal: true);
  } finally {
    RenderObject.debugCheckingIntrinsics = false;
  }
}

/// Sets the test surface to [size] logical pixels until the test ends.
void setSurfaceSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Marks [root] and every render object below it as needing layout and
/// paint, so that the next frame lays out and paints all of them again.
///
/// Boxes whose constraints do not change are otherwise skipped by the next
/// layout, and with them their intrinsic checks.
void markSubtreeDirty(RenderObject root) {
  void visit(RenderObject object) {
    object
      ..markNeedsLayout()
      ..markNeedsPaint();
    object.visitChildren(visit);
  }

  visit(root);
}
