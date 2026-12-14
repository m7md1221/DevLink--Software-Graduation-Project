import 'dart:async';

import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../l10n/language.dart';
import '../../../theme/devlink_tokens.dart';
import '../../../theme/dl_context.dart';
import '../../../theme/motion.dart';
import '../../../widgets/dl/dl_brand.dart';
import '../../../widgets/dl/dl_components.dart';
import '../../../widgets/dl/dl_widgets.dart';
import '../../../services/engagement_service.dart' show acceptedLabel;

/// A bundled photo (docs/design/motion/IMAGE_CREDITS.md). Until a photo is bundled, or if it cannot be read, a
/// drawn scene tile takes its place at the same size, so the layout never shifts.
class LandingPhoto extends StatelessWidget {
  final String asset;
  final IconData icon;
  final String label;
  final double width;
  final double height;
  final double radius;

  const LandingPhoto(
      {super.key,
      required this.asset,
      required this.icon,
      required this.label,
      required this.width,
      required this.height,
      this.radius = DevLinkTokens.radiusLg});

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final reduced = DLMotion.reduced(context);
    final tint = BoxDecoration(
      gradient: LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [scheme.primaryContainer, scheme.tertiaryContainer],
      ),
    );
    final fallback = DecoratedBox(
      decoration: tint,
      child: Center(
          child: Icon(icon,
              size: (width < height ? width : height) * 0.36,
              color: scheme.onPrimaryContainer.withValues(alpha: 0.8))),
    );
    return Semantics(
      image: true,
      label: label,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: width,
          height: height,
          child: Image.asset(
            asset,
            width: width,
            height: height,
            fit: BoxFit.cover,
            // Decode at most twice the shown size (sharp on 2x screens, light on memory). A full-width
            // photo is bundled at its final size, so it decodes as it is.
            cacheWidth: width.isFinite ? (width * 2).round() : null,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => fallback,
            // The slot keeps its size and tint while the photo decodes, then the photo fades in.
            frameBuilder: (context, child, frame, syncLoaded) {
              if (syncLoaded || reduced) {
                return frame == null ? DecoratedBox(decoration: tint) : child;
              }
              return DecoratedBox(
                decoration: tint,
                child: AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: DLMotion.base,
                  curve: DLMotion.decelerate,
                  child: child,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The landing hero: what DevLink is, one main action, the role choice, and the product shown working.
class LandingHero extends StatefulWidget {
  final String role;
  final ValueChanged<String> onRoleChanged;
  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;

  const LandingHero(
      {super.key,
      required this.role,
      required this.onRoleChanged,
      required this.onGetStarted,
      required this.onSignIn});

  @override
  State<LandingHero> createState() => _LandingHeroState();
}

class _LandingHeroState extends State<LandingHero>
    with SingleTickerProviderStateMixin {
  // One entrance: the words first, then the product "settles" into place (pattern 14).
  late final AnimationController _entrance =
      AnimationController(vsync: this, duration: DLMotion.slow * 2);

  @override
  void initState() {
    super.initState();
    _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (DLMotion.reduced(context)) _entrance.value = 1;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1024;
    final copyIn = CurvedAnimation(
        parent: _entrance,
        curve: const Interval(0, 0.6, curve: DLMotion.decelerate));
    final visualIn = CurvedAnimation(
        parent: _entrance,
        curve: const Interval(0.25, 1, curve: DLMotion.emphasized));
    final copy = AnimatedBuilder(
      animation: copyIn,
      builder: (context, child) => Opacity(
        opacity: copyIn.value,
        child: Transform.translate(
            offset: Offset(0, DLMotion.shift * (1 - copyIn.value)),
            child: child),
      ),
      child: _copy(context, wide),
    );
    final visual = AnimatedBuilder(
      animation: visualIn,
      builder: (context, child) => Opacity(
        opacity: visualIn.value,
        child:
            Transform.scale(scale: 0.97 + 0.03 * visualIn.value, child: child),
      ),
      child: _HeroVisual(wide: wide),
    );
    return Stack(children: [
      const Positioned.fill(child: DLBlueprintGrid()),
      DLBand(
        top: wide ? DevLinkTokens.space3xl * 2 : DevLinkTokens.space2xl,
        bottom: wide ? DevLinkTokens.space3xl * 1.5 : DevLinkTokens.space3xl,
        child: wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(flex: 6, child: copy),
                const SizedBox(width: DevLinkTokens.space3xl),
                Expanded(flex: 6, child: visual),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                copy,
                const SizedBox(height: DevLinkTokens.space2xl),
                Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: visual)),
              ]),
      ),
    ]);
  }

  Widget _copy(BuildContext context, bool wide) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.symmetric(
            horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceXs),
        decoration: BoxDecoration(
            color: context.cs.primaryContainer,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusFull)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.format_list_numbered_rounded,
              size: DevLinkTokens.iconSm, color: context.cs.onPrimaryContainer),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Flexible(
              child: Text(tr('Clear scope for small projects'),
                  style: context.tt.labelLarge
                      ?.copyWith(color: context.cs.onPrimaryContainer))),
        ]),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      Semantics(
        header: true,
        child: Text(
            tr(
                'Projects with clear scope, delivered requirement by requirement.'),
            style: (wide
                    ? context.tt.displayMedium?.copyWith(fontSize: 52)
                    : context.tt.displaySmall)
                ?.copyWith(height: 1.1, letterSpacing: -0.5)),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Text(
          tr('Write what you need as numbered requirements. Programmers answer each one, and the same list is used to check the delivery.'),
          style: context.tt.bodyLarge?.copyWith(
              color: context.cs.onSurfaceVariant,
              fontSize: DevLinkTokens.fontTitle,
              height: 1.55),
        ),
      ),
      const SizedBox(height: DevLinkTokens.spaceXl),
      Text(tr('I am a'), style: context.tt.labelLarge),
      const SizedBox(height: DevLinkTokens.spaceSm),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(
              value: 'Customer',
              label: Text(tr('Customer')),
              icon: const Icon(Icons.person_outline_rounded)),
          ButtonSegment(
              value: 'Programmer',
              label: Text(tr('Programmer')),
              icon: const Icon(Icons.code_rounded)),
        ],
        selected: {widget.role},
        showSelectedIcon: false,
        onSelectionChanged: (s) => widget.onRoleChanged(s.first),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      Wrap(
          spacing: DevLinkTokens.spaceMd,
          runSpacing: DevLinkTokens.spaceSm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton(
              onPressed: widget.onGetStarted,
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  padding: const EdgeInsets.symmetric(
                      horizontal: DevLinkTokens.spaceXl)),
              child: DLButtonLabel(tr('Get started'),
                  icon: Icons.arrow_forward_rounded),
            ),
            OutlinedButton(
              onPressed: widget.onSignIn,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
              child: Text(tr('Sign in as ${widget.role.toLowerCase()}')),
            ),
          ]),
      const SizedBox(height: DevLinkTokens.spaceLg),
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.verified_outlined,
            size: DevLinkTokens.iconSm, color: context.dl.success),
        const SizedBox(width: DevLinkTokens.spaceSm),
        Flexible(
            child: Text(
                tr('The list you post is the list the work is checked against.'),
                style: context.tt.bodySmall)),
      ]),
    ]);
  }
}

