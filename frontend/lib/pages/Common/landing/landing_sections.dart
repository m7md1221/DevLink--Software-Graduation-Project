import 'dart:async';

import 'package:flutter/material.dart';

import '../../../demo/demo_content.dart';
import '../../../l10n/language.dart';
import '../../../services/public_service.dart';
import '../../../theme/devlink_tokens.dart';
import '../../../theme/dl_context.dart';
import '../../../theme/motion.dart';
import '../../../widgets/dl/dl_brand.dart';
import '../../../widgets/dl/dl_components.dart';
import '../../../widgets/dl/dl_top_bar.dart' show DLWordmark;
import '../../../widgets/dl/dl_widgets.dart';
import '../../../widgets/dl/points_widgets.dart' show levelIcon;
import '../../../widgets/motion/dl_motion.dart';
import 'landing_hero.dart' show LandingPhoto;

/// Section heading used by every landing section: eyebrow, title, one line of support.
class LandingHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? body;
  final bool center;

  const LandingHeading(
      {super.key,
      required this.eyebrow,
      required this.title,
      this.body,
      this.center = false});

  @override
  Widget build(BuildContext context) {
    final align = center ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final textAlign = center ? TextAlign.center : TextAlign.start;
    return Column(crossAxisAlignment: align, children: [
      Text(eyebrow.toUpperCase(),
          style: context.tt.labelLarge
              ?.copyWith(color: context.cs.primary, letterSpacing: 1.2),
          textAlign: textAlign),
      const SizedBox(height: DevLinkTokens.spaceSm),
      Semantics(
          header: true,
          child: Text(title,
              style: context.tt.headlineLarge?.copyWith(height: 1.15),
              textAlign: textAlign)),
      if (body != null) ...[
        const SizedBox(height: DevLinkTokens.spaceSm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Text(body!,
              style: context.tt.bodyLarge
                  ?.copyWith(color: context.cs.onSurfaceVariant, height: 1.5),
              textAlign: textAlign),
        ),
      ],
      const SizedBox(height: DevLinkTokens.spaceXl),
    ]);
  }
}

/// Lays out [children] in up to [columns] equal columns, one column on phones.
class LandingGrid extends StatelessWidget {
  final List<Widget> children;
  final int columns;
  final double minWidth;

  const LandingGrid(
      {super.key,
      required this.children,
      this.columns = 3,
      this.minWidth = 260});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final n = (c.maxWidth / minWidth).floor().clamp(1, columns);
      const gap = DevLinkTokens.spaceLg;
      final w = (c.maxWidth - gap * (n - 1)) / n;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final child in children) SizedBox(width: w, child: child)
      ]);
    });
  }
}

/// A card surface with a hover lift, used by every landing card.
class LandingCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  const LandingCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(DevLinkTokens.spaceXl),
      this.color});

  @override
  Widget build(BuildContext context) {
    return DLHoverLift(
      radius: DevLinkTokens.radiusLg,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? context.cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusLg),
          border: Border.all(color: context.cs.outlineVariant),
        ),
        child: child,
      ),
    );
  }
}

