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

/// The programmer's delivery: Met or Not met with evidence for every requirement not yet accepted.
class DeliveryFormPage extends StatefulWidget {
  final Map<String, dynamic> engagement;

  const DeliveryFormPage({super.key, required this.engagement});

  @override
  State<DeliveryFormPage> createState() => _DeliveryFormPageState();
}

class _DeliveryFormPageState extends State<DeliveryFormPage> {
  final _draft = DeliveryDraft();
  final _noteController = TextEditingController();
  final Map<int, TextEditingController> _evidence = {};
  String? _error;
  int? _errorCriterion;
  bool _sending = false;
  Map<int, Map<String, dynamic>> _verdicts = {};

  late final List<Map<String, dynamic>> _open =
      ((widget.engagement['criteria'] as List?) ?? []).cast<Map<String, dynamic>>().where((c) => c['status'] != CriterionStatus.accepted).toList();

  @override
  void dispose() {
    _noteController.dispose();
    for (final c in _evidence.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _evidenceFor(int id) => _evidence.putIfAbsent(id, TextEditingController.new);

  Future<AiAnswer> _precheck() => AiApi.precheck(
        widget.engagement['id'] as int,
        [
          for (final c in _open)
            {'criterionId': c['id'], 'claim': _draft.claims[c['id'] as int], 'evidence': _evidenceFor(c['id'] as int).text.trim()},
        ],
        languageManager.code,
      );

  void _showVerdicts(Map<String, dynamic>? suggestion) => setState(() => _verdicts = {
        for (final i in ((suggestion?['items'] as List?) ?? const []).cast<Map<String, dynamic>>()) i['criterionId'] as int: i,
      });

  // Mirrors the server rules so the programmer sees the first problem before sending.
  (String, int?)? _check() {
    for (final c in _open) {
      final id = c['id'] as int;
      final order = c['order'] as int;
      if (_draft.claims[id] == null) return (trf('Answer requirement {n}.', {'n': order}), id);
      final evidence = _evidenceFor(id).text.trim();
      if (evidence.length < 5 || evidence.length > 500) {
        return (trf('Requirement {n}: add evidence of 5–500 characters, such as a note or a link.', {'n': order}), id);
      }
    }
    final note = _noteController.text.trim();
    if (note.length < 5 || note.length > 1000) return (tr('Add an overall note of 5–1000 characters.'), null);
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
    for (final c in _open) {
      _draft.evidence[c['id'] as int] = _evidenceFor(c['id'] as int).text;
    }
    _draft.note = _noteController.text;
    setState(() {
      _sending = true;
      _error = null;
      _errorCriterion = null;
    });
    final result = await EngagementService.deliver(widget.engagement['id'] as int, _draft, _open.map((c) => c['id'] as int));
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
    final revisionsUsed = widget.engagement['revisionsUsed'] as int? ?? 0;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(title: Text(revisionsUsed > 0 ? tr('Revised delivery') : tr('Submit delivery'))),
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
                        Text(tr('Show how you met each requirement'), style: theme.textTheme.headlineSmall),
                        const SizedBox(height: DevLinkTokens.spaceXs),
                        Text(
                            revisionsUsed > 0
                                ? tr('Answer the requirements that still need work. Accepted ones stay accepted.')
                                : tr('Answer every requirement. Add a note or a link the customer can check.'),
                            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                        const SizedBox(height: DevLinkTokens.spaceXl),
                        for (final c in _open) ...[_card(theme, c), const SizedBox(height: DevLinkTokens.spaceLg)],
                        DLCard(
                          child: TextField(
                            controller: _noteController,
                            maxLength: 1000,
                            maxLines: 4,
                            decoration: InputDecoration(
                              labelText: tr('Overall note'),
                              hintText: tr('What you delivered, where to try it, and anything the customer should know.'),
                            ),
                          ),
                        ),
                        const SizedBox(height: DevLinkTokens.spaceLg),
                        DLAiPanel(
                          title: tr('AI pre-check'),
                          description: tr('Before you send, the AI reads your evidence for each requirement and says whether it supports it. It only advises: nothing is sent until you press Submit delivery.'),
                          buttonLabel: tr('Check my evidence'),
                          unavailableHint: tr('You can still submit; the customer reviews each requirement as usual.'),
                          ask: _precheck,
                          onAnswer: _showVerdicts,
                        ),
                        if (_error != null && _errorCriterion == null) ...[
                          Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error)),
                          const SizedBox(height: DevLinkTokens.spaceMd),
                        ],
                        FilledButton(
                          onPressed: _sending ? null : _submit,
                          child: _sending
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(tr('Submit delivery')),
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
    final claim = _draft.claims[id];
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
            Expanded(child: Text(c['text'] ?? '', textDirection: contentDirection(c['text'] ?? ''), style: theme.textTheme.bodyLarge)),
          ]),
          if ((c['reviewNote'] as String?)?.isNotEmpty == true) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            Text(trf("Customer's note: {note}", {'note': c['reviewNote']}), style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ],
          const SizedBox(height: DevLinkTokens.spaceMd),
          Wrap(spacing: DevLinkTokens.spaceSm, children: [
            ChoiceChip(
              label: Text(tr('Met')),
              selected: claim == 'Met',
              onSelected: (_) => setState(() => _draft.claims[id] = 'Met'),
            ),
            ChoiceChip(
              label: Text(tr('Not met')),
              selected: claim == 'NotMet',
              onSelected: (_) => setState(() => _draft.claims[id] = 'NotMet'),
            ),
          ]),
          const SizedBox(height: DevLinkTokens.spaceMd),
          TextField(
            controller: _evidenceFor(id),
            // A verdict is about the text it read; editing makes it stale.
            onChanged: (_) {
              if (_verdicts.remove(id) != null) setState(() {});
            },
            maxLength: 500,
            decoration: InputDecoration(
              labelText: trf('Evidence for requirement {n}', {'n': c['order']}),
              hintText: claim == 'NotMet' ? tr('Explain what is missing and why.') : tr('A link or a short note the customer can check.'),
            ),
          ),
          if (_verdicts[id] case final v?) ...[
            const SizedBox(height: DevLinkTokens.spaceSm),
            DLAiVerdict(verdict: v['verdict'] as String, reason: v['reason'] as String),
          ],
        ],
      ),
    );
  }
}
