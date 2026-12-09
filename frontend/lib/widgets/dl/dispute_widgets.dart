import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../services/engagement_service.dart';
import '../../services/project_service.dart' show ProjectResponse;
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import 'dl_widgets.dart';
import 'engagement_widgets.dart';

/// The ways a dispute can be settled, as the server names them.
const decisionKinds = ['AgreedWording', 'Waiver', 'ScopeChange', 'Cancellation'];

String decisionLabel(String? kind) => switch (kind) {
      'AgreedWording' => tr('Agreed wording'),
      'Waiver' => tr('Waiver'),
      'ScopeChange' => tr('Scope change'),
      'Cancellation' => tr('Cancellation'),
      _ => tr('Decision'),
    };

String decisionHint(String kind) => switch (kind) {
      'AgreedWording' => tr('Both parties agree what a requirement means. The requirement itself does not change.'),
      'Waiver' => tr('Both parties agree to drop a requirement. Record why.'),
      'ScopeChange' => tr('Both parties agree to change the scope. They still propose and accept it under Scope changes.'),
      _ => tr('This cancels the engagement for both parties. It cannot be undone.'),
    };

bool decisionNeedsRequirement(String kind) => kind == 'AgreedWording' || kind == 'Waiver';

/// Admin-only dispute tools on the engagement page (P15): private notes, a message to both parties, a recorded
/// decision, and the record of every admin action on this engagement.
class DLAdminCase extends StatefulWidget {
  final int engagementId;
  final VoidCallback onChanged;
  final Future<ProjectResponse> Function(int id) load;

  const DLAdminCase({super.key, required this.engagementId, required this.onChanged, this.load = EngagementService.adminCase});

  @override
  State<DLAdminCase> createState() => _DLAdminCaseState();
}

class _DLAdminCaseState extends State<DLAdminCase> {
  Map<String, dynamic>? _case;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final result = await widget.load(widget.engagementId);
    if (!mounted) return;
    setState(() {
      _case = result.ok ? result.body : _case;
      _error = result.ok ? null : result.message;
    });
  }

  Future<void> _run(Future<ProjectResponse> Function() call, {bool changesEngagement = false}) async {
    setState(() => _busy = true);
    final result = await call();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
    if (!result.ok) return;
    await _reload();
    if (changesEngagement) widget.onChanged();
  }

  Future<String?> _askText({required String title, required String label, required String action, String? hint}) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 480,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (hint != null) ...[Text(hint, style: context.tt.bodySmall), const SizedBox(height: DevLinkTokens.spaceMd)],
            TextField(
              controller: controller,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              decoration: InputDecoration(labelText: label),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: Text(action)),
        ],
      ),
    );
  }

  Future<void> _note() async {
    final text = await _askText(
        title: tr('Add a private note'), label: tr('Note'), action: tr('Save note'), hint: tr('Only admins can see notes.'));
    if (text != null) await _run(() => EngagementService.addAdminNote(widget.engagementId, text));
  }

  Future<void> _message() async {
    final text = await _askText(
      title: tr('Message both parties'),
      label: tr('Message'),
      action: tr('Send to both'),
      hint: tr('It appears in their message thread as from the DevLink team, and both are notified.'),
    );
    if (text != null) await _run(() => EngagementService.messageBothParties(widget.engagementId, text));
  }

  Future<void> _decide(List<Map<String, dynamic>> requirements) async {
    final choice = await showDialog<(String, int?, String)>(
      context: context,
      builder: (context) => _DecisionDialog(requirements: requirements),
    );
    if (choice == null) return;
    final (kind, criterionId, text) = choice;
    await _run(() => EngagementService.recordDecision(widget.engagementId, kind: kind, criterionId: criterionId, text: text),
        changesEngagement: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = _case;
    if (c == null) {
      return DLCard(child: Text(_error ?? tr('Loading…'), style: context.tt.bodyMedium));
    }
    final entries = ((c['entries'] as List?) ?? []).cast<Map<String, dynamic>>();
    final requirements = ((c['requirements'] as List?) ?? []).cast<Map<String, dynamic>>();
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);

    return DLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('Notes are private to admins. Messages and decisions reach both parties. Every action here is recorded with who did it and when.'),
            style: muted),
        const SizedBox(height: DevLinkTokens.spaceMd),
        Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceSm, children: [
          OutlinedButton.icon(
              onPressed: _busy ? null : _note, icon: const Icon(Icons.sticky_note_2_outlined), label: Text(tr('Add a private note'))),
          if (c['canMessage'] == true)
            OutlinedButton.icon(
                onPressed: _busy ? null : _message, icon: const Icon(Icons.forum_outlined), label: Text(tr('Message both parties'))),
          if (c['canDecide'] == true)
            FilledButton.icon(
                onPressed: _busy ? null : () => _decide(requirements),
                icon: const Icon(Icons.gavel_rounded),
                label: Text(tr('Record a decision'))),
        ]),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Text(tr('Admin record'), style: context.tt.titleSmall),
        const SizedBox(height: DevLinkTokens.spaceSm),
        if (entries.isEmpty) Text(tr('No admin actions yet.'), style: muted),
        for (final (i, e) in entries.indexed) ...[
          if (i > 0) const DLDashedDivider(),
          _entry(e, muted),
        ],
      ]),
    );
  }

  Widget _entry(Map<String, dynamic> e, TextStyle? muted) {
    final kind = e['kind'] as String?;
    final (icon, title) = switch (kind) {
      'Note' => (Icons.sticky_note_2_outlined, tr('Private note')),
      'Message' => (Icons.forum_outlined, tr('Message to both parties')),
      _ => (
          Icons.gavel_rounded,
          e['requirement'] == null
              ? decisionLabel(e['decisionKind'] as String?)
              : trf('{kind} · requirement {n}', {'kind': decisionLabel(e['decisionKind'] as String?), 'n': e['requirement']})
        ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceSm),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: DevLinkTokens.iconSm, color: context.cs.primary),
        const SizedBox(width: DevLinkTokens.spaceSm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.tt.labelLarge),
            const SizedBox(height: DevLinkTokens.space2xs),
            Text(e['text'] as String? ?? '', textDirection: contentDirection(e['text'] as String? ?? ''), style: context.tt.bodyMedium),
            const SizedBox(height: DevLinkTokens.space2xs),
            Text('${e['adminEmail'] ?? ''} · ${formatWhen(e['createdAt'] as String?)}', style: muted),
          ]),
        ),
      ]),
    );
  }
}