/// The photo collage with the live product card in front of it.
class _HeroVisual extends StatelessWidget {
  final bool wide;
  const _HeroVisual({required this.wide});

  @override
  Widget build(BuildContext context) {
    final photos = [
      LandingPhoto(
          asset: 'assets/images/landing/clinic.webp',
          icon: Icons.medical_services_outlined,
          label: tr('A clinic owner at her desk'),
          width: 0,
          height: 0),
      LandingPhoto(
          asset: 'assets/images/landing/cafe.webp',
          icon: Icons.local_cafe_outlined,
          label: tr('A café owner behind the counter'),
          width: 0,
          height: 0),
      LandingPhoto(
          asset: 'assets/images/landing/developer.webp',
          icon: Icons.code_rounded,
          label: tr('A programmer at work'),
          width: 0,
          height: 0),
      LandingPhoto(
          asset: 'assets/images/landing/workshop.webp',
          icon: Icons.handyman_outlined,
          label: tr('A craftsman at his workbench'),
          width: 0,
          height: 0),
      LandingPhoto(
          asset: 'assets/images/landing/shop.webp',
          icon: Icons.storefront_outlined,
          label: tr('A shopkeeper at his stall'),
          width: 0,
          height: 0),
    ];
    LandingPhoto sized(int i, double w, double h, {double? radius}) =>
        LandingPhoto(
            asset: photos[i].asset,
            icon: photos[i].icon,
            label: photos[i].label,
            width: w,
            height: h,
            radius: radius ?? DevLinkTokens.radiusLg);

    if (!wide) {
      return Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < photos.length; i++) ...[
            if (i > 0) const SizedBox(width: DevLinkTokens.spaceSm),
            sized(i, 56, 56, radius: 28),
          ],
        ]),
        const SizedBox(height: DevLinkTokens.spaceLg),
        const LiveProjectCard(),
      ]);
    }
    // Photos sit around the card, partly behind it, like a desk of people the product serves.
    // The card sets the height (it is taller in Arabic); the photos are placed around it.
    return Stack(clipBehavior: Clip.none, children: [
      PositionedDirectional(
          top: 0, start: 0, child: sized(0, 180, 180, radius: 90)),
      PositionedDirectional(
          top: 16, end: 0, child: sized(1, 120, 120, radius: 60)),
      PositionedDirectional(bottom: 0, end: 8, child: sized(2, 220, 150)),
      PositionedDirectional(
          bottom: 24, start: 0, child: sized(3, 110, 110, radius: 55)),
      // Partly behind the card's top edge, between the two larger circles.
      PositionedDirectional(
          top: 0, start: 200, child: sized(4, 90, 90, radius: 45)),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 56, horizontal: 48),
        child: Center(child: SizedBox(width: 400, child: LiveProjectCard())),
      ),
    ]);
  }
}

