import 'dart:async';

import 'package:devlink/theme/motion.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Runs before every test file: tests see the final frame of every animation (as with the platform's
/// reduced-motion setting), so goldens are stable and nothing keeps a timer running. test/motion_test.dart turns
/// motion back on to test the animations themselves.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  DLMotion.forceReduced = true;
  VisibilityDetectorController.instance.updateInterval = Duration.zero;
  await testMain();
}