/// A green result chip whose text wraps instead of overflowing (long Arabic labels on phones).
class LandingChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const LandingChip({super.key, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final fg = context.dl.onSuccessC;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
      decoration: BoxDecoration(
          color: context.dl.successC,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm)),
      child: Text.rich(
        TextSpan(children: [
          WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(icon, size: DevLinkTokens.iconSm, color: fg)),
          const WidgetSpan(child: SizedBox(width: DevLinkTokens.spaceXs)),
          TextSpan(text: label),
        ]),
        style: context.tt.bodySmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// ───────────────────────────── Stats ─────────────────────────────

/// Four live counters. Hidden until the server answers; hidden entirely when it cannot be reached, so the page
/// never shows zeros it cannot vouch for.
class LandingStats extends StatefulWidget {
  final Future<PublicStats?> Function() load;
  const LandingStats({super.key, this.load = PublicApi.stats});

  @override
  State<LandingStats> createState() => _LandingStatsState();
}

class _LandingStatsState extends State<LandingStats> {
  late final Future<PublicStats?> _stats = widget.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PublicStats?>(
      future: _stats,
      builder: (context, snap) {
        final s = snap.data;
        // Fixed height while loading, so nothing below jumps when the numbers arrive.
        if (s == null) {
          return SizedBox(
              height: snap.connectionState == ConnectionState.done ? 0 : 120);
        }
        final items = [
          (s.projects, tr('projects posted'), Icons.assignment_outlined),
          (
            s.requirementsAccepted,
            tr('requirements accepted'),
            Icons.task_alt_rounded
          ),
          (s.programmers, tr('programmers'), Icons.code_rounded),
          (
            s.completedEngagements,
            tr('projects completed'),
            Icons.verified_outlined
          ),
        ];
        return DLBand(
          top: DevLinkTokens.spaceXl,
          bottom: DevLinkTokens.spaceXl,
          child: LandingGrid(columns: 4, minWidth: 200, children: [
            for (var i = 0; i < items.length; i++)
              DLReveal(
                index: i,
                child: Row(children: [
                  Icon(items[i].$3,
                      color: context.cs.primary, size: DevLinkTokens.iconLg),
                  const SizedBox(width: DevLinkTokens.spaceMd),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DLCountUp(
                              value: items[i].$1,
                              style: context.tt.headlineLarge
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(items[i].$2,
                              style: context.tt.bodyMedium?.copyWith(
                                  color: context.cs.onSurfaceVariant)),
                        ]),
                  ),
                ]),
              ),
          ]),
        );
      },
    );
  }
}

// ───────────────────────────── Domain marquee ─────────────────────────────

class LandingDomains extends StatelessWidget {
  const LandingDomains({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.language_rounded, tr('Web')),
      (Icons.phone_iphone_rounded, tr('Mobile')),
      (Icons.memory_rounded, tr('Embedded')),
      (Icons.storefront_outlined, tr('Online shops')),
      (Icons.event_available_outlined, tr('Booking systems')),
      (Icons.qr_code_2_rounded, tr('QR menus')),
      (Icons.dashboard_outlined, tr('Dashboards')),
      (Icons.sensors_rounded, tr('Sensors and IoT')),
      (Icons.translate_rounded, tr('Arabic and English sites')),
      (Icons.payments_outlined, tr('Price lists and orders')),
    ];
    return Container(
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerHigh,
        border: Border.symmetric(
            horizontal: BorderSide(color: context.cs.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceLg),
      child: Semantics(
        label: tr('Project types on DevLink'),
        child: DLMarquee(children: [
          for (final (icon, label) in items)
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: DevLinkTokens.spaceLg,
                  vertical: DevLinkTokens.spaceSm),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusFull),
                border: Border.all(color: context.cs.outlineVariant),
              ),
              constraints: const BoxConstraints(maxWidth: 300),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon,
                    size: DevLinkTokens.iconSm, color: context.cs.primary),
                const SizedBox(width: DevLinkTokens.spaceSm),
                Flexible(
                    child: Text(label,
                        style: context.tt.labelLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis)),
              ]),
            ),
        ]),
      ),
    );
  }
}

// ───────────────────────────── Scope Coach teaser ─────────────────────────────

/// Type an idea, see three requirements. On the public page this is always a labelled example; the real AI
/// coach runs on the new-project page after sign-up (NEEDS_YOU #17).
class LandingScopeTeaser extends StatefulWidget {
  final VoidCallback onStart;
  const LandingScopeTeaser({super.key, required this.onStart});

  @override
  State<LandingScopeTeaser> createState() => _LandingScopeTeaserState();
}

class _LandingScopeTeaserState extends State<LandingScopeTeaser> {
  /// The card grows smoothly when suggestions arrive; under reduced motion it simply changes size.
  static Widget _grow(BuildContext context, Widget child) =>
      DLMotion.reduced(context)
          ? child
          : AnimatedSize(
              duration: DLMotion.base,
              curve: DLMotion.standard,
              alignment: AlignmentDirectional.topStart,
              child: child);