/// An example project card that shows the product's loop on its own: an applicant arrives, requirements are
/// accepted one by one, and the "accepted" bar fills. Repeats gently; pauses off screen. Reduced motion: the
/// finished state, still.
class LiveProjectCard extends StatefulWidget {
  const LiveProjectCard({super.key});

  @override
  State<LiveProjectCard> createState() => _LiveProjectCardState();
}

class _LiveProjectCardState extends State<LiveProjectCard>
    with SingleTickerProviderStateMixin {
  static const _loop = Duration(seconds: 9);
  // Three of four requirements are accepted; the fourth stays open, as in real work.
  static const _tickAt = [0.24, 0.36, 0.48];
  static const _applicantAt = 0.08;
  static const _resetAt = 0.9;

  // The card only changes inside these windows. Between them a timer waits
  // instead of the ticker, so the page draws no frames while nothing moves.
  static const _steps = <(double end, bool moves)>[
    (_applicantAt, false),
    (_applicantAt + 0.08, true),
    (0.24, false),
    (0.28, true),
    (0.36, false),
    (0.40, true),
    (0.48, false),
    (0.52, true),
    (_resetAt, false),
    (1.0, true),
  ];

  late final AnimationController _c = AnimationController(vsync: this);
  final Key _visKey = UniqueKey();
  bool _running = false;
  int _run = 0;
  Timer? _hold;

  @override
  void dispose() {
    _hold?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _onVisibility(VisibilityInfo info) {
    if (!mounted) return;
    final visible = info.visibleFraction > 0.2;
    if (visible && !_running) {
      _running = true;
      _c.value = 0;
      _step(0, ++_run);
    } else if (!visible && _running) {
      _running = false;
      _hold?.cancel();
      _c.stop();
    }
  }

  void _step(int i, int run) {
    if (!mounted || run != _run) return;
    if (i == _steps.length) {
      _c.value = 0;
      i = 0;
    }
    final (end, moves) = _steps[i];
    final time = _loop * (end - _c.value);
    if (moves) {
      _c
          .animateTo(end, duration: time, curve: Curves.linear)
          .then((_) => _step(i + 1, run));
    } else {
      _hold = Timer(time, () {
        _c.value = end;
        _step(i + 1, run);
      });
    }
  }

  /// 0 → 1 over [span] of the loop starting at [at]; holds at 1 until the reset, then fades back to 0.
  double _phase(double t, double at, {double span = 0.06}) {
    if (t >= _resetAt) {
      return (1 - (t - _resetAt) / (1 - _resetAt)).clamp(0, 1) *
          (t >= at ? 1 : 0);
    }
    return ((t - at) / span).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = DLMotion.reduced(context);
    final card = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            _card(context, reduced ? 0.6 : _c.value, still: reduced),
      ),
    );
    return Semantics(
      label: tr('Example project: 3 of 4 requirements accepted'),
      excludeSemantics: true,
      child: reduced
          ? card
          : VisibilityDetector(
              key: _visKey, onVisibilityChanged: _onVisibility, child: card),
    );
  }

  Widget _card(BuildContext context, double t, {bool still = false}) {
    final reqs = [
      tr('A patient can book a visit from a phone in under two minutes.'),
      tr('The clinic gets a reminder list every evening at 6 pm.'),
      tr('Two patients cannot book the same slot at once.'),
      tr('Patients get an SMS reminder the day before their visit.'),
    ];
    final ticks = [
      for (final at in _tickAt) still ? 1.0 : _phase(t, at, span: 0.04)
    ];
    final acceptedSoFar = ticks.fold<double>(0, (a, b) => a + b);
    final applicant = still ? 1.0 : _phase(t, _applicantAt, span: 0.08);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return DLDepthCard(
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Text(tr('Booking app for a dental clinic'),
                      style: context.tt.titleMedium)),
              const SizedBox(width: DevLinkTokens.spaceSm),
              DLStatusChip(
                  label: tr('In progress'),
                  icon: Icons.schedule_rounded,
                  kind: DLChipKind.info),
            ]),
            const SizedBox(height: DevLinkTokens.spaceXs),
            Text(
                '${formatBudget(600, 900)} · ${formatDeadline(21)} · ${requirementsLabel(reqs.length)}',
                style: context.tt.bodyMedium
                    ?.copyWith(color: context.cs.onSurfaceVariant)),
            const SizedBox(height: DevLinkTokens.spaceMd),
            // The applicant slides in from the reading direction's end.
            Opacity(
              opacity: applicant,
              child: Transform.translate(
                offset: Offset(
                    (rtl ? -1 : 1) * DLMotion.travel * (1 - applicant), 0),
                child: Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                  decoration: BoxDecoration(
                    color: context.cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(color: context.cs.outlineVariant),
                  ),
                  child: Row(children: [
                    DLAvatar(name: tr('Hala Codes'), size: 32),
                    const SizedBox(width: DevLinkTokens.spaceSm),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('Hala Codes'),
                                style: context.tt.labelLarge),
                            Text(tr('Answered all 4 requirements'),
                                style: context.tt.bodySmall),
                          ]),
                    ),
                    Text(formatBudget(750, 750), style: context.tt.titleSmall),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: DevLinkTokens.spaceSm),
            for (var i = 0; i < reqs.length; i++) ...[
              if (i > 0) const DLDashedDivider(),
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceSm),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DLNumberChip(i + 1),
                      const SizedBox(width: DevLinkTokens.spaceMd),
                      Expanded(
                          child: Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child:
                                  Text(reqs[i], style: context.tt.bodyMedium))),
                      const SizedBox(width: DevLinkTokens.spaceSm),
                      _Tick(progress: i < ticks.length ? ticks[i] : 0),
                    ]),
              ),
            ],
            const SizedBox(height: DevLinkTokens.spaceSm),
            _AcceptedBar(value: acceptedSoFar, total: reqs.length),
          ]),
    );
  }
}

