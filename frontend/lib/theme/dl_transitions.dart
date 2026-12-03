import 'package:flutter/material.dart';

/// Fade-through: the old page fades out first, then the new page fades in with a slight rise,
/// so the two never show at the same time. No transition at all when the platform asks for reduced motion.
class DLFadeThroughTransitionsBuilder extends PageTransitionsBuilder {
  const DLFadeThroughTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeDisableAnimationsOf(context) == true) return child;
    // Incoming page: invisible for the first 35%, then fades and rises in.
    final enter = CurvedAnimation(parent: animation, curve: const Interval(0.35, 1, curve: Curves.easeOutCubic));
    // Outgoing page: gone within the first 35%, before the new one starts to show.
    final exit = CurvedAnimation(parent: secondaryAnimation, curve: const Interval(0, 0.35, curve: Curves.easeIn));
    return FadeTransition(
      opacity: ReverseAnimation(exit),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(enter),
          child: child,
        ),
      ),
    );
  }
}
