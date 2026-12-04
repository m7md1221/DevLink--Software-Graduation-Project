import '../../l10n/language.dart';
import 'package:flutter/material.dart';

import '../../services/engagement_service.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import 'dl_widgets.dart';
import 'engagement_widgets.dart';

/// A programmer's verified portfolio: completed DevLink projects they chose to list, with the
/// requirements the customer accepted. Shows nothing when there are no entries.
class DLPortfolio extends StatelessWidget {
  final List<Map<String, dynamic>> entries;

  /// Requirements shown per entry before "and N more".
  final int maxRequirements;

  const DLPortfolio({super.key, required this.entries, this.maxRequirements = 4});

  static List<Map<String, dynamic>> from(Object? raw) => ((raw as List?) ?? []).cast<Map<String, dynamic>>();

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    return DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr('Verified portfolio'), style: context.tt.titleMedium),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(tr('Completed DevLink projects. Each listed requirement was accepted by the customer.'), style: muted),
          for (final e in entries) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            const DLDashedDivider(),
            const SizedBox(height: DevLinkTokens.spaceMd),
            _entry(context, e, muted),
          ],
        ],
      ),
    );
  }

  Widget _entry(BuildContext context, Map<String, dynamic> e, TextStyle? muted) {
    final requirements = ((e['requirements'] as List?) ?? []).cast<String>();
    final shown = requirements.take(maxRequirements).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: DevLinkTokens.spaceSm,
          runSpacing: DevLinkTokens.spaceXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${e['projectTitle'] ?? ''}', style: context.tt.labelLarge),
            DLStatusChip(label: tr('Verified on DevLink'), icon: Icons.verified_outlined, kind: DLChipKind.success),
          ],
        ),
        Text(
          'Completed ${formatWhen(e['completedAt'] as String?, withTime: false)} · '
          '${criteriaMetLabel(e['criteriaMet'] as int? ?? 0, e['criteriaTotal'] as int? ?? 0)}',
          style: muted,
        ),
        if ((e['note'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text('${e['note']}', style: context.tt.bodyMedium),
        ],
        const SizedBox(height: DevLinkTokens.spaceXs),
        for (final r in shown)
          Padding(
            padding: const EdgeInsets.only(top: DevLinkTokens.spaceXs),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.check_rounded, size: 16, color: context.cs.primary),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Expanded(child: Text(r, style: context.tt.bodySmall)),
            ]),
          ),
        if (requirements.length > shown.length)
          Padding(
            padding: const EdgeInsets.only(top: DevLinkTokens.spaceXs),
            child: Text('and ${requirements.length - shown.length} more', style: muted),
          ),
      ],
    );
  }
}

/// On a completed engagement, the programmer's choice to list it in their portfolio.
class DLPortfolioToggle extends StatefulWidget {
  final int engagementId;
  final Map<String, dynamic> state;
  final VoidCallback onChanged;

  const DLPortfolioToggle({super.key, required this.engagementId, required this.state, required this.onChanged});

  @override
  State<DLPortfolioToggle> createState() => _DLPortfolioToggleState();
}

class _DLPortfolioToggleState extends State<DLPortfolioToggle> {
  late final TextEditingController _note = TextEditingController(text: widget.state['note'] as String? ?? '');
  bool _busy = false;

  bool get _listed => widget.state['listed'] == true;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(bool show) async {
    setState(() => _busy = true);
    final result = show
        ? await EngagementService.showInPortfolio(widget.engagementId, _note.text)
        : await EngagementService.hideFromPortfolio(widget.engagementId);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
    if (result.ok) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    return DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: DevLinkTokens.spaceSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr('Your portfolio'), style: context.tt.titleSmall),
              if (_listed) DLStatusChip(label: tr('On your profile'), icon: Icons.check_rounded, kind: DLChipKind.success),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            tr('Visitors see the project title, the requirements the customer accepted and your note. '
            "The customer's name, the amount and your messages stay private."),
            style: muted,
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          TextField(
            controller: _note,
            maxLength: 300,
            maxLines: 3,
            minLines: 1,
            decoration: InputDecoration(labelText: tr('What you did (optional)')),
          ),
          Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceSm, children: [
            FilledButton(
              onPressed: _busy ? null : () => _save(true),
              child: Text(_listed ? 'Save note' : 'Show on my profile'),
            ),
            if (_listed) OutlinedButton(onPressed: _busy ? null : () => _save(false), child: Text(tr('Remove from profile'))),
          ]),
        ],
      ),
    );
  }
}
