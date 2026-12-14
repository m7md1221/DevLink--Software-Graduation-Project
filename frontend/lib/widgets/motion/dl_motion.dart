import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../l10n/language.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/motion.dart';

/// Shows [child] with a short fade and rise the first time it scrolls into view. Items of one group pass their
/// [index] so they arrive in reading order. Reduced motion: shown at once, nothing moves.
class DLReveal extends StatefulWidget {
  final Widget child;
  final int index;
  final double distance;

  const DLReveal(
      {super.key,
      required this.child,
      this.index = 0,
      this.distance = DLMotion.shift});

  @override
  State<DLReveal> createState() => _DLRevealState();
}

class _DLRevealState extends State<DLReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: DLMotion.base);
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: DLMotion.decelerate);
  final Key _key = UniqueKey();
  // Keeps the child's state when the finished reveal drops its wrappers.
  final GlobalKey _childKey = GlobalKey();
  bool _started = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
  }

  void _onVisible(VisibilityInfo info) {
    if (_started || info.visibleFraction < 0.1 || !mounted) return;
    _started = true;
    Future.delayed(DLMotion.staggerFor(widget.index), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = KeyedSubtree(key: _childKey, child: widget.child);
    // Once shown, the detector and its layer go: a long page would otherwise
    // keep measuring dozens of them on every scroll frame.
    if (_done || DLMotion.reduced(context)) return child;
    return VisibilityDetector(
      key: _key,
      onVisibilityChanged: _onVisible,
      child: AnimatedBuilder(
        animation: _t,
        child: child,
        builder: (context, child) => Opacity(
          opacity: _t.value,
          child: Transform.translate(
              offset: Offset(0, widget.distance * (1 - _t.value)),
              child: child),
        ),
      ),
    );
  }
}

/// One-shot entrance for content that appears because of an action (suggestions, a new card). Reduced motion:
/// plain child.
Widget dlEnter(BuildContext context, Widget child,
    {int index = 0, double distance = DLMotion.nudge}) {
  if (DLMotion.reduced(context)) return child;
  return child
      .animate(delay: DLMotion.staggerFor(index))
      .fadeIn(duration: DLMotion.base, curve: DLMotion.decelerate)
      .moveY(
          begin: distance,
          end: 0,
          duration: DLMotion.base,
          curve: DLMotion.decelerate);
}

/// Lifts a card a few pixels with a softer, wider shadow while the pointer is over it, and draws a focus ring
/// while something inside it has keyboard focus. Reduced motion: the shadow changes, nothing moves.
class DLHoverLift extends StatefulWidget {
  final Widget child;
  final double radius;
  final bool scale;

  const DLHoverLift(
      {super.key,
      required this.child,
      this.radius = DevLinkTokens.radiusMd,
      this.scale = false});

  @override
  State<DLHoverLift> createState() => _DLHoverLiftState();
}

class _DLHoverLiftState extends State<DLHoverLift> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final reduced = DLMotion.reduced(context);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final keyboard =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final lift = _hover && !reduced;
    final matrix = Matrix4.identity();
    if (lift) {
      matrix.translateByDouble(0, -DLMotion.hoverLift, 0, 1);
      if (widget.scale) {
        matrix.scaleByDouble(DLMotion.hoverScale, DLMotion.hoverScale, 1, 1);
      }
    }
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (f) => setState(() => _focus = f),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedContainer(
          duration: reduced ? Duration.zero : DLMotion.fast,
          curve: DLMotion.standard,
          transform: matrix,
          transformAlignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(
                    alpha:
                        _hover ? (dark ? 0.45 : 0.12) : (dark ? 0.25 : 0.05)),
                blurRadius: _hover ? 24 : 8,
                offset: Offset(0, _hover ? 10 : 2),
              ),
            ],
          ),
          foregroundDecoration: _focus && keyboard
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: Border.all(color: scheme.primary, width: 2),
                )
              : null,
          child: widget.child,
        ),
      ),
    );
  }
}

/// A number that counts up from zero the first time it is seen. Digits keep a fixed width so the text does not
/// jump. Reduced motion: the final number at once.
class DLCountUp extends StatefulWidget {
  final int value;
  final TextStyle? style;
  final String suffix;

  const DLCountUp(
      {super.key, required this.value, this.style, this.suffix = ''});

  @override
  State<DLCountUp> createState() => _DLCountUpState();
}

class _DLCountUpState extends State<DLCountUp> {
  final Key _key = UniqueKey();
  bool _seen = false;