class _DecisionDialog extends StatefulWidget {
  final List<Map<String, dynamic>> requirements;
  const _DecisionDialog({required this.requirements});

  @override
  State<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends State<_DecisionDialog> {
  String _kind = decisionKinds.first;
  int? _criterion;
  final _text = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (decisionNeedsRequirement(_kind) && _criterion == null) {
      setState(() => _problem = tr('Choose the requirement this decision is about.'));
      return;
    }
    Navigator.pop(context, (_kind, decisionNeedsRequirement(_kind) ? _criterion : null, _text.text));
  }

  @override
  Widget build(BuildContext context) {
    final cancelling = _kind == 'Cancellation';
    return AlertDialog(
      title: Text(tr('Record a decision')),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DropdownButtonFormField<String>(
              initialValue: _kind,
              decoration: InputDecoration(labelText: tr('How was it settled?')),
              items: [for (final k in decisionKinds) DropdownMenuItem(value: k, child: Text(decisionLabel(k)))],
              onChanged: (k) => setState(() {
                _kind = k ?? _kind;
                _problem = null;
              }),
            ),
            const SizedBox(height: DevLinkTokens.spaceSm),
            Text(decisionHint(_kind),
                style: context.tt.bodySmall?.copyWith(color: cancelling ? context.cs.error : context.cs.onSurfaceVariant)),
            if (decisionNeedsRequirement(_kind)) ...[
              const SizedBox(height: DevLinkTokens.spaceMd),
              DropdownButtonFormField<int>(
                initialValue: _criterion,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Requirement'), errorText: _problem),
                items: [
                  for (final r in widget.requirements)
                    DropdownMenuItem(
                      value: r['id'] as int,
                      child: Text('${r['order']}. ${isolated('${r['text']}')}', overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _criterion = v;
                  _problem = null;
                }),
              ),
            ],
            const SizedBox(height: DevLinkTokens.spaceMd),
            TextField(
              controller: _text,
              minLines: 3,
              maxLines: 6,
              maxLength: 1000,
              decoration: InputDecoration(
                labelText: switch (_kind) {
                  'AgreedWording' => tr('What the requirement means'),
                  'Cancellation' => tr('Reason for cancelling'),
                  _ => tr('What both parties agreed'),
                },
              ),
            ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        FilledButton(
          style: cancelling ? FilledButton.styleFrom(backgroundColor: context.cs.error, foregroundColor: context.cs.onError) : null,
          onPressed: _submit,
          child: Text(cancelling ? tr('Cancel engagement') : tr('Record decision')),
        ),
      ],
    );
  }
}