  final _idea = TextEditingController();
  List<String>? _suggestions;
  int _round = 0; // new key per answer, so the rows animate in again

  @override
  void dispose() {
    _idea.dispose();
    super.dispose();
  }

  void _suggest() {
    final idea = _idea.text.trim().isEmpty
        ? tr('A booking app for my dental clinic')
        : _idea.text.trim();
    setState(() {
      _suggestions = demoRequirementsFor(idea);
      _round++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final intro =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LandingHeading(
        eyebrow: tr('Scope Coach'),
        title: tr('Not sure how to describe it? Start with one sentence.'),
        body: tr(
            'The Scope Coach turns an idea into requirements anyone can check. Try an example here; after you sign up it works on your real project.'),
      ),
      FilledButton.tonal(
          onPressed: widget.onStart,
          child: DLButtonLabel(tr('Describe my project'),
              icon: Icons.arrow_forward_rounded)),
    ]);
    final tool = LandingCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('Your idea'), style: context.tt.labelLarge),
        const SizedBox(height: DevLinkTokens.spaceSm),
        TextField(
          controller: _idea,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _suggest(),
          maxLength: 120,
          decoration: InputDecoration(
              hintText: tr('A booking app for my dental clinic'),
              counterText: ''),
        ),
        const SizedBox(height: DevLinkTokens.spaceMd),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton(
              onPressed: _suggest,
              child: DLButtonLabel(tr('Suggest requirements'),
                  icon: Icons.auto_awesome_outlined)),
        ),
        _grow(
          context,
          _suggestions == null
              ? const SizedBox(width: double.infinity)
              : Column(
                  key: ValueKey(_round),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      Row(children: [
                        Icon(Icons.info_outline_rounded,
                            size: DevLinkTokens.iconSm,
                            color: context.cs.onSurfaceVariant),
                        const SizedBox(width: DevLinkTokens.spaceSm),
                        Expanded(
                            child: Text(
                                tr('Example suggestions. Sign up to get the AI Scope Coach on your own project.'),
                                style: context.tt.bodySmall)),
                      ]),
                      const SizedBox(height: DevLinkTokens.spaceSm),
                      for (var i = 0; i < _suggestions!.length; i++)
                        dlEnter(
                          context,
                          index: i + 1,
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: DevLinkTokens.spaceXs),
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  DLNumberChip(i + 1),
                                  const SizedBox(width: DevLinkTokens.spaceMd),
                                  Expanded(
                                      child: Padding(
                                          padding:
                                              const EdgeInsets.only(top: 3),
                                          child: Text(_suggestions![i],
                                              style: context.tt.bodyMedium))),
                                ]),
                          ),
                        ),
                      const SizedBox(height: DevLinkTokens.spaceMd),
                      dlEnter(
                        context,
                        index: _suggestions!.length + 1,
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton(
                              onPressed: widget.onStart,
                              child: DLButtonLabel(
                                  tr('Sign up to try the real AI coach'),
                                  icon: Icons.arrow_forward_rounded)),
                        ),
                      ),
                    ]),
        ),
      ]),
    );
    return DLBand(
      child: wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 5, child: DLReveal(child: intro)),
              const SizedBox(width: DevLinkTokens.space3xl),
              Expanded(flex: 6, child: DLReveal(index: 1, child: tool)),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              DLReveal(child: intro),
              const SizedBox(height: DevLinkTokens.spaceXl),
              DLReveal(child: tool)
            ]),
    );
  }
}

// ───────────────────────────── How it works ─────────────────────────────

