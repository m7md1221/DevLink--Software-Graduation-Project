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
            Text('${e['projectTitle'] ?? ''}', textDirection: contentDirection('${e['projectTitle'] ?? ''}'), style: context.tt.labelLarge),
            DLStatusChip(label: tr('Verified on DevLink'), icon: Icons.verified_outlined, kind: DLChipKind.success),
          ],
        ),
        Text(
          '${trf('Completed {date}', {'date': formatWhen(e['completedAt'] as String?, withTime: false)})} · '
          '${criteriaMetLabel(e['criteriaMet'] as int? ?? 0, e['criteriaTotal'] as int? ?? 0)}',
          style: muted,
        ),
        if ((e['note'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text('${e['note']}', textDirection: contentDirection('${e['note']}'), style: context.tt.bodyMedium),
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
            child: Text(trf('and {n} more', {'n': requirements.length - shown.length}), style: muted),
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
  bool get _hidden => widget.state['hiddenByCustomer'] == true;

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
          if (_hidden) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.visibility_off_rounded, size: 18, color: context.cs.onSurfaceVariant),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Expanded(child: Text(tr("The customer chose to keep this project off portfolios, so it isn't shown on your profile."), style: context.tt.bodyMedium)),
            ]),
          ],
          const SizedBox(height: DevLinkTokens.spaceMd),
          if (!_hidden) TextField(
            controller: _note,
            maxLength: 300,
            maxLines: 3,
            minLines: 1,
            decoration: InputDecoration(labelText: tr('What you did (optional)')),
          ),
          Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceSm, children: [
            if (!_hidden) FilledButton(
              onPressed: _busy ? null : () => _save(true),
              child: Text(_listed ? tr('Save note') : tr('Show on my profile')),
            ),
            if (_listed) OutlinedButton(onPressed: _busy ? null : () => _save(false), child: Text(tr('Remove from profile'))),
          ]),
        ],
      ),
    );
  }
}

/// On a completed engagement, the customer's say over the programmer's portfolio. Listing is allowed by
/// default because an entry never names the customer; the customer can hide it at any time.
class DLCustomerPortfolioChoice extends StatefulWidget {
  final int engagementId;
  final Map<String, dynamic> state;
  final VoidCallback onChanged;

  const DLCustomerPortfolioChoice({super.key, required this.engagementId, required this.state, required this.onChanged});

  @override
  State<DLCustomerPortfolioChoice> createState() => _DLCustomerPortfolioChoiceState();
}

class _DLCustomerPortfolioChoiceState extends State<DLCustomerPortfolioChoice> {
  bool _busy = false;

  bool get _hidden => widget.state['hiddenByCustomer'] == true;
  bool get _listed => widget.state['listed'] == true;

  Future<void> _set(bool hidden) async {
    setState(() => _busy = true);
    final result = await EngagementService.setPortfolioHidden(widget.engagementId, hidden);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
    if (result.ok) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    final String status;
    if (_hidden) {
      status = tr("Hidden: this project doesn't appear in the programmer's portfolio.");
    } else if (_listed) {
      status = tr('The programmer shows this project in their portfolio.');
    } else {
      status = tr('The programmer may show this project in their portfolio.');
    }
    return DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: DevLinkTokens.spaceSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr("Programmer's portfolio"), style: context.tt.titleSmall),
              if (_hidden) DLStatusChip(label: tr('Hidden'), icon: Icons.visibility_off_rounded, kind: DLChipKind.neutral),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(status, style: context.tt.bodyMedium),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            tr("An entry shows the project title and the requirements you accepted. Your name, the amount and your messages are never shown."),
            style: muted,
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceSm, children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _set(!_hidden),
              icon: Icon(_hidden ? Icons.visibility_rounded : Icons.visibility_off_rounded),
              label: Text(_hidden ? tr('Allow in portfolio') : tr('Hide from portfolio')),
            ),
          ]),
        ],
      ),
    );
  }
}
