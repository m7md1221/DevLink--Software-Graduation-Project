import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/ai_service.dart';
import '../../services/engagement_service.dart';
import 'ai_widgets.dart';
import 'dl_components.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import 'dl_widgets.dart';
import 'engagement_widgets.dart';

String _money(num? v) => v == null ? '' : '\$${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

/// What a scope change does, as a heading and the extra terms (amount, days) under it.
({String title, String? terms}) scopeChangeSummary(Map<String, dynamic> c) {
  final order = c['criterionOrder'];
  final title = switch (c['kind']) {
    'Add' => tr('Add a requirement'),
    'Edit' => trf('Change requirement {n}', {'n': order}),
    'Remove' => trf('Remove requirement {n}', {'n': order}),
    _ => tr('Change the terms'),
  };
  final terms = [
    if (c['newAmount'] != null) trf('New amount {v}', {'v': _money(c['newAmount'] as num)}),
    if (c['extraDays'] != null) c['extraDays'] == 1 ? tr('1 more day') : trf('{n} more days', {'n': c['extraDays']}),
  ];
  return (title: title, terms: terms.isEmpty ? null : terms.join(' · '));
}

DLStatusChip _statusChip(Map<String, dynamic> c) => switch (c['status']) {
      'Accepted' => DLStatusChip(label: trf('Version {n}', {'n': c['scopeVersion']}), icon: Icons.check_rounded, kind: DLChipKind.success),
      'Declined' => DLStatusChip(label: tr('Declined'), icon: Icons.close_rounded, kind: DLChipKind.neutral),
      'Withdrawn' => DLStatusChip(label: tr('Withdrawn'), icon: Icons.undo_rounded, kind: DLChipKind.neutral),
      _ => DLStatusChip(label: tr('Waiting for answer'), icon: Icons.schedule_rounded, kind: DLChipKind.warning),
    };

/// The agreed scope's version and its change requests. Either party proposes; the other accepts or declines.
class DLScopeChanges extends StatefulWidget {
  final int engagementId;
  final List<Map<String, dynamic>> criteria;
  final VoidCallback onChanged;

  const DLScopeChanges({super.key, required this.engagementId, required this.criteria, required this.onChanged});

  @override
  State<DLScopeChanges> createState() => _DLScopeChangesState();
}

