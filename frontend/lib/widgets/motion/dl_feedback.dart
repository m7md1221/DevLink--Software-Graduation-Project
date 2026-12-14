import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/devlink_tokens.dart';
import '../../theme/motion.dart';
import 'dl_motion.dart';

/// The app's [ScaffoldMessenger]. Every plain SnackBar is shown as a DevLink toast: its surface slides up a
/// short way and fades in, instead of Material's height reveal. Call sites keep using `showSnackBar` as before.
/// A SnackBar with an action, a close icon or its own animation style is left exactly as Material draws it.
/// Reduced motion: the toast appears in place; it still fades out.
class DLScaffoldMessenger extends ScaffoldMessenger {
  const DLScaffoldMessenger({super.key, required super.child});

  @override
  ScaffoldMessengerState createState() => DLScaffoldMessengerState();
}

class DLScaffoldMessengerState extends ScaffoldMessengerState {
  // The surface animates itself, so Material's entrance is instant; its fade-out keeps the usual length.
  // Always the same style: a different one would replace the controller of a toast on screen.
  static const _style = AnimationStyle(
      duration: Duration.zero, reverseDuration: Duration(milliseconds: 250));

  @override
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showSnackBar(
      SnackBar snackBar,
      {AnimationStyle? snackBarAnimationStyle}) {
    if (snackBarAnimationStyle != null ||
        snackBar.action != null ||
        snackBar.showCloseIcon == true) {
      return super.showSnackBar(snackBar,
          snackBarAnimationStyle: snackBarAnimationStyle);
    }
    return super
        .showSnackBar(dlToastOf(snackBar), snackBarAnimationStyle: _style);
  }
}

/// [snackBar] with its surface drawn by [DLToast], so the surface can move.
SnackBar dlToastOf(SnackBar snackBar) => SnackBar(
      key: snackBar.key,
      content: DLToast(
        color: snackBar.backgroundColor,
        shape: snackBar.shape,
        elevation: snackBar.elevation,
        padding: snackBar.padding,
        child: snackBar.content,
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      margin: snackBar.margin,
      width: snackBar.width,
      behavior: snackBar.behavior,
      duration: snackBar.duration,
      onVisible: snackBar.onVisible,
      dismissDirection: snackBar.dismissDirection,
      hitTestBehavior: snackBar.hitTestBehavior,
    );

/// A toast's surface. Slides up [DLMotion.nudge] and fades in over `base` when it appears.
class DLToast extends StatefulWidget {
  final Widget child;
  final Color? color;
  final ShapeBorder? shape;
  final double? elevation;
  final EdgeInsetsGeometry? padding;

  const DLToast(
      {super.key,
      required this.child,
      this.color,
      this.shape,
      this.elevation,
      this.padding});

  @override
  State<DLToast> createState() => _DLToastState();
}

class _DLToastState extends State<DLToast> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: DLMotion.base);
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: DLMotion.decelerate);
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
    final theme = Theme.of(context);
    final toast = theme.snackBarTheme;
    final surface = Material(
      color: widget.color ??
          toast.backgroundColor ??
          theme.colorScheme.inverseSurface,
      shape: widget.shape ??
          toast.shape ??
          RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm)),
      elevation: widget.elevation ?? toast.elevation ?? 6,
      // A Material resets the text style to the page's, which is dark on this dark surface.
      textStyle: DefaultTextStyle.of(context).style,
      child: Padding(
        padding: widget.padding ??
            const EdgeInsets.symmetric(
                horizontal: DevLinkTokens.spaceLg, vertical: 14),
        child: widget.child,
      ),
    );
    return AnimatedBuilder(
      animation: _t,
      child: surface,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
            offset: Offset(0, DLMotion.nudge * 2 * (1 - _t.value)),
            child: child),
      ),
    );
  }
}

/// Text for a number that rolls to its new value when it changes. The first value shows at once; digits keep a
/// fixed width so the text does not jump. Screen readers get the final text only. Reduced motion: no roll.
class DLAnimatedCount extends StatelessWidget {
  final int value;
  final String Function(int value) format;
  final TextStyle? style;
  final TextAlign? textAlign;

  const DLAnimatedCount(
      {super.key,
      required this.value,
      required this.format,
      this.style,
      this.textAlign});

  @override
  Widget build(BuildContext context) {
    final style = (this.style ?? DefaultTextStyle.of(context).style)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      label: format(value),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.toDouble()),
        duration: DLMotion.of(context, DLMotion.slow),
        curve: DLMotion.decelerate,
        builder: (context, v, _) =>
            Text(format(v.round()), style: style, textAlign: textAlign),
      ),
    );
  }
}

/// Gives [child] a short pop when [value] changes (never on the first build). [when] can limit it to some
/// changes, such as a status becoming "accepted"; [ring] adds one soft ring that spreads out and fades.
/// Used for the requirement that was just accepted and for unread counts. Reduced motion: nothing moves.
class DLBump extends StatefulWidget {
  final Object? value;
  final Widget child;
  final bool Function(Object? before, Object? now)? when;
  final bool ring;
  final Color? ringColor;

  const DLBump(
      {super.key,
      required this.value,
      required this.child,
      this.when,
      this.ring = false,
      this.ringColor});

  @override
  State<DLBump> createState() => _DLBumpState();
}