  String _format(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return ltr('$b${widget.suffix}');
  }

  @override
  Widget build(BuildContext context) {
    final style = (widget.style ?? const TextStyle())
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final semantics = _format(widget.value);
    if (DLMotion.reduced(context)) return Text(semantics, style: style);
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: VisibilityDetector(
        key: _key,
        onVisibilityChanged: (info) {
          if (!_seen && info.visibleFraction > 0.4 && mounted) {
            setState(() => _seen = true);
          }
        },
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: _seen ? widget.value.toDouble() : 0),
          duration: DLMotion.slow * 3,
          curve: DLMotion.decelerate,
          builder: (context, v, _) => Text(_format(v.round()), style: style),
        ),
      ),
    );
  }
}

/// A slow, endless row of chips that shows breadth (domains and skills). Stops while the pointer is over it and
/// while it is off screen. Runs toward the reading direction's end, so it reverses in Arabic. Reduced motion: a
/// static, wrapped list.
class DLMarquee extends StatefulWidget {
  final List<Widget> children;
  final double gap;

  /// Logical pixels per second.
  final double speed;

  /// Height of one row of chips.
  final double height;

  const DLMarquee(
      {super.key,
      required this.children,
      this.gap = DevLinkTokens.spaceMd,
      this.speed = 28,
      this.height = 44});

  @override
  State<DLMarquee> createState() => _DLMarqueeState();
}

