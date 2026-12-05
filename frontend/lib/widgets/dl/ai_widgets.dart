import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../services/ai_service.dart';
import '../../theme/devlink_tokens.dart';
import 'dl_components.dart';
import 'dl_widgets.dart';

/// Marks advisory AI output so it is never mistaken for a decision.
class DLAiLabel extends StatelessWidget {
  const DLAiLabel({super.key});

  @override
  Widget build(BuildContext context) =>
      DLStatusChip(label: tr('AI suggestion'), icon: Icons.auto_awesome_outlined, kind: DLChipKind.info);
}

/// The calm state shown when AI cannot answer; the rest of the page keeps working.
class DLAiUnavailable extends StatelessWidget {
  final String? message;
  final String hint;

  const DLAiUnavailable({super.key, this.message, required this.hint});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline_rounded, size: DevLinkTokens.iconMd, color: scheme.onSurfaceVariant),
        const SizedBox(width: DevLinkTokens.spaceSm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(message ?? tr('AI suggestion unavailable'), style: text.bodyMedium),
            const SizedBox(height: DevLinkTokens.space2xs),
            Text(hint, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          ]),
        ),
      ]),
    );
  }
}

/// What the customer chose to take from a Scope Coach suggestion.
class ScopeCoachChoice {
  final String idea;
  final String? title;
  final List<String> criteria;
  final double? budgetMin;
  final double? budgetMax;
  final int? days;

  const ScopeCoachChoice({required this.idea, this.title, required this.criteria, this.budgetMin, this.budgetMax, this.days});
}

class _Criterion {
  final TextEditingController controller;
  bool selected = true;

  _Criterion(String text) : controller = TextEditingController(text: text);
}

/// AI Scope Coach: free text in, suggested requirements, vague words, questions and an estimate out.
/// Nothing is saved here: "Use" fills the wizard, and the customer still submits it through the readiness check.
class DLScopeCoach extends StatefulWidget {
  final ValueChanged<ScopeCoachChoice> onUse;
  final Future<bool> Function() available;
  final Future<AiAnswer> Function(String idea, String language) ask;

  const DLScopeCoach({super.key, required this.onUse, this.available = AiApi.available, this.ask = AiApi.scopeCoach});

  @override
  State<DLScopeCoach> createState() => _DLScopeCoachState();
}

class _DLScopeCoachState extends State<DLScopeCoach> {
  final _idea = TextEditingController();
  late final Future<bool> _available = widget.available();
  bool _asking = false;
  bool _used = false;
  String? _ideaError;
  AiAnswer? _answer;
  final List<_Criterion> _criteria = [];
  bool _useTitle = true;
  bool _useEstimate = true;

  @override
  void dispose() {
    _idea.dispose();
    for (final c in _criteria) {
      c.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _ask() async {
    final idea = _idea.text.trim();
    if (idea.length < 20) {
      setState(() => _ideaError = tr('Write at least 20 characters.'));
      return;
    }
    setState(() {
      _asking = true;
      _ideaError = null;
      _used = false;
    });
    final answer = await widget.ask(idea, languageManager.code);
    if (!mounted) return;
    setState(() {
      _asking = false;
      _answer = answer;
      for (final c in _criteria) {
        c.controller.dispose();
      }
      _criteria
        ..clear()
        ..addAll([for (final c in (answer.suggestion?['criteria'] as List? ?? const [])) _Criterion(c.toString())]);
      _useTitle = true;
      _useEstimate = true;
    });
  }

  void _use() {
    final s = _answer!.suggestion!;
    final estimate = s['estimate'] as Map<String, dynamic>;
    widget.onUse(ScopeCoachChoice(
      idea: _idea.text.trim(),
      title: _useTitle ? s['title'] as String? : null,
      criteria: [for (final c in _criteria) if (c.selected && c.controller.text.trim().isNotEmpty) c.controller.text.trim()],
      budgetMin: _useEstimate ? (estimate['budgetMin'] as num).toDouble() : null,
      budgetMax: _useEstimate ? (estimate['budgetMax'] as num).toDouble() : null,
      days: _useEstimate ? (estimate['days'] as num).toInt() : null,
    ));
    setState(() => _used = true);
  }

  void _dismiss() => setState(() {
        _answer = null;
        _used = false;
      });

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _available,
        builder: (context, snapshot) => snapshot.data == true
            ? Padding(padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceLg), child: _card(context))
            : const SizedBox.shrink(),
      );

