import 'package:flutter/widgets.dart';

/// Motion tokens (docs/design/motion/MOTION_SYSTEM.md). Every animation in the app takes its timing from here.
///
/// Rules: motion explains something (where a thing came from, what changed, that an action worked). Nothing
/// moves for decoration. When the platform asks for reduced motion, nothing moves: changes are instant or a
/// plain fade.
class DLMotion {
  DLMotion._();

  // Durations.
  static const Duration fast =
      Duration(milliseconds: 150); // hover, press, small state changes
  static const Duration base =
      Duration(milliseconds: 250); // reveals, cards, tabs
  static const Duration slow =
      Duration(milliseconds: 400); // hero entrance, progress fills, counters

  /// Delay between items of a list or grid appearing one after another.
  static const Duration stagger = Duration(milliseconds: 50);

  /// Longest total stagger, so a long list never keeps the reader waiting.
  static const Duration maxStagger = Duration(milliseconds: 300);

  // Curves (Material 3 easing).
  /// Things that move on screen from one place to another.
  static const Curve standard = Cubic(0.2, 0, 0, 1);

  /// Entrances that should feel deliberate: hero, dialogs, success moments.
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;

  /// Things that arrive from off screen or from nothing: reveals, toasts, list items.
  static const Curve decelerate = Cubic(0, 0, 0, 1);

  /// Things that leave.
  static const Curve accelerate = Cubic(0.3, 0, 1, 1);

  // Distances in logical pixels.
  static const double nudge = 8; // list items, small reveals
  static const double shift = 16; // cards, sections
  static const double travel = 24; // hero pieces, toasts

  /// Hover lift for cards and buttons.
  static const double hoverLift = 3;
  static const double hoverScale = 1.015;

  /// Set by tests (and by the platform's reduced-motion setting) to show every final frame at once.
  static bool forceReduced = false;

  /// True when nothing should move: the user's platform setting, or tests.
  static bool reduced(BuildContext context) =>
      forceReduced || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// [duration] normally; zero when motion is reduced.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;

  /// Stagger delay for the [index]th item, capped at [maxStagger].
  static Duration staggerFor(int index) {
    final ms = stagger.inMilliseconds * index;
    return Duration(
        milliseconds:
            ms > maxStagger.inMilliseconds ? maxStagger.inMilliseconds : ms);
  }
}