class _DLMarqueeState extends State<DLMarquee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 30));
  final GlobalKey _rowKey = GlobalKey();
  final Key _visKey = UniqueKey();
  double _width = 0;
  bool _visible = false;
  bool _hover = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    final box = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !mounted) return;
    final width = box.size.width;
    if (width <= 0 || width == _width) return;
    _width = width;
    _c.duration = Duration(milliseconds: (width / widget.speed * 1000).round());
    _sync();
  }

  void _sync() {
    final run = _visible && !_hover && _width > 0;
    if (run && !_c.isAnimating) {
      _c.repeat();
    } else if (!run && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _row({Key? key}) =>
      Row(key: key, mainAxisSize: MainAxisSize.min, children: [
        for (final child in widget.children)
          Padding(
              padding: EdgeInsetsDirectional.only(end: widget.gap),
              child: child),
      ]);

  @override
  Widget build(BuildContext context) {
    if (DLMotion.reduced(context)) {
      return Wrap(
          spacing: widget.gap,
          runSpacing: widget.gap,
          alignment: WrapAlignment.center,
          children: widget.children);
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return VisibilityDetector(
      key: _visKey,
      onVisibilityChanged: (info) {
        _visible = info.visibleFraction > 0;
        if (mounted) _sync();
      },
      child: MouseRegion(
        onEnter: (_) {
          _hover = true;
          _sync();
        },
        onExit: (_) {
          _hover = false;
          _sync();
        },
        child: SizedBox(
          height: widget.height,
          child: ClipRect(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, child) => OverflowBox(
                  alignment: AlignmentDirectional.centerStart,
                  maxWidth: double.infinity,
                  child: Transform.translate(
                      offset: Offset((rtl ? 1 : -1) * _c.value * _width, 0),
                      child: child),
                ),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [_row(key: _rowKey), _row()]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Marks when a list's content arrived. Items built inside the first [window] after that arrive with a short
/// stagger; items built later (scrolled into view, or rebuilt) appear as they are, so scrolling back up never
/// replays the entrance. Change [round] when new content arrives (a reload, a new filter) to play it again.
class DLEntranceScope extends StatefulWidget {
  final Widget child;
  final Object? round;
  static const window = Duration(milliseconds: 600);

  const DLEntranceScope({super.key, required this.child, this.round});

  @override
  State<DLEntranceScope> createState() => _DLEntranceScopeState();
}

// Time is read from the frame clock (what the screen shows), which tests can also move on.
Duration _frameNow() => SchedulerBinding.instance.currentSystemFrameTimeStamp;

class _DLEntranceScopeState extends State<DLEntranceScope> {
  late Duration _start = _frameNow();

  @override
  void didUpdateWidget(DLEntranceScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.round != widget.round) _start = _frameNow();
  }

  @override
  Widget build(BuildContext context) =>
      _DLEntranceInfo(start: _start, child: widget.child);
}

class _DLEntranceInfo extends InheritedWidget {
  final Duration start;
  const _DLEntranceInfo({required this.start, required super.child});

  @override
  bool updateShouldNotify(_DLEntranceInfo oldWidget) => false;

  bool get arriving => _frameNow() - start <= DLEntranceScope.window;
}

/// A list item: staggered fade and rise while its list is arriving (see [DLEntranceScope]), plain otherwise.
/// Only the first eight items take part, so a long list is never slow to settle.
Widget dlListItem(BuildContext context, int index, Widget child) {
  final info = context.getInheritedWidgetOfExactType<_DLEntranceInfo>();
  if (info == null) return child;
  return _DLListEntrance(index: index, start: info.start, child: child);
}

// The wrapper is always there, animating or not, so a rebuild after the arrival never changes the tree above
// the item (which would reset the item's own state).
class _DLListEntrance extends StatefulWidget {
  final int index;
  final Duration start;
  final Widget child;
  const _DLListEntrance(
      {required this.index, required this.start, required this.child});

  @override
  State<_DLListEntrance> createState() => _DLListEntranceState();
}

class _DLListEntranceState extends State<_DLListEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: DLMotion.base, value: 1);
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: DLMotion.decelerate);
  Timer? _delay;
  bool _decided = false;

  bool get _arriving =>
      widget.index < 8 &&
      _frameNow() - widget.start <= DLEntranceScope.window &&
      !DLMotion.reduced(context);

  void _play() {
    _delay?.cancel();
    _c.value = 0;
    _delay = Timer(DLMotion.staggerFor(widget.index), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    if (_arriving) _play();
  }

  @override
  void didUpdateWidget(_DLListEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.start != widget.start && _arriving) _play();
  }

  @override
  void dispose() {
    _delay?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _t,
        child: AnimatedBuilder(
          animation: _t,
          child: widget.child,
          builder: (context, child) => Transform.translate(
              offset: Offset(0, DLMotion.nudge * (1 - _t.value)), child: child),
        ),
      );
}

/// The mark at the top of a success dialog: the circle grows in with a small overshoot, then the icon pops in,
/// then one soft ring spreads out and fades. Reduced motion: the finished mark, still.
class DLSuccessMark extends StatefulWidget {
  final IconData icon;
  final Color? color;
  final Color? onColor;
  final double size;

  const DLSuccessMark(
      {super.key,
      this.icon = Icons.check_rounded,
      this.color,
      this.onColor,
      this.size = 72});

  @override
  State<DLSuccessMark> createState() => _DLSuccessMarkState();
}

class _DLSuccessMarkState extends State<DLSuccessMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: DLMotion.slow + DLMotion.base);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (DLMotion.reduced(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = widget.color ?? scheme.primary;
    final onColor = widget.onColor ?? scheme.onPrimary;
    final s = widget.size;
    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        width: s * 1.5,
        height: s * 1.5,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final circle = Curves.easeOutBack
                .transform(const Interval(0, 0.55).transform(t));
            final icon = Curves.easeOutBack
                .transform(const Interval(0.35, 0.8).transform(t));
            final ring = const Interval(0.45, 1).transform(t);
            return Stack(alignment: Alignment.center, children: [
              if (ring > 0 && ring < 1)
                Container(
                  width: s * (1 + 0.45 * ring),
                  height: s * (1 + 0.45 * ring),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: color.withValues(alpha: 0.35 * (1 - ring)),
                        width: 2),
                  ),
                ),
              Transform.scale(
                scale: 0.6 + 0.4 * circle,
                child: Opacity(
                  opacity: circle.clamp(0.0, 1.0),
                  child: Container(
                    width: s,
                    height: s,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                    child: Transform.scale(
                      scale: icon,
                      child: Icon(widget.icon, color: onColor, size: s * 0.5),
                    ),
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

/// An [IndexedStack] (every tab stays alive and keeps its scroll position) whose newly chosen tab fades in
/// over `base`, so switching tabs reads as a change of place rather than a cut. Reduced motion: a plain cut.
class DLFadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const DLFadeIndexedStack(
      {super.key, required this.index, required this.children});

  @override
  State<DLFadeIndexedStack> createState() => _DLFadeIndexedStackState();
}

class _DLFadeIndexedStackState extends State<DLFadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: DLMotion.base, value: 1);
  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: DLMotion.decelerate);

  @override
  void didUpdateWidget(DLFadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && !DLMotion.reduced(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fade,
        child: IndexedStack(index: widget.index, children: widget.children),
      );
}