class LandingHowItWorks extends StatelessWidget {
  const LandingHowItWorks({super.key});

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        Icons.edit_note_rounded,
        Icons.format_list_numbered_rounded,
        tr('Describe it'),
        tr('Write what you need as numbered requirements that anyone can check.')
      ),
      (
        Icons.compare_arrows_rounded,
        Icons.people_alt_outlined,
        tr('Compare applicants'),
        tr('Every programmer answers each requirement. Compare them side by side; DevLink never ranks them.')
      ),
      (
        Icons.handshake_outlined,
        Icons.forum_outlined,
        tr('Work together'),
        tr('Agree the amount, then follow the work, the messages and any scope change in one place.')
      ),
      (
        Icons.fact_check_outlined,
        Icons.task_alt_rounded,
        tr('Accept each requirement'),
        tr('Check the delivery against the same list. Accept it item by item or ask for a revision.')
      ),
    ];
    return DLBand(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LandingHeading(
            eyebrow: tr('How it works'),
            title: tr('From an idea to accepted work in four steps.')),
        LandingGrid(columns: 4, minWidth: 240, children: [
          for (var i = 0; i < steps.length; i++)
            DLReveal(
              index: i,
              child: LandingCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StepIllustration(
                          number: i + 1,
                          main: steps[i].$1,
                          accent: steps[i].$2),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      Text(steps[i].$3, style: context.tt.titleMedium),
                      const SizedBox(height: DevLinkTokens.spaceXs),
                      Text(steps[i].$4,
                          style: context.tt.bodyMedium?.copyWith(
                              color: context.cs.onSurfaceVariant,
                              height: 1.45)),
                    ]),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// A small drawn illustration: a numbered tile with the step's tool and a second, overlapping detail.
class _StepIllustration extends StatelessWidget {
  final int number;
  final IconData main;
  final IconData accent;
  const _StepIllustration(
      {required this.number, required this.main, required this.accent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96,
      child: Stack(children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                context.cs.primaryContainer,
                context.cs.surfaceContainerHigh
              ],
            ),
          ),
          child: const DLBlueprintGrid(),
        ),
        PositionedDirectional(
          start: DevLinkTokens.spaceLg,
          top: DevLinkTokens.spaceLg,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
                color: context.cs.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                border: Border.all(color: context.cs.outlineVariant)),
            child: Icon(main,
                color: context.cs.primary, size: DevLinkTokens.iconXl - 4),
          ),
        ),
        PositionedDirectional(
          start: 56,
          top: 52,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: context.dl.brandAccent, shape: BoxShape.circle),
            child: Icon(accent,
                size: DevLinkTokens.iconSm, color: context.cs.onSurface),
          ),
        ),
        PositionedDirectional(
          end: DevLinkTokens.spaceLg,
          top: DevLinkTokens.spaceSm,
          child: Text(ltr('0$number'),
              style: context.tt.displaySmall?.copyWith(
                  color: context.cs.primary.withValues(alpha: 0.25),
                  fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

// ───────────────────────────── Why DevLink ─────────────────────────────

class LandingWhy extends StatelessWidget {
  const LandingWhy({super.key});

  @override
  Widget build(BuildContext context) {
    final rows = [
      (
        tr('"Make me an app" means something different to each side.'),
        tr('Numbered requirements say exactly what done means.')
      ),
      (
        tr('Offers are hard to compare: every one is written differently.'),
        tr('Every applicant answers the same list, side by side.')
      ),
      (
        tr('At delivery it is one person\'s word against the other\'s.'),
        tr('The delivery is checked against the list, item by item.')
      ),
      (
        tr('A change in the middle turns into an argument.'),
        tr('Scope changes are proposed, priced and accepted in writing.')
      ),
      (
        tr('Good work leaves no proof behind.'),
        tr('Accepted work becomes points, a level and a verified portfolio.')
      ),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 760;
    Widget cell(String text, bool good) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(
              good
                  ? Icons.check_circle_rounded
                  : Icons.remove_circle_outline_rounded,
              size: DevLinkTokens.iconMd,
              color: good ? context.dl.success : context.cs.onSurfaceVariant),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
              child: Text(text,
                  style: context.tt.bodyLarge?.copyWith(
                      color: good
                          ? context.cs.onSurface
                          : context.cs.onSurfaceVariant,
                      height: 1.45))),
        ]);
    return Container(
      color: context.cs.surfaceContainerLow,
      child: DLBand(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LandingHeading(
              eyebrow: tr('Why DevLink'),
              title: tr(
                  'The usual problems with small software projects, and what changes here.')),
          LandingCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              if (wide)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      DevLinkTokens.spaceXl,
                      DevLinkTokens.spaceLg,
                      DevLinkTokens.spaceXl,
                      DevLinkTokens.spaceSm),
                  child: Row(children: [
                    Expanded(
                        child: Text(tr('Usually'),
                            style: context.tt.labelLarge?.copyWith(
                                color: context.cs.onSurfaceVariant))),
                    const SizedBox(width: DevLinkTokens.spaceXl),
                    Expanded(
                        child: Text(tr('On DevLink'),
                            style: context.tt.labelLarge
                                ?.copyWith(color: context.cs.primary))),
                  ]),
                ),
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0 || wide)
                  Divider(height: 1, color: context.cs.outlineVariant),
                DLReveal(
                  index: i,
                  distance: DLMotion.nudge,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: DevLinkTokens.spaceXl,
                        vertical: DevLinkTokens.spaceLg),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Expanded(child: cell(rows[i].$1, false)),
                                const SizedBox(width: DevLinkTokens.spaceXl),
                                Expanded(child: cell(rows[i].$2, true)),
                              ])
                        : Column(children: [
                            cell(rows[i].$1, false),
                            const SizedBox(height: DevLinkTokens.spaceSm),
                            cell(rows[i].$2, true)
                          ]),
                  ),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────────── Levels and portfolio ─────────────────────────────

