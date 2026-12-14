import 'dart:convert';

import 'package:flutter/material.dart';

import '../../api_config.dart';
import '../../l10n/language.dart';
import '../../services/auth_http.dart' as http;
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../../theme/motion.dart';
import '../motion/dl_feedback.dart';
import 'dl_widgets.dart';
import 'engagement_widgets.dart';

int _n(Map<String, dynamic>? p, String key) => (p?[key] as num?)?.toInt() ?? 0;

/// The levels' icons, lowest first. Names and thresholds come from the server.
IconData levelIcon(String? level) => switch (level) {
      'Rising' => Icons.trending_up_rounded,
      'Trusted' => Icons.verified_user_outlined,
      'Expert' => Icons.workspace_premium_rounded,
      _ => Icons.eco_outlined,
    };

/// "Trusted · 340 pts" for summary rows and table cells.
String pointsLabel(Map<String, dynamic>? points) {
  if (points == null) return tr('New');
  return trf('{level} · {n} pts', {'level': tr(points['level'] as String? ?? 'New'), 'n': _n(points, 'points')});
}

/// A small chip with the level and the points, used on applicant cards and the compare view.
class DLLevelChip extends StatelessWidget {
  final Map<String, dynamic>? points;
  const DLLevelChip(this.points, {super.key});

  @override
  Widget build(BuildContext context) {
    final level = points?['level'] as String? ?? 'New';
    final scheme = context.cs;
    return Semantics(
      label: trf('Level {level}, {n} points', {'level': tr(level), 'n': _n(points, 'points')}),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: scheme.tertiaryContainer, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(levelIcon(level), size: 14, color: scheme.onTertiaryContainer),
          const SizedBox(width: 4),
          Text(pointsLabel(points), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onTertiaryContainer)),
        ]),
      ),
    );
  }
}

/// The rule names the server sends, in words.
String pointRuleText(String rule) => switch (rule) {
      'completed' => tr('Completed engagements'),
      'requirement' => tr('Requirements accepted'),
      'firstRound' => tr('Completed without a revision round'),
      'onTime' => tr('Delivered on time'),
      'fiveStars' => tr('5-star reviews'),
      'fourStars' => tr('4-star reviews'),
      'cancelled' => tr("Cancelled at the programmer's request"),
      _ => rule,
    };

/// The profile card: level, points, progress to the next level and where the points came from.
class DLPointsCard extends StatelessWidget {
  final Map<String, dynamic>? points;
  final VoidCallback? onHowItWorks;

  const DLPointsCard({super.key, required this.points, this.onHowItWorks});

  @override
  Widget build(BuildContext context) {
    final level = points?['level'] as String? ?? 'New';
    final next = points?['nextLevel'] as String?;
    final toNext = _n(points, 'pointsToNext');
    final lines = (points?['breakdown'] as List? ?? const []).cast<Map>();
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    return DLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // New points roll to the new total; a new level pops its icon and cross-fades its name.
        Row(children: [
          DLBump(value: level, ring: true, child: Icon(levelIcon(level), color: context.cs.primary)),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Expanded(
            child: AnimatedSwitcher(
              duration: DLMotion.of(context, DLMotion.base),
              layoutBuilder: (current, previous) => Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, if (current != null) current]),
              child: Text(trf('Level: {level}', {'level': tr(level)}), key: ValueKey(level), style: context.tt.titleMedium),
            ),
          ),
          DLAnimatedCount(value: _n(points, 'points'), format: (n) => trf('{n} points', {'n': n}), style: context.tt.titleMedium),
        ]),
        const SizedBox(height: DevLinkTokens.spaceXs),
        next == null
            ? Text(tr('The highest level.'), style: muted)
            : DLAnimatedCount(value: toNext, format: (n) => trf('{n} points to {level}.', {'n': n, 'level': tr(next)}), style: muted),
        if (lines.isNotEmpty) ...[
          const SizedBox(height: DevLinkTokens.spaceSm),
          for (final (i, l) in lines.indexed) ...[
            if (i > 0) const DLDashedDivider(),
            DLSummaryRow(
              trf('{rule} ({n})', {'rule': pointRuleText('${l['rule']}'), 'n': l['count']}),
              _signed((l['points'] as num?)?.toInt() ?? 0),
            ),
          ],
        ],
        if (onHowItWorks != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onHowItWorks,
              icon: const Icon(Icons.help_outline_rounded, size: DevLinkTokens.iconSm),
              label: Text(tr('How points work')),
            ),
          ),
      ]),
    );
  }
}

String _signed(int n) => n > 0 ? '+$n' : '$n';

/// Reads the rules and levels from the server, so this page always matches what is computed.
class PointsApi {
  static Future<Map<String, dynamic>?> rules() async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/Points/rules'));
      if (response.statusCode != 200) return null;
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}

class HowPointsWorkPage extends StatefulWidget {
  final Future<Map<String, dynamic>?> Function() load;
  const HowPointsWorkPage({super.key, this.load = PointsApi.rules});

  @override
  State<HowPointsWorkPage> createState() => _HowPointsWorkPageState();
}

class _HowPointsWorkPageState extends State<HowPointsWorkPage> {
  late final Future<Map<String, dynamic>?> _rules = widget.load();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('How points work'))),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _rules,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          final data = snap.data;
          if (data == null) return Center(child: Text(tr('Could not load the rules. Try again later.')));
          final rules = (data['rules'] as List).cast<Map>();
          final levels = (data['levels'] as List).cast<Map>();
          final muted = context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant);
          return ListView(
            padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(
                        tr('Programmers earn points from finished work on DevLink. DevLink works them out from the records each time; nobody can add or remove points by hand.'),
                        style: muted),
                    const SizedBox(height: DevLinkTokens.spaceLg),
                    DLCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(tr('Points'), style: context.tt.titleMedium),
                        const SizedBox(height: DevLinkTokens.spaceSm),
                        for (final (i, r) in rules.indexed) ...[
                          if (i > 0) const DLDashedDivider(),
                          DLSummaryRow(pointRuleText('${r['rule']}'), _signed((r['points'] as num).toInt())),
                        ],
                      ]),
                    ),
                    const SizedBox(height: DevLinkTokens.spaceLg),
                    DLCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(tr('Levels'), style: context.tt.titleMedium),
                        const SizedBox(height: DevLinkTokens.spaceSm),
                        for (final (i, l) in levels.indexed) ...[
                          if (i > 0) const DLDashedDivider(),
                          Row(children: [
                            Icon(levelIcon('${l['name']}'), size: DevLinkTokens.iconSm, color: context.cs.primary),
                            const SizedBox(width: DevLinkTokens.spaceSm),
                            Expanded(
                              child: DLSummaryRow(
                                tr('${l['name']}'),
                                l['to'] == null ? trf('{n} points or more', {'n': l['from']}) : trf('{a}–{b} points', {'a': l['from'], 'b': l['to']}),
                              ),
                            ),
                          ]),
                        ],
                      ]),
                    ),
                    const SizedBox(height: DevLinkTokens.spaceLg),
                    Text(
                        tr('Only completed and cancelled engagements count. A review counts once both sides have reviewed, or 14 days after completion. Points never go below zero.'),
                        style: muted),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