  Widget _card(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const ValueKey('scope-coach'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.auto_awesome_outlined, color: scheme.primary, size: DevLinkTokens.iconMd),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Expanded(child: Text(tr('Scope Coach'), style: theme.textTheme.titleMedium)),
          ]),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            tr('Describe your idea in your own words, in English or Arabic. The AI suggests testable requirements, unclear words, questions and a rough budget. Nothing is saved until you submit the project.'),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          TextField(
            key: const ValueKey('scope-coach-idea'),
            controller: _idea,
            minLines: 3,
            maxLines: 6,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: tr('Your idea'),
              hintText: tr('Example: customers call me all day to book a haircut; I want them to book online.'),
              errorText: _ideaError,
              border: const OutlineInputBorder(),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.tonal(
              onPressed: _asking ? null : _ask,
              child: DLButtonLabel(tr('Suggest requirements'), icon: Icons.auto_awesome_outlined, loading: _asking),
            ),
          ),
          if (_answer != null) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            if (_answer!.available)
              _suggestion(theme)
            else
              DLAiUnavailable(
                message: _answer!.message == null ? null : tr(_answer!.message!),
                hint: tr('You can still write the brief yourself; templates and the readiness check work as usual.'),
              ),
          ],
        ]),
      ),
    );
  }

  Widget _suggestion(ThemeData theme) {
    final scheme = theme.colorScheme;
    final s = _answer!.suggestion!;
    final vague = (s['vagueWords'] as List).cast<Map<String, dynamic>>();
    final questions = (s['questions'] as List).cast<String>();
    final estimate = s['estimate'] as Map<String, dynamic>;
    final small = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    return Container(
      key: const ValueKey('scope-coach-suggestion'),
      padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const DLAiLabel(),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Expanded(child: Text(tr('Check and edit before you use it.'), style: small)),
        ]),
        const SizedBox(height: DevLinkTokens.spaceMd),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _useTitle,
          onChanged: (v) => setState(() => _useTitle = v ?? false),
          title: Text(s['title'] as String),
          subtitle: Text(tr('Suggested title'), style: small),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(tr('Suggested requirements'), style: theme.textTheme.titleSmall),
        const SizedBox(height: DevLinkTokens.spaceXs),
        for (var i = 0; i < _criteria.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Checkbox(
                value: _criteria[i].selected,
                onChanged: (v) => setState(() => _criteria[i].selected = v ?? false),
              ),
              Padding(padding: const EdgeInsets.only(top: DevLinkTokens.spaceMd), child: DLNumberChip(i + 1)),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Expanded(
                child: TextField(
                  controller: _criteria[i].controller,
                  maxLines: null,
                  maxLength: 300,
                  decoration: const InputDecoration(isDense: true, counterText: ''),
                ),
              ),
            ]),
          ),
        if (vague.isNotEmpty) ...[
          const SizedBox(height: DevLinkTokens.spaceSm),
          Text(tr('Unclear words in your idea'), style: theme.textTheme.titleSmall),
          const SizedBox(height: DevLinkTokens.spaceXs),
          for (final v in vague)
            Padding(
              padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceXs),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '“${v['word']}”', style: const TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(text: ' — ${v['why']}'),
              ]), style: theme.textTheme.bodyMedium),
            ),
        ],
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(tr('Questions to answer in your brief'), style: theme.textTheme.titleSmall),
        const SizedBox(height: DevLinkTokens.spaceXs),
        for (final q in questions)
          Padding(
            padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceXs),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.help_outline_rounded, size: DevLinkTokens.iconSm, color: scheme.onSurfaceVariant),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Expanded(child: Text(q, style: theme.textTheme.bodyMedium)),
            ]),
          ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _useEstimate,
          onChanged: (v) => setState(() => _useEstimate = v ?? false),
          title: Text(trf('Budget {b} · {d}', {
            'b': formatBudget((estimate['budgetMin'] as num).toDouble(), (estimate['budgetMax'] as num).toDouble()),
            'd': formatDeadline((estimate['days'] as num).toInt()),
          })),
          subtitle: Text(estimate['reason'] as String, style: small),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceSm, crossAxisAlignment: WrapCrossAlignment.center, children: [
          FilledButton(
            key: const ValueKey('scope-coach-use'),
            onPressed: _use,
            child: Text(tr('Use selected in my draft')),
          ),
          TextButton(onPressed: _dismiss, child: Text(tr('Dismiss'))),
          if (_used) Text(tr('Added to your draft. Check each step; nothing is saved until you submit.'), style: small?.copyWith(color: scheme.primary)),
        ]),
      ]),
    );
  }
}