class LandingReputation extends StatelessWidget {
  const LandingReputation({super.key});

  @override
  Widget build(BuildContext context) {
    final levels = [
      ('New', 0),
      ('Rising', 100),
      ('Trusted', 300),
      ('Expert', 700)
    ];
    final levelsCard = LandingCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Levels and points'), style: context.tt.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(tr('Points come from delivered work: accepted requirements, completed projects, on-time delivery and good reviews.'),
            style: context.tt.bodyMedium
                ?.copyWith(color: context.cs.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceLg),
        for (var i = 0; i < levels.length; i++)
          DLReveal(
            index: i,
            distance: DLMotion.nudge,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceXs),
              child: Row(children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: context.cs.tertiaryContainer,
                      shape: BoxShape.circle),
                  child: Icon(levelIcon(levels[i].$1),
                      size: DevLinkTokens.iconMd,
                      color: context.cs.onTertiaryContainer),
                ),
                const SizedBox(width: DevLinkTokens.spaceMd),
                Expanded(
                    child:
                        Text(tr(levels[i].$1), style: context.tt.labelLarge)),
                Text(trf('from {n} pts', {'n': levels[i].$2}),
                    style: context.tt.bodySmall),
              ]),
            ),
          ),
      ]),
    );
    final portfolioCard = LandingCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          DLAvatar(name: tr('Omar Haddad'), size: 44),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Omar Haddad'), style: context.tt.titleMedium),
              Text(tr('Mobile developer'), style: context.tt.bodySmall),
            ]),
          ),
          LandingChip(label: tr('Trusted'), icon: Icons.verified_user_outlined),
        ]),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Text(tr('Verified portfolio'), style: context.tt.labelLarge),
        const SizedBox(height: DevLinkTokens.spaceSm),
        for (final (title, met) in [
          (tr('Booking app for a dental clinic'), 4),
          (tr('QR menu for a family café'), 3)
        ])
          Padding(
            padding:
                const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceXs),
            child: Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
              decoration: BoxDecoration(
                  color: context.cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
              child: Row(children: [
                Icon(Icons.task_alt_rounded,
                    color: context.dl.success, size: DevLinkTokens.iconMd),
                const SizedBox(width: DevLinkTokens.spaceSm),
                Expanded(child: Text(title, style: context.tt.bodyMedium)),
                Text(trf('{a}/{b} accepted', {'a': met, 'b': met}),
                    style: context.tt.labelMedium
                        ?.copyWith(color: context.dl.success)),
              ]),
            ),
          ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(
            tr('Only work the customer accepted appears here, so every line is proof.'),
            style: context.tt.bodySmall),
      ]),
    );
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return DLBand(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LandingHeading(
          eyebrow: tr('For programmers'),
          title: tr('Your accepted work becomes your reputation.'),
          body: tr(
              'Each accepted requirement earns points. Levels show customers who delivers, and the verified portfolio shows what was delivered.'),
        ),
        wide
            ? IntrinsicHeight(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: DLReveal(child: levelsCard)),
                      const SizedBox(width: DevLinkTokens.spaceLg),
                      Expanded(child: DLReveal(index: 1, child: portfolioCard)),
                    ]),
              )
            : Column(children: [
                DLReveal(child: levelsCard),
                const SizedBox(height: DevLinkTokens.spaceLg),
                DLReveal(child: portfolioCard)
              ]),
      ]),
    );
  }
}

