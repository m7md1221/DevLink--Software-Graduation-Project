import 'package:flutter/material.dart';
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