class _DLScopeChangesState extends State<DLScopeChanges> {
  Map<String, dynamic>? _data;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await EngagementService.scopeChanges(widget.engagementId);
    if (!mounted) return;
    setState(() {
      _failed = !result.ok;
      if (result.ok) _data = result.body;
    });
  }

  Future<void> _act(int changeId, String action) async {
    if (action == 'accept') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('Accept this change?')),
          content: Text(tr('The requirements and terms change for both of you, and delivery is checked against the new version.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Not now'))),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Accept change'))),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _busy = true);
    final result = await EngagementService.answerScopeChange(widget.engagementId, changeId, action);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
    await _load();
    widget.onChanged();
  }

  Future<void> _propose() async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => ScopeChangeDialog(engagementId: widget.engagementId, criteria: widget.criteria),
    );
    if (sent == true && mounted) {
      await _load();
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    if (_data == null) {
      return DLCard(
        child: _failed
            ? Row(children: [
                Expanded(child: Text(tr("We couldn't load the scope changes."), style: context.tt.bodyMedium)),
                TextButton(onPressed: _load, child: Text(tr('Try again'))),
              ])
            : const LinearProgressIndicator(),
      );
    }
    final d = _data!;
    final changes = ((d['changes'] as List?) ?? []).cast<Map<String, dynamic>>();
    final blocked = d['blockedReason'] as String?;
    return DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(trf('Agreed scope: version {n}', {'n': d['scopeVersion'] ?? 1}), style: context.tt.titleSmall),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(tr('Changes to requirements, amount or deadline apply only when the other party accepts them.'), style: muted),
          if (changes.isEmpty) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            Text(tr('No changes so far. Work follows the scope agreed at the start.'), style: context.tt.bodyMedium),
          ],
          for (final c in changes) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            const DLDashedDivider(),
            const SizedBox(height: DevLinkTokens.spaceMd),
            _change(c, muted),
          ],
          if (d['canPropose'] == true) ...[
            const SizedBox(height: DevLinkTokens.spaceLg),
            OutlinedButton.icon(
              onPressed: _busy ? null : _propose,
              icon: const Icon(Icons.edit_note_rounded),
              label: Text(tr('Propose a change')),
            ),
          ] else if (blocked != null && changes.every((c) => c['status'] != 'Pending')) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            Text(blocked, style: muted),
          ],
        ],
      ),
    );
  }

  Widget _change(Map<String, dynamic> c, TextStyle? muted) {
    final s = scopeChangeSummary(c);
    final who = c['requestedByMe'] == true ? tr('You') : (c['requestedBy'] == 'customer' ? tr('The customer') : tr('The programmer'));
    final strike = muted?.copyWith(decoration: TextDecoration.lineThrough);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: DevLinkTokens.spaceSm,
          runSpacing: DevLinkTokens.spaceXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [Text(s.title, style: context.tt.labelLarge), _statusChip(c)],
        ),
        const SizedBox(height: DevLinkTokens.spaceXs),
        if (c['oldText'] != null) Text('${c['oldText']}', textDirection: contentDirection('${c['oldText']}'), style: c['kind'] == 'Remove' ? strike : muted),
        if (c['text'] != null) Text('${c['text']}', textDirection: contentDirection('${c['text']}'), style: context.tt.bodyMedium),
        if (s.terms != null) Text(s.terms!, style: context.tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text('$who · ${formatWhen(c['createdAt'] as String?)} · ${isolated('${c['reason']}')}', style: muted),
        if (c['canDecide'] == true || c['canWithdraw'] == true) ...[
          const SizedBox(height: DevLinkTokens.spaceSm),
          Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceSm, children: [
            if (c['canDecide'] == true) ...[
              FilledButton(onPressed: _busy ? null : () => _act(c['id'] as int, 'accept'), child: Text(tr('Accept change'))),
              OutlinedButton(onPressed: _busy ? null : () => _act(c['id'] as int, 'decline'), child: Text(tr('Decline'))),
            ],
            if (c['canWithdraw'] == true)
              OutlinedButton(onPressed: _busy ? null : () => _act(c['id'] as int, 'withdraw'), child: Text(tr('Withdraw'))),
          ]),
        ],
      ],
    );
  }
}

/// The form for one scope change. Pops true once the server has accepted the proposal.
class ScopeChangeDialog extends StatefulWidget {
  final int engagementId;
  final List<Map<String, dynamic>> criteria;
  final Future<bool> Function() aiAvailable;
  final Future<AiAnswer> Function(String idea) aiDraft;

  ScopeChangeDialog({super.key, required this.engagementId, required this.criteria, this.aiAvailable = AiApi.available, Future<AiAnswer> Function(String idea)? aiDraft})
      : aiDraft = aiDraft ?? ((idea) => AiApi.changeDraft(engagementId, idea, languageManager.code));

  @override
  State<ScopeChangeDialog> createState() => _ScopeChangeDialogState();
}

class _ScopeChangeDialogState extends State<ScopeChangeDialog> {
  static const _kinds = {'Add': 'Add a requirement', 'Edit': 'Change a requirement', 'Remove': 'Remove a requirement', 'Terms': 'Only amount or deadline'};

  String _kind = 'Add';
  int? _criterionId;
  final _text = TextEditingController();
  final _amount = TextEditingController();
  final _days = TextEditingController();
  final _reason = TextEditingController();
  final _idea = TextEditingController();
  late final Future<bool> _aiAvailable = widget.aiAvailable();
  bool _drafting = false;
  AiAnswer? _draft;
  String? _error;
  bool _sending = false;