// ───────────────────────────── Testimonials (demo content) ─────────────────────────────

/// Sample stories (fictional, initials only). Moves on by itself slowly, stops while hovered or focused, and
/// never moves under reduced motion; the arrows and dots always work.
class LandingStories extends StatefulWidget {
  const LandingStories({super.key});

  @override
  State<LandingStories> createState() => _LandingStoriesState();
}

class _LandingStoriesState extends State<LandingStories> {
  int _index = 0;
  Timer? _timer;
  bool _paused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (!DLMotion.reduced(context)) {
      _timer = Timer.periodic(const Duration(seconds: 8), (_) {
        if (!_paused && mounted) _go(_index + 1);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _go(int i) => setState(() => _index = i % demoTestimonials.length);

  @override
  Widget build(BuildContext context) {
    final t = demoTestimonials[_index];
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final quote = Column(
      key: ValueKey(_index),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.format_quote_rounded,
            size: DevLinkTokens.iconHero,
            color: context.cs.primary.withValues(alpha: 0.4)),
        Text(t.quote.text,
            style: context.tt.headlineSmall
                ?.copyWith(height: 1.4, fontWeight: FontWeight.w500)),
        const SizedBox(height: DevLinkTokens.spaceXl),
        Row(children: [
          DLAvatar(name: t.name, size: 48),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(languageManager.isArabic ? _arabicName(t.name) : t.name,
                  style: context.tt.titleMedium),
              Text(t.role.text, style: context.tt.bodySmall),
              const SizedBox(height: DevLinkTokens.spaceSm),
              LandingChip(label: t.result.text, icon: Icons.task_alt_rounded),
            ]),
          ),
        ]),
      ],
    );
    return Container(
      color: context.cs.surfaceContainerLow,
      child: DLBand(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LandingHeading(
              eyebrow: tr('Stories'),
              title: tr('What a clear list changes.'),
              body: tr(
                  'Sample stories for this prototype. Names and businesses are fictional.')),
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (f) => _paused = f,
            child: MouseRegion(
              onEnter: (_) => _paused = true,
              onExit: (_) => _paused = false,
              child: LandingCard(
                padding: const EdgeInsets.all(DevLinkTokens.space2xl),
                child: Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: DLMotion.of(context, DLMotion.slow),
                    switchInCurve: DLMotion.decelerate,
                    switchOutCurve: DLMotion.accelerate,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(
                                begin: Offset((rtl ? -1 : 1) * 0.03, 0),
                                end: Offset.zero)
                            .animate(a),
                        child: child,
                      ),
                    ),
                    layoutBuilder: (current, previous) => Stack(
                        alignment: AlignmentDirectional.topStart,
                        children: [...previous, if (current != null) current]),
                    child: quote,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
              tooltip: tr('Previous story'),
              onPressed: () => _go(_index - 1 + demoTestimonials.length),
              icon: Icon(
                  rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded),
            ),
            for (var i = 0; i < demoTestimonials.length; i++)
              Semantics(
                button: true,
                selected: i == _index,
                label: trf('Story {n}', {'n': i + 1}),
                child: InkWell(
                  onTap: () => _go(i),
                  customBorder: const StadiumBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                    child: AnimatedContainer(
                      duration: DLMotion.of(context, DLMotion.base),
                      curve: DLMotion.standard,
                      width: i == _index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? context.cs.primary
                            : context.cs.outlineVariant,
                        borderRadius:
                            BorderRadius.circular(DevLinkTokens.radiusFull),
                      ),
                    ),
                  ),
                ),
              ),
            IconButton(
              tooltip: tr('Next story'),
              onPressed: () => _go(_index + 1),
              icon: Icon(
                  rtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded),
            ),
          ]),
        ]),
      ),
    );
  }

  // Fictional names, written in Arabic letters on the Arabic page.
  static String _arabicName(String name) => switch (name) {
        'Rana Saadeh' => 'رنا سعادة',
        'Omar Haddad' => 'عمر حداد',
        'Lina Barghouti' => 'لينا برغوثي',
        'Yazan Khoury' => 'يزن خوري',
        _ => name,
      };
}

