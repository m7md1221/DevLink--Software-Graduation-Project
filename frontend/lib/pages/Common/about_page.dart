import 'package:devlink/main.dart';
import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/dl_top_bar.dart' show DLWordmark;
import '../../widgets/motion/dl_motion.dart';
import '../../widgets/theme_toggle.dart';
import 'landing/landing_sections.dart' show LandingHeading;
import 'landing/landing_team.dart';

/// /#/about: the idea behind DevLink, the goals of the project proposal, and the team. Public, like the landing page.
class AboutPage extends StatelessWidget {
  static const route = '/about';
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final goals = [
      (Icons.fact_check_outlined, tr('Quality control: work is accepted requirement by requirement.')),
      (
        Icons.devices_outlined,
        tr('Connect customers with programmers who specialise in mobile, web and embedded work.')
      ),
      (
        Icons.forum_outlined,
        tr('Clear, real-time communication: messages, the timeline and notifications arrive live.')
      ),
      (
        Icons.workspace_premium_outlined,
        tr('Credibility earned from completed work, through automatic points and a verified portfolio.')
      ),
      (
        Icons.admin_panel_settings_outlined,
        tr('An admin dashboard for moderation, monitoring, reporting and help with disputes.')
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        // Opened by its address, there is nothing to go back to: go to the landing page instead.
        leading: BackButton(
          onPressed: () => Navigator.of(context).canPop()
              ? Navigator.of(context).pop()
              : Navigator.of(context).pushReplacementNamed('/'),
        ),
        title: const DLWordmark(),
        actions: [
          ThemeToggle(themeManager: themeManager, compact: true),
          const SizedBox(width: DevLinkTokens.spaceSm),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DLBand(
            bottom: 0,
            maxWidth: 860,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LandingHeading(
                eyebrow: tr('About DevLink'),
                title: tr('One idea: clear scope.'),
                body: tr(
                    'A customer writes the project as a short, numbered list of requirements. Programmers answer each item when they apply, the delivery is checked against the same list, and the work is done when every item is accepted.'),
              ),
              Text(tr('What the project proposal set out to do'), style: context.tt.titleMedium),
              const SizedBox(height: DevLinkTokens.spaceMd),
              for (var i = 0; i < goals.length; i++)
                DLReveal(
                  index: i,
                  distance: 8,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      DLIconTile(goals[i].$1),
                      const SizedBox(width: DevLinkTokens.spaceMd),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: DevLinkTokens.spaceXs),
                          child: Text(goals[i].$2, style: context.tt.bodyLarge),
                        ),
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
          const LandingTeam(),
        ]),
      ),
    );
  }
}