  // Copies an AI draft into the form; the person still reads, edits and sends it.
  Future<void> _askDraft() async {
    if (_idea.text.trim().length < 10) {
      setState(() => _draft = const AiAnswer.unavailable('Describe the change in at least 10 characters.'));
      return;
    }
    setState(() => _drafting = true);
    final answer = await widget.aiDraft(_idea.text.trim());
    if (!mounted) return;
    setState(() {
      _drafting = false;
      _draft = answer;
      final d = answer.suggestion;
      if (d == null) {
        // Without a draft the person's own words start the requirement, so the form is never a dead end.
        final idea = _idea.text.trim();
        if ((_kind == 'Add' || _kind == 'Edit') && _text.text.trim().isEmpty) {
          _text.text = idea.length > 300 ? idea.substring(0, 300) : idea;
        }
        _error = null;
        return;
      }
      _kind = d['kind'] as String;
      _criterionId = d['criterionId'] as int?;
      _text.text = (d['text'] as String?) ?? '';
      _reason.text = (d['reason'] as String?) ?? '';
      final amount = d['newAmount'] as num?;
      _amount.text = amount == null ? '' : (amount == amount.roundToDouble() ? amount.toStringAsFixed(0) : amount.toString());
      _days.text = d['extraDays']?.toString() ?? '';
      _error = null;
    });
  }