// ───────────────────────────── Trust and safety ─────────────────────────────

class LandingTrust extends StatelessWidget {
  const LandingTrust({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        Icons.handshake_outlined,
        tr('You pay each other directly'),
        tr('You agree the amount together. DevLink never holds your money.')
      ),
      (
        Icons.format_list_numbered_rounded,
        tr('Every requirement is checked'),
        tr('Nothing is "done" until the customer accepts it against the list.')
      ),
      (
        Icons.balance_rounded,
        tr('Compared, never ranked'),
        tr('DevLink shows applicants side by side and leaves the choice to you.')
      ),
      (
        Icons.support_agent_outlined,
        tr('Help when you disagree'),
        tr('Ask for help on any engagement, and an admin reviews its record.')
      ),
      (
        Icons.lock_outline_rounded,
        tr('Private files stay private'),
        tr('Delivery files open with a short-lived link, never a public one.')
      ),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final list =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LandingHeading(
          eyebrow: tr('Trust and safety'),
          title: tr('Clear rules for both sides.')),
      for (var i = 0; i < items.length; i++)
        DLReveal(
          index: i,
          distance: DLMotion.nudge,
          child: Padding(
            padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceLg),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              DLIconTile(items[i].$1),
              const SizedBox(width: DevLinkTokens.spaceMd),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(items[i].$2, style: context.tt.titleSmall),
                      const SizedBox(height: DevLinkTokens.space2xs),
                      Text(items[i].$3,
                          style: context.tt.bodyMedium
                              ?.copyWith(color: context.cs.onSurfaceVariant)),
                    ]),
              ),
            ]),
          ),
        ),
    ]);
    final photo = DLReveal(
      child: LandingPhoto(
        asset: 'assets/images/landing/trust.webp',
        icon: Icons.handshake_outlined,
        label: tr('A customer and a programmer reviewing work together'),
        width: double.infinity,
        height: wide ? 460 : 240,
        radius: DevLinkTokens.radiusLg,
      ),
    );
    return DLBand(
      child: wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(child: photo),
              const SizedBox(width: DevLinkTokens.space3xl),
              Expanded(child: list),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              photo,
              const SizedBox(height: DevLinkTokens.spaceXl),
              list
            ]),
    );
  }
}

// ───────────────────────────── Final call to action ─────────────────────────────