class _DLBumpState extends State<DLBump> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: DLMotion.slow, value: 1);

  @override
  void didUpdateWidget(DLBump oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    if (widget.when != null && !widget.when!(oldWidget.value, widget.value)) {
      return;
    }
    if (!DLMotion.reduced(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.ringColor ?? Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        if (t >= 1) return child!;
        // Up to 1.18 in the first third, then settles back with a small overshoot.
        final scale = t < 0.3
            ? 1 + 0.18 * Curves.easeOut.transform(t / 0.3)
            : 1 + 0.18 * (1 - Curves.easeOutBack.transform((t - 0.3) / 0.7));
        return CustomPaint(
          painter: widget.ring ? _RingPainter(t, color) : null,
          child: Transform.scale(scale: scale, child: child),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  final double t;
  final Color color;
  _RingPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Curves.easeOut.transform(t);
    final rect = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.width + 16 * r,
        height: size.height + 16 * r);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.5 * (1 - r)),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t || old.color != color;
}

/// A chat bubble that has just arrived: it fades in and slides in from its own side ([fromEnd] for the
/// viewer's messages), so the thread reads correctly in Arabic too. Bubbles already there when the thread opens
/// pass [play] false. Reduced motion: shown at once.
class DLMessageIn extends StatefulWidget {
  final Widget child;
  final bool play;
  final bool fromEnd;

  const DLMessageIn(
      {super.key, required this.child, this.play = true, this.fromEnd = false});

  @override
  State<DLMessageIn> createState() => _DLMessageInState();
}

class _DLMessageInState extends State<DLMessageIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: DLMotion.base, value: 1);
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: DLMotion.emphasized);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.play && !DLMotion.reduced(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // The end side is on the right in English and on the left in Arabic.
    final sign = (widget.fromEnd ? 1 : -1) * (rtl ? -1 : 1);
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) {
        final t = _t.value;
        if (t >= 1) return child!;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(sign * DLMotion.shift * (1 - t), 4 * (1 - t)),
            child: Transform.scale(
              scale: 0.96 + 0.04 * t,
              alignment: widget.fromEnd
                  ? AlignmentDirectional.bottomEnd
                      .resolve(Directionality.of(context))
                  : AlignmentDirectional.bottomStart
                      .resolve(Directionality.of(context)),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// A short, quiet celebration over the page: the success mark with a small burst of dots, a title and one
/// line. Closes by itself after [stay] or on a tap anywhere. Reduced motion: the card alone, no burst.
Future<void> showDLCelebration(BuildContext context,
    {required String title,
    required String message,
    IconData icon = Icons.check_rounded,
    Duration stay = const Duration(milliseconds: 3200)}) {
  final reduced = DLMotion.reduced(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black26,
    transitionDuration: reduced ? Duration.zero : DLMotion.base,
    transitionBuilder: (context, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: DLMotion.decelerate),
      child: ScaleTransition(
        scale: Tween(begin: 0.94, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: DLMotion.decelerate)),
        child: child,
      ),
    ),
    pageBuilder: (context, _, __) =>
        DLCelebration(title: title, message: message, icon: icon, stay: stay),
  );
}

class DLCelebration extends StatefulWidget {
  final String title;
  final String message;
  final IconData icon;
  final Duration stay;

  const DLCelebration(
      {super.key,
      required this.title,
      required this.message,
      this.icon = Icons.check_rounded,
      this.stay = const Duration(milliseconds: 3200)});

  @override
  State<DLCelebration> createState() => _DLCelebrationState();
}

class _DLCelebrationState extends State<DLCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  Timer? _close;
  Timer? _start;
  bool _reduced = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = DLMotion.reduced(context);
    // The burst follows the mark's circle, which takes about 300 ms to grow.
    if (!_reduced) _start = Timer(DLMotion.fast * 2, () => _burst.forward());
    _close = Timer(widget.stay, () {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _start?.cancel();
    _close?.cancel();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const mark = 72.0;
    return Center(
      child: Material(
        color: scheme.surfaceContainerLowest,
        elevation: 8,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusLg)),
        child: Padding(
          padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: mark * 2.4,
                  height: mark * 1.8,
                  child: Stack(alignment: Alignment.center, children: [
                    if (!_reduced)
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _burst,
                          builder: (context, _) => CustomPaint(
                            painter: _BurstPainter(_burst.value, [
                              scheme.primary,
                              scheme.tertiary,
                              scheme.secondary,
                            ]),
                          ),
                        ),
                      ),
                    DLSuccessMark(icon: widget.icon, size: mark),
                  ]),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                Text(widget.title,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center),
                const SizedBox(height: DevLinkTokens.spaceSm),
                Text(widget.message,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                    textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dots that fly out from the centre and fade. Fixed angles and lengths, so every run (and every test) draws
/// the same picture.
class _BurstPainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  _BurstPainter(this.t, this.colors);

  static const _count = 14;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final c = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    for (var i = 0; i < _count; i++) {
      final angle = (i / _count) * 2 * math.pi + (i.isEven ? 0.12 : -0.08);
      final reach = (i % 3 == 0
                  ? 40.0
                  : i % 3 == 1
                      ? 34.0
                      : 28.0) *
              out +
          30;
      final p = c + Offset(math.cos(angle), math.sin(angle)) * reach;
      final radius = (i % 2 == 0 ? 3.5 : 2.5) * (1 - 0.4 * t);
      canvas.drawCircle(
          p,
          radius,
          Paint()
            ..color = colors[i % colors.length].withValues(alpha: 0.85 * fade));
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}