/// An open circle that becomes a green check: the check grows in with a small overshoot.
class _Tick extends StatelessWidget {
  final double progress;
  const _Tick({required this.progress});

  @override
  Widget build(BuildContext context) {
    const size = DevLinkTokens.iconMd;
    if (progress <= 0) {
      return Icon(Icons.radio_button_unchecked_rounded,
          size: size, color: context.cs.outline);
    }
    final scale = Curves.easeOutBack.transform(progress.clamp(0.0, 1.0));
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        Opacity(
            opacity: 1 - progress,
            child: Icon(Icons.radio_button_unchecked_rounded,
                size: size, color: context.cs.outline)),
        Transform.scale(
            scale: scale,
            child: Icon(Icons.check_circle_rounded,
                size: size, color: context.dl.success)),
      ]),
    );
  }
}

/// "Requirements … n of m accepted" with a bar that follows [value] smoothly (it may be fractional mid-tick).
class _AcceptedBar extends StatelessWidget {
  final double value;
  final int total;
  const _AcceptedBar({required this.value, required this.total});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(tr('Requirements'), style: context.tt.labelLarge)),
        Text(acceptedLabel(value.round(), total), style: context.tt.labelLarge),
      ]),
      const SizedBox(height: DevLinkTokens.spaceSm),
      ClipRRect(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
        child: LinearProgressIndicator(
          value: total == 0 ? 0 : value / total,
          minHeight: 8,
          backgroundColor: context.cs.surfaceContainerHigh,
          color: context.dl.success,
        ),
      ),
    ]);
  }
}