class LandingFinalCta extends StatelessWidget {
  final VoidCallback onCustomer;
  final VoidCallback onProgrammer;
  const LandingFinalCta(
      {super.key, required this.onCustomer, required this.onProgrammer});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? context.cs.primaryContainer : context.cs.primary;
    final fg = dark ? context.cs.onPrimaryContainer : context.cs.onPrimary;
    return DLBand(
      top: 0,
      child: DLReveal(
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusLg)),
          child: Stack(children: [
            const Positioned.fill(
                child: Opacity(opacity: 0.15, child: DLBlueprintGrid())),
            Padding(
              padding: const EdgeInsets.all(DevLinkTokens.space3xl),
              child: Column(children: [
                Semantics(
                  header: true,
                  child: Text(tr('Start with one clear list.'),
                      textAlign: TextAlign.center,
                      style: context.tt.headlineLarge?.copyWith(color: fg)),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                Text(tr('Post a project in minutes, or find work you can deliver item by item.'),
                    textAlign: TextAlign.center,
                    style: context.tt.bodyLarge
                        ?.copyWith(color: fg.withValues(alpha: 0.85))),
                const SizedBox(height: DevLinkTokens.spaceXl),
                Wrap(
                    alignment: WrapAlignment.center,
                    spacing: DevLinkTokens.spaceMd,
                    runSpacing: DevLinkTokens.spaceSm,
                    children: [
                      FilledButton(
                        onPressed: onCustomer,
                        style: FilledButton.styleFrom(
                            backgroundColor: fg,
                            foregroundColor: bg,
                            minimumSize: const Size(0, 52)),
                        child: DLButtonLabel(tr('Post a project'),
                            icon: Icons.arrow_forward_rounded),
                      ),
                      OutlinedButton(
                        onPressed: onProgrammer,
                        style: OutlinedButton.styleFrom(
                            foregroundColor: fg,
                            side: BorderSide(color: fg.withValues(alpha: 0.6)),
                            minimumSize: const Size(0, 52)),
                        child: Text(tr('Find projects')),
                      ),
                    ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ───────────────────────────── Footer ─────────────────────────────

class LandingFooterColumn {
  final String title;
  final List<(String, VoidCallback)> links;
  const LandingFooterColumn(this.title, this.links);
}

class LandingFooter extends StatelessWidget {
  final List<LandingFooterColumn> columns;
  final VoidCallback onStaffSignIn;
  final VoidCallback? onMadeBy;
  final Widget settings;

  const LandingFooter(
      {super.key,
      required this.columns,
      required this.onStaffSignIn,
      required this.settings,
      this.onMadeBy});

  @override
  Widget build(BuildContext context) {
    final brand =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const DLWordmark(),
      const SizedBox(height: DevLinkTokens.spaceMd),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Text(
            tr(
                'Small software projects with clear scope, for customers and programmers in Palestine and beyond.'),
            style: context.tt.bodyMedium
                ?.copyWith(color: context.cs.onSurfaceVariant)),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      settings,
    ]);
    return Container(
      decoration: BoxDecoration(
          color: context.cs.surfaceContainerHigh,
          border: Border(top: BorderSide(color: context.cs.outlineVariant))),
      child: DLBand(
        top: DevLinkTokens.space3xl,
        bottom: DevLinkTokens.spaceXl,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LandingGrid(columns: columns.length + 1, minWidth: 180, children: [
            brand,
            for (final col in columns)
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(col.title, style: context.tt.labelLarge),
                const SizedBox(height: DevLinkTokens.spaceSm),
                for (final (label, onTap) in col.links)
                  TextButton(
                    onPressed: onTap,
                    style: TextButton.styleFrom(
                      foregroundColor: context.cs.onSurfaceVariant,
                      padding: const EdgeInsets.symmetric(
                          vertical: DevLinkTokens.spaceXs),
                      minimumSize: const Size(0, 36),
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    child: Text(label),
                  ),
              ]),
          ]),
          const SizedBox(height: DevLinkTokens.spaceXl),
          Divider(color: context.cs.outlineVariant),
          const SizedBox(height: DevLinkTokens.spaceSm),
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: DevLinkTokens.spaceLg,
              children: [
                Text('© ${ltr('${DateTime.now().year}')} DevLink',
                    style: context.tt.bodySmall),
                if (onMadeBy != null)
                  TextButton(
                    onPressed: onMadeBy,
                    style: TextButton.styleFrom(
                        foregroundColor: context.cs.onSurfaceVariant),
                    child: Text(tr('Made by Mohammad and Eyas')),
                  ),
                // The Pixabay licence asks for no credit; we give it anyway (IMAGE_CREDITS.md).
                Text(tr('Photos from Pixabay'),
                    style: context.tt.bodySmall
                        ?.copyWith(color: context.cs.onSurfaceVariant)),
                // Discreet on purpose: staff accounts are created by other admins, never from this page.
                TextButton(
                  onPressed: onStaffSignIn,
                  style: TextButton.styleFrom(
                      foregroundColor: context.cs.onSurfaceVariant),
                  child: Text(tr('Staff sign in')),
                ),
              ]),
        ]),
      ),
    );
  }
}