  Widget _aiSection(BuildContext context) => FutureBuilder<bool>(
        future: _aiAvailable,
        builder: (context, snapshot) {
          if (snapshot.data != true) return const SizedBox.shrink();
          final theme = Theme.of(context);
          final small = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
          return Padding(
            padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
            child: Semantics(
              explicitChildNodes: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextField(
                  key: const ValueKey('change-idea'),
                  controller: _idea,
                  maxLength: 1000,
                  minLines: 2,
                  maxLines: 4,
                  textDirection: contentDirection(_idea.text),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: tr('Describe the change in your own words'),
                    helperText: tr('The AI fills in the form below. You check it before sending.'),
                    helperMaxLines: 2,
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: _drafting ? null : _askDraft,
                    icon: const Icon(Icons.auto_awesome_outlined, size: DevLinkTokens.iconMd),
                    label: DLButtonLabel(tr('Draft with AI'), loading: _drafting),
                  ),
                ),
                if (_draft case final d?)
                  d.available
                      ? Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceXs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          const DLAiLabel(),
                          Text(d.suggestion!['impact'] as String, style: small, textDirection: contentDirection(d.suggestion!['impact'] as String)),
                        ])
                      : DLAiUnavailable(
                          message: d.message,
                          hint: _text.text.trim().isNotEmpty
                              ? tr('Your words are in the form below. Check them, add a reason and send; nothing changes until the other side accepts.')
                              : tr('Fill in the form yourself; nothing changes until the other side accepts.'),
                          onRetry: _idea.text.trim().length < 10 ? null : _askDraft,
                          retrying: _drafting,
                        ),
                const Divider(height: DevLinkTokens.spaceXl),
              ]),
            ),
          );
        },
      );

  // Accepted requirements are done and can't be changed.
  List<Map<String, dynamic>> get _changeable => widget.criteria.where((c) => c['status'] != 'Accepted').toList();

  @override
  void dispose() {
    for (final c in [_text, _amount, _days, _reason, _idea]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validate() {
    final needsText = _kind == 'Add' || _kind == 'Edit';
    final needsCriterion = _kind == 'Edit' || _kind == 'Remove';
    if (needsCriterion && _criterionId == null) return tr('Choose a requirement.');
    final text = _text.text.trim();
    if (needsText && (text.length < 10 || text.length > 300)) return tr('Write the requirement in 10–300 characters.');
    final amount = _amount.text.trim().isEmpty ? null : double.tryParse(_amount.text.trim());
    if (_amount.text.trim().isNotEmpty && (amount == null || amount <= 0)) return tr('Enter a new amount above 0, or leave it empty.');
    final days = _days.text.trim().isEmpty ? null : int.tryParse(_days.text.trim());
    if (_days.text.trim().isNotEmpty && (days == null || days < 1 || days > 365)) return tr('Enter 1–365 extra days, or leave it empty.');
    if (_kind == 'Terms' && amount == null && days == null) return tr('Give a new amount, extra days, or both.');
    final reason = _reason.text.trim();
    if (reason.length < 5 || reason.length > 500) return tr('Explain the change in 5–500 characters.');
    return null;
  }

  Future<void> _send() async {
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await EngagementService.proposeScopeChange(widget.engagementId, {
      'kind': _kind,
      if (_kind == 'Edit' || _kind == 'Remove') 'criterionId': _criterionId,
      if (_kind == 'Add' || _kind == 'Edit') 'text': _text.text.trim(),
      if (_amount.text.trim().isNotEmpty) 'newAmount': double.parse(_amount.text.trim()),
      if (_days.text.trim().isNotEmpty) 'extraDays': int.parse(_days.text.trim()),
      'reason': _reason.text.trim(),
    });
    if (!mounted) return;
    if (result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _sending = false;
      _error = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final needsText = _kind == 'Add' || _kind == 'Edit';
    final needsCriterion = _kind == 'Edit' || _kind == 'Remove';
    return AlertDialog(
      title: Text(tr('Propose a scope change')),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _aiSection(context),
            DropdownButtonFormField<String>(
              // Keyed so an AI draft that changes the kind is shown.
              key: ValueKey('kind-$_kind'),
              initialValue: _kind,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('What changes')),
              items: [for (final k in _kinds.entries) DropdownMenuItem(value: k.key, child: Text(tr(k.value)))],
              onChanged: (v) => setState(() {
                _kind = v ?? 'Add';
                _error = null;
              }),
            ),
            if (needsCriterion) ...[
              const SizedBox(height: DevLinkTokens.spaceMd),
              DropdownButtonFormField<int>(
                key: ValueKey('criterion-$_kind-$_criterionId'),
                initialValue: _criterionId,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Requirement')),
                items: [
                  for (final c in _changeable)
                    DropdownMenuItem(
                      value: c['id'] as int,
                      child: Text('${c['order']}. ${isolated('${c['text']}')}', maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _criterionId = v;
                  if (_kind == 'Edit' && _text.text.trim().isEmpty) {
                    _text.text = '${_changeable.firstWhere((c) => c['id'] == v)['text']}';
                  }
                }),
              ),
            ],
            if (needsText) ...[
              const SizedBox(height: DevLinkTokens.spaceMd),
              TextField(
                controller: _text,
                maxLength: 300,
                maxLines: 3,
                minLines: 2,
                decoration: InputDecoration(labelText: _kind == 'Add' ? tr('New requirement') : tr('New wording')),
              ),
            ],
            const SizedBox(height: DevLinkTokens.spaceSm),
            // Side by side when there is room; stacked on a phone so the labels stay readable.
            Builder(builder: (context) {
              final amount = TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: InputDecoration(labelText: tr('New amount (optional)'), prefixText: '\$'),
              );
              final days = TextField(
                controller: _days,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: tr('Extra days (optional)')),
              );
              if (MediaQuery.sizeOf(context).width < 560) {
                return Column(children: [amount, const SizedBox(height: DevLinkTokens.spaceMd), days]);
              }
              return Row(children: [Expanded(child: amount), const SizedBox(width: DevLinkTokens.spaceMd), Expanded(child: days)]);
            }),
            const SizedBox(height: DevLinkTokens.spaceMd),
            TextField(
              controller: _reason,
              maxLength: 500,
              maxLines: 3,
              minLines: 2,
              decoration: InputDecoration(labelText: tr('Why is this change needed?')),
            ),
            if (_error != null) Text(_error!, style: context.tt.bodyMedium?.copyWith(color: context.cs.error)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _sending ? null : () => Navigator.pop(context, false), child: Text(tr('Cancel'))),
        FilledButton(onPressed: _sending ? null : _send, child: Text(tr('Send proposal'))),
      ],
    );
  }
}
