import '../../l10n/language.dart';
import 'package:flutter/material.dart';

import '../../services/ai_service.dart';
import '../../services/engagement_service.dart';
import '../../widgets/dl/ai_widgets.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../../widgets/dl/engagement_widgets.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_brand.dart';

/// The customer's review: accept each delivered requirement or ask for a revision with a note.
class ReviewDeliveryPage extends StatefulWidget {
  final Map<String, dynamic> engagement;

  const ReviewDeliveryPage({super.key, required this.engagement});

  @override
  State<ReviewDeliveryPage> createState() => _ReviewDeliveryPageState();
}

class _ReviewDeliveryPageState extends State<ReviewDeliveryPage> {
  final _draft = ReviewDraft();
  final Map<int, TextEditingController> _notes = {};
  String? _error;
  int? _errorCriterion;
  bool _sending = false;
  Map<int, Map<String, dynamic>> _summaries = {};

  late final List<Map<String, dynamic>> _items =
      ((widget.engagement['criteria'] as List?) ?? []).cast<Map<String, dynamic>>().where((c) => c['status'] == CriterionStatus.inReview).toList();

  bool get _canRevise => (widget.engagement['actions'] as Map?)?['canRequestRevision'] == true;

  @override
  void dispose() {
    for (final c in _notes.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _noteFor(int id) => _notes.putIfAbsent(id, TextEditingController.new);

  (String, int?)? _check() {
    for (final c in _items) {
      final id = c['id'] as int;
      final order = c['order'] as int;
      final decision = _draft.decisions[id];
      if (decision == null) return (trf('Decide on requirement {n}.', {'n': order}), id);
      if (decision == 'Revise' && _noteFor(id).text.trim().length < 5) {
        return (trf('Requirement {n}: explain what needs revision in 5–500 characters.', {'n': order}), id);
      }
      if (decision == 'Accept' && c['claim'] == 'NotMet' && !_draft.waived.contains(id)) {
        return (trf('Requirement {n} was marked not met. Confirm the waiver to accept it.', {'n': order}), id);
      }
    }
    return null;
  }

  Future<void> _submit() async {
    final problem = _check();
    if (problem != null) {
      setState(() {
        _error = problem.$1;
        _errorCriterion = problem.$2;
      });
      return;
    }
    final completes = _items.every((c) => _draft.decisions[c['id']] == 'Accept') &&
        (widget.engagement['criteriaAccepted'] as int? ?? 0) + _items.length == (widget.engagement['criteriaTotal'] as int? ?? -1);
    if (completes) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('Accept everything?')),
          content: Text(tr('Every requirement will be accepted and the engagement completes. This cannot be undone.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Go back'))),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Accept and complete'))),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    for (final c in _items) {
      _draft.notes[c['id'] as int] = _noteFor(c['id'] as int).text;
    }
    setState(() {
      _sending = true;
      _error = null;
      _errorCriterion = null;
    });
    final result = await EngagementService.review(widget.engagement['id'] as int, _draft, _items.map((c) => c['id'] as int));
    if (!mounted) return;
    setState(() => _sending = false);
    if (result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
      Navigator.pop(context, true);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final deliveries = ((widget.engagement['deliveries'] as List?) ?? []).cast<Map<String, dynamic>>();
    final latest = deliveries.isEmpty ? null : deliveries.last;
    final used = widget.engagement['revisionsUsed'] as int? ?? 0;
    final max = widget.engagement['maxRevisions'] as int? ?? 2;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(title: Text(tr('Review delivery'))),
      body: SingleChildScrollView(
        child: DLPageFrame(
            child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.spaceXl),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(widget.engagement['projectTitle'] ?? '', textDirection: contentDirection(widget.engagement['projectTitle'] ?? ''), style: theme.textTheme.bodyMedium?.copyWith(color: scheme.primary)),
                        const SizedBox(height: DevLinkTokens.spaceSm),
                        Text(trf('Delivery {n} from {name}', {'n': latest?['round'] ?? '', 'name': widget.engagement['programmerName'] ?? tr('the programmer')}),
                            style: theme.textTheme.headlineSmall),
                        const SizedBox(height: DevLinkTokens.spaceXs),
                        Text(
                            _canRevise
                                ? trf('Accept each requirement or ask for a revision. Revision rounds used: {used} of {max}.', {'used': used, 'max': max})
                                : tr('No revision rounds are left. Accept the remaining requirements, or request cancellation from the engagement page.'),
                            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                        if (latest != null) ...[
                          const SizedBox(height: DevLinkTokens.spaceLg),
                          DLCard(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(tr("Programmer's note"), style: theme.textTheme.labelLarge),
                              const SizedBox(height: DevLinkTokens.spaceXs),
                              Text(latest['note'] ?? '', textDirection: contentDirection(latest['note'] ?? ''), style: theme.textTheme.bodyLarge),
                            ]),
                          ),
                        ],
                        const SizedBox(height: DevLinkTokens.spaceXl),
                        DLAiPanel(
                          title: tr('AI summary'),
                          description: tr('The AI explains in plain words what the programmer says was done for each requirement, and how you can check it yourself. It never accepts or rejects anything.'),
                          buttonLabel: tr('Summarise this delivery'),
                          unavailableHint: tr('You can still review each requirement with the evidence below.'),
                          ask: () => AiApi.reviewSummary(widget.engagement['id'] as int, languageManager.code),
                          onAnswer: (s) => setState(() => _summaries = {
                                for (final i in ((s?['items'] as List?) ?? const []).cast<Map<String, dynamic>>()) i['criterionId'] as int: i,
                              }),
                          summary: (s) => Text(s['overall'] as String, style: theme.textTheme.bodyLarge, textDirection: contentDirection(s['overall'] as String)),
                        ),
                        for (final c in _items) ...[_card(theme, c), const SizedBox(height: DevLinkTokens.spaceLg)],
                        if (_error != null && _errorCriterion == null) ...[
                          Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error)),
                          const SizedBox(height: DevLinkTokens.spaceMd),
                        ],
                        FilledButton(
                          onPressed: _sending ? null : _submit,
                          child: _sending
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(tr('Send review')),
                        ),
                      ],
                    ),
                  ),
                ))),
      ),
    );
  }

  Widget _card(ThemeData theme, Map<String, dynamic> c) {
    final scheme = theme.colorScheme;
    final id = c['id'] as int;
    final decision = _draft.decisions[id];
    final notMet = c['claim'] == 'NotMet';
    return DLCard(
      borderColor: _errorCriterion == id ? scheme.error : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_errorCriterion == id && _error != null) ...[
            Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error)),
            const SizedBox(height: DevLinkTokens.spaceMd),
          ],
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            DLNumberChip(c['order'] as int),
            const SizedBox(width: DevLinkTokens.spaceMd),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c['text'] ?? '', textDirection: contentDirection(c['text'] ?? ''), style: theme.textTheme.bodyLarge),
                const SizedBox(height: DevLinkTokens.spaceSm),
                notMet
                    ? DLStatusChip(label: tr('Marked not met'), icon: Icons.close_rounded, kind: DLChipKind.warning)
                    : DLStatusChip(label: tr('Marked met'), icon: Icons.check_rounded, kind: DLChipKind.success),
              ]),
            ),
          ]),
          const SizedBox(height: DevLinkTokens.spaceMd),
          Text(tr('Evidence'), style: theme.textTheme.labelLarge),
          const SizedBox(height: DevLinkTokens.spaceXs),
          SelectableText(c['evidence'] ?? '', style: theme.textTheme.bodyMedium),
          if (_summaries[id] case final s?) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            DLAiCriterionSummary(summary: s['summary'] as String, howToCheck: s['howToCheck'] as String),
          ],
          const SizedBox(height: DevLinkTokens.spaceMd),
          Wrap(spacing: DevLinkTokens.spaceSm, children: [
            ChoiceChip(
              label: Text(tr('Accept')),
              selected: decision == 'Accept',
              onSelected: (_) => setState(() => _draft.decisions[id] = 'Accept'),
            ),
            ChoiceChip(
              label: Text(tr('Needs revision')),
              selected: decision == 'Revise',
              onSelected: _canRevise ? (_) => setState(() => _draft.decisions[id] = 'Revise') : null,
            ),
          ]),
          if (decision == 'Revise') ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            TextField(
              controller: _noteFor(id),
              maxLength: 500,
              maxLines: 2,
              decoration: InputDecoration(labelText: tr('What needs to change')),
            ),
          ],
          if (decision == 'Accept' && notMet)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _draft.waived.contains(id),
              onChanged: (v) => setState(() => v == true ? _draft.waived.add(id) : _draft.waived.remove(id)),
              title: Text(tr('Accept without it being met (waiver)')),
              subtitle: Text(tr('It counts as not met on the programmer\'s record.')),
            ),
        ],
      ),
    );
  }
}
