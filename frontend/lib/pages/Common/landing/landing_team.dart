import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../content/team.dart';
import '../../../l10n/language.dart';
import '../../../theme/devlink_tokens.dart';
import '../../../theme/dl_context.dart';
import '../../../theme/motion.dart';
import '../../../widgets/dl/dl_brand.dart';
import '../../../widgets/motion/dl_motion.dart';
import 'landing_sections.dart' show LandingCard, LandingHeading;

/// "The team": the two people who built DevLink, and their supervisor. Used on the landing page and the About page.
class LandingTeam extends StatelessWidget {
  const LandingTeam({super.key});

  @override
  Widget build(BuildContext context) {
    return DLBand(
      child: Column(children: [
        LandingHeading(
          eyebrow: tr('The team'),
          title: tr('Built by two students at An-Najah National University.'),
          body: tr('DevLink is our Computer Engineering graduation project, 2025/2026.'),
          center: true,
        ),
        const TeamCards(),
        const SizedBox(height: DevLinkTokens.spaceXl),
        Text(tr('Supervised by Dr. Muhannad Al-Jabi'),
            textAlign: TextAlign.center, style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant)),
      ]),
    );
  }
}

/// The two cards, side by side from 640 wide and stacked below that.
class TeamCards extends StatelessWidget {
  const TeamCards({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final side = c.maxWidth >= 640;
      final cards = [
        for (var i = 0; i < teamMembers.length; i++) DLReveal(index: i, child: TeamCard(member: teamMembers[i])),
      ];
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: side
              ? IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: DevLinkTokens.spaceLg),
                    Expanded(child: cards[1]),
                  ]),
                )
              : Column(children: [cards[0], const SizedBox(height: DevLinkTokens.spaceLg), cards[1]]),
        ),
      );
    });
  }
}

class TeamCard extends StatefulWidget {
  final TeamMember member;
  const TeamCard({super.key, required this.member});

  @override
  State<TeamCard> createState() => _TeamCardState();
}

class _TeamCardState extends State<TeamCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final arabic = languageManager.isArabic;
    final m = widget.member;
    // Filled in with replaceAll, not trf: trf isolates values left-to-right, which suits numbers, not Arabic names.
    final name = m.nameIn(arabic);
    final reduced = DLMotion.reduced(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: LandingCard(
        padding: const EdgeInsets.all(DevLinkTokens.space2xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedScale(
            scale: _hover && !reduced ? 1.03 : 1,
            duration: reduced ? Duration.zero : DLMotion.fast,
            curve: DLMotion.standard,
            child: TeamPhoto(asset: m.photo, label: tr('Photo of {name}').replaceAll('{name}', name)),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Text(name, textAlign: TextAlign.center, style: context.tt.titleLarge),
          const SizedBox(height: DevLinkTokens.space2xs),
          Text(m.roleIn(arabic),
              textAlign: TextAlign.center, style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant)),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(tr('Computer Engineering, An-Najah National University'),
              textAlign: TextAlign.center, style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
          const SizedBox(height: DevLinkTokens.spaceLg),
          _linkedIn(context, m.linkedIn, tr('{name} on LinkedIn').replaceAll('{name}', name)),
        ]),
      ),
    );
  }

  // A real link on the web (an <a> with target _blank and rel "noreferrer noopener"), so the profile opens in a
  // new tab and can be opened from the context menu too.
  Widget _linkedIn(BuildContext context, String url, String label) => Link(
        uri: Uri.parse(url),
        target: LinkTarget.blank,
        builder: (context, followLink) => Semantics(
          link: true,
          label: label,
          excludeSemantics: true,
          onTap: followLink,
          child: OutlinedButton.icon(
            onPressed: followLink,
            icon: const _LinkedInMark(),
            label: const Text('LinkedIn'),
          ),
        ),
      );
}

/// The "in" mark in the button's own colour: a one-colour form of the LinkedIn logo, so it follows the theme.
class _LinkedInMark extends StatelessWidget {
  const _LinkedInMark();

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? context.cs.primary;
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      child: Text('in',
          textDirection: TextDirection.ltr,
          style: TextStyle(
              color: context.cs.surface,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1,
              fontFamily: 'IBMPlexSans')),
    );
  }
}

/// A round portrait with a thin brand-colour ring. Its size is fixed, so nothing moves when it loads, and the
/// image is only decoded once the card scrolls near the screen.
class TeamPhoto extends StatefulWidget {
  static const double size = 128;
  final String asset;
  final String label;
  const TeamPhoto({super.key, required this.asset, required this.label});

  @override
  State<TeamPhoto> createState() => _TeamPhotoState();
}

class _TeamPhotoState extends State<TeamPhoto> {
  final Key _key = UniqueKey();
  bool _load = false;

  @override
  Widget build(BuildContext context) {
    const size = TeamPhoto.size;
    final scheme = context.cs;
    final placeholder = ColoredBox(color: scheme.surfaceContainerHigh);
    final Widget inner = _load
        ? Image.asset(
            widget.asset,
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: (size * 3).round(),
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => placeholder,
            frameBuilder: (context, child, frame, sync) => frame == null && !sync ? placeholder : child,
          )
        : VisibilityDetector(
            key: _key,
            onVisibilityChanged: (info) {
              if (info.visibleFraction > 0 && mounted && !_load) setState(() => _load = true);
            },
            child: placeholder,
          );
    return Semantics(
      image: true,
      label: widget.label,
      child: Container(
        width: size + 10,
        height: size + 10,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: scheme.primary, width: 2)),
        child: ClipOval(child: SizedBox(width: size, height: size, child: inner)),
      ),
    );
  }
}
