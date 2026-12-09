import '../../l10n/language.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/project_domains.dart';
import '../../data/project_templates.dart';
import '../../widgets/dl/ai_widgets.dart';
import '../../services/project_service.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../Common/project_details_page.dart';
import '../../widgets/dl/dl_brand.dart';

/// Guided brief for customers: basics, problem and users, acceptance criteria, then budget and review.
class NewProjectPage extends StatefulWidget {
  final int userId;

  /// Set when editing a pending or rejected project.
  final int? projectId;
  final ProjectDraft? initial;

  const NewProjectPage({super.key, required this.userId, this.projectId, this.initial});

  @override
  State<NewProjectPage> createState() => _NewProjectPageState();
}

class _CriterionField {
  final Key key = UniqueKey();
  final TextEditingController controller;

  _CriterionField(String text) : controller = TextEditingController(text: text);
}

class _NewProjectPageState extends State<NewProjectPage> {
  static const _steps = ['Basics', 'Problem and users', 'Acceptance criteria', 'Budget and review'];
  static final _vague = RegExp(r'\b(nice|fast|modern|good|beautiful)\b', caseSensitive: false);

  int _step = 0;
  final _title = TextEditingController();
  final _problem = TextEditingController();
  final _users = TextEditingController();
  final _budgetMin = TextEditingController();
  final _budgetMax = TextEditingController();
  final _deadline = TextEditingController();
  final List<_CriterionField> _criteria = [];

  Map<String, String> _fieldErrors = {};
  String? _banner;
  Readiness? _readiness;
  bool _checking = false;
  bool _submitting = false;
  Timer? _debounce;

  String? _templateId;
  String? _domain;

  bool get _editing => widget.projectId != null;

  // Fills only what the customer has not written yet; requirements already typed are kept.
  void _useTemplate(ProjectTemplate template) {
    final t = template.text(languageManager.code);
    void fill(TextEditingController c, String v) {
      if (c.text.trim().isEmpty) c.text = v;
    }

    setState(() {
      _templateId = template.id;
      _domain ??= template.domain;
      fill(_title, t.title);
      fill(_problem, t.problem);
      fill(_users, t.users);
      for (final blank in _criteria.where((c) => c.controller.text.trim().isEmpty).toList()) {
        _criteria.remove(blank);
        blank.controller.dispose();
      }
      final existing = _criteria.map((c) => c.controller.text.trim()).toSet();
      for (final c in t.criteria) {
        if (_criteria.length >= 20) break;
        if (!existing.contains(c)) _criteria.add(_CriterionField(c));
      }
      _fieldErrors = {};
    });
  }

  // The customer picked these from an AI suggestion; requirements already typed are kept.
  void _useCoach(ScopeCoachChoice choice) {
    setState(() {
      if (choice.title != null) _title.text = choice.title!;
      if (_problem.text.trim().isEmpty) _problem.text = choice.idea;
      for (final blank in _criteria.where((c) => c.controller.text.trim().isEmpty).toList()) {
        _criteria.remove(blank);
        blank.controller.dispose();
      }
      final existing = _criteria.map((c) => c.controller.text.trim()).toSet();
      for (final c in choice.criteria) {
        if (_criteria.length >= 20) break;
        if (!existing.contains(c)) _criteria.add(_CriterionField(c));
      }
      if (choice.budgetMin != null) _budgetMin.text = _number(choice.budgetMin);
      if (choice.budgetMax != null) _budgetMax.text = _number(choice.budgetMax);
      if (choice.days != null) _deadline.text = choice.days.toString();
      if (choice.domain != null) _domain = choice.domain;
      _fieldErrors = {};
    });
  }

  Widget _templates(ThemeData theme) {
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Start from a template (optional)'), style: theme.textTheme.titleSmall),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(tr('Fills the empty fields with a typical brief and its requirements. Budget and deadline stay yours to set.'),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Wrap(
          spacing: DevLinkTokens.spaceSm,
          runSpacing: DevLinkTokens.spaceSm,
          children: [
            for (final template in projectTemplates)
              ChoiceChip(
                label: Text(template.text(languageManager.code).name),
                selected: _templateId == template.id,
                onSelected: (_) => _useTemplate(template),
              ),
          ],
        ),
        if (_templateId != null) ...[
          const SizedBox(height: DevLinkTokens.spaceSm),
          Text(tr('Template added. Change anything that does not match your business.'),
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.primary)),
        ],
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    final d = widget.initial;
    if (d != null) {
      _title.text = d.title;
      _problem.text = d.problemStatement;
      _users.text = d.targetUsers;
      _budgetMin.text = _number(d.budgetMin);
      _budgetMax.text = _number(d.budgetMax);
      _deadline.text = d.deadlineDays?.toString() ?? '';
      _domain = domainById(d.domain)?.id;
    }
    for (final c in (d?.criteria.isNotEmpty == true ? d!.criteria : ['', '', ''])) {
      _criteria.add(_CriterionField(c));
    }
  }

  static String _number(double? v) => v == null ? '' : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString());

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [_title, _problem, _users, _budgetMin, _budgetMax, _deadline]) {
      c.dispose();
    }
    for (final c in _criteria) {
      c.controller.dispose();
    }
    super.dispose();
  }

  ProjectDraft get _draft => ProjectDraft(
        title: _title.text,
        problemStatement: _problem.text,
        targetUsers: _users.text,
        budgetMin: double.tryParse(_budgetMin.text.trim()),
        budgetMax: double.tryParse(_budgetMax.text.trim()),
        deadlineDays: int.tryParse(_deadline.text.trim()),
        criteria: _criteria.map((c) => c.controller.text).toList(),
        domain: _domain,
      );

  // Field limits that the server refuses with 400; readiness rules are left to the server.
  Map<String, String> _validateStep(int step) {
    final errors = <String, String>{};
    if (step == 2) {
      final filled = _criteria.where((c) => c.controller.text.trim().isNotEmpty).toList();
      if (filled.isEmpty) errors['criteria'] = tr('Add at least one acceptance criterion.');
      for (var i = 0; i < _criteria.length; i++) {
        final t = _criteria[i].controller.text.trim();
        if (t.isNotEmpty && t.length < 10) errors['criteria[$i]'] = tr('Use at least 10 characters.');
      }
    }
    if (step == 3) {
      final min = _budgetMin.text.trim(), max = _budgetMax.text.trim(), days = _deadline.text.trim();
      if (min.isNotEmpty && double.tryParse(min) == null) errors['budgetMin'] = tr('Enter a number.');
      if (max.isNotEmpty && double.tryParse(max) == null) errors['budgetMax'] = tr('Enter a number.');
      final d = int.tryParse(days);
      if (days.isNotEmpty && (d == null || d < 1 || d > 365)) errors['deadlineDays'] = tr('Enter 1–365 days.');
    }
    return errors;
  }

  void _go(int step) {
    if (step > _step) {
      final errors = _validateStep(_step);
      if (errors.isNotEmpty) {
        setState(() => _fieldErrors = errors);
        return;
      }
    }
    setState(() {
      _fieldErrors = {};
      _banner = null;
      _step = step;
    });
    if (step == 3) _checkReadiness();
  }

  void _scheduleCheck() {
    if (_step != 3) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _checkReadiness);
  }

  Future<void> _checkReadiness() async {
    setState(() => _checking = true);
    final result = await ProjectService.checkReadiness(_draft);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _readiness = result.readiness;
      if (!result.ok) _banner = result.message;
    });
  }

  Future<void> _submit() async {
    final errors = _validateStep(3);
    if (errors.isNotEmpty) {
      setState(() => _fieldErrors = errors);
      return;
    }
    setState(() {
      _submitting = true;
      _banner = null;
    });
    final result = _editing ? await ProjectService.update(widget.projectId!, _draft) : await ProjectService.create(_draft);
    if (!mounted) return;
    setState(() => _submitting = false);

    if (result.ok) {
      final id = _editing ? widget.projectId! : result.body['id'] as int;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(_editing ? tr('Changes saved. Your project is back in review.') : tr('Project submitted. We review projects within 2 working days.'))),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ProjectDetailsPage(projectId: id, currentUserId: widget.userId, currentUserType: 'Customer')),
      );
      return;
    }
    setState(() {
      _readiness = result.readiness ?? _readiness;
      _fieldErrors = result.fieldErrors;
      _banner = result.statusCode == 422 ? tr('Fix the items in the readiness check before submitting.') : result.message;
      final first = _fieldErrors.keys.firstOrNull;
      if (first != null) {
        _step = first.startsWith('title')
            ? 0
            : first.startsWith('problem') || first.startsWith('target')
                ? 1
                : first.startsWith('criteria')
                    ? 2
                    : 3;
      }
    });
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isPhone = MediaQuery.sizeOf(context).width < 720;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(title: Text(_editing ? tr('Edit project') : tr('New project'))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: DLPageFrame(
                    child: Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: isPhone ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl, vertical: DevLinkTokens.spaceXl),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 760),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _stepHeader(theme),
                                const SizedBox(height: DevLinkTokens.spaceXl),
                                if (_banner != null) ...[_bannerBox(theme), const SizedBox(height: DevLinkTokens.spaceLg)],
                                [_basics, _problemStep, _criteriaStep, _reviewStep][_step](theme),
                              ],
                            ),
                          ),
                        ))),
              ),
            ),
            _bottomBar(theme, isPhone),
          ],
        ),
      ),
    );
  }

  Widget _stepHeader(ThemeData theme) {
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(trf('Step {a} of {b}', {'a': _step + 1, 'b': _steps.length}), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(tr(_steps[_step]), style: theme.textTheme.headlineSmall),
        const SizedBox(height: DevLinkTokens.spaceMd),
        Row(
          children: [
            for (var i = 0; i < _steps.length; i++) ...[
              if (i > 0) const SizedBox(width: DevLinkTokens.spaceXs),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= _step ? scheme.primary : scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusXs),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _bannerBox(ThemeData theme) {
    final scheme = theme.colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
        decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm)),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: scheme.onErrorContainer, size: DevLinkTokens.iconMd),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Expanded(child: Text(_banner!, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onErrorContainer))),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required ThemeData theme,
    required String label,
    required TextEditingController controller,
    String? helper,
    String? errorKey,
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    String? prefix,
    String? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The visible label is read as the field's own name, so screen readers say what to type.
          ExcludeSemantics(child: Text(label, style: theme.textTheme.labelLarge)),
          const SizedBox(height: DevLinkTokens.spaceSm),
          Semantics(
            label: label,
            child: TextField(
            controller: controller,
            maxLines: maxLines,
            minLines: maxLines > 1 ? 3 : 1,
            maxLength: maxLength,
            keyboardType: keyboard,
            inputFormatters: formatters,
            onChanged: (_) {
              if (errorKey != null && _fieldErrors.containsKey(errorKey)) setState(() => _fieldErrors.remove(errorKey));
              _scheduleCheck();
            },
            decoration: InputDecoration(
              helperText: helper,
              errorText: errorKey == null ? null : _fieldErrors[errorKey],
              prefixText: prefix,
              suffixText: suffix,
            ),
          ),
          ),
        ],
      ),
    );
  }

  Widget _basics(ThemeData theme) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_editing) DLScopeCoach(onUse: _useCoach),
          Text(tr('Give your project a short, specific title.'), style: theme.textTheme.bodyLarge),
          const SizedBox(height: DevLinkTokens.spaceLg),
          _field(
            theme: theme,
            label: tr('Project title'),
            controller: _title,
            helper: tr('10–120 characters. Example: "Appointment booking site for a salon in Nablus"'),
            errorKey: 'title',
            maxLength: 120,
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          _domainPicker(theme),
          if (!_editing) ...[
            const SizedBox(height: DevLinkTokens.spaceLg),
            _templates(theme),
          ],
        ],
      );

  // One domain per project; templates and the Scope Coach suggest one, the customer decides.
  Widget _domainPicker(ThemeData theme) {
    final scheme = theme.colorScheme;
    final picked = domainById(_domain);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Domain'), style: theme.textTheme.titleSmall),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(picked == null ? tr('What kind of software is it? Programmers filter projects by domain.') : tr(picked.hint),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Wrap(
          spacing: DevLinkTokens.spaceSm,
          runSpacing: DevLinkTokens.spaceSm,
          children: [
            for (final d in projectDomains)
              ChoiceChip(
                avatar: Icon(d.icon, size: 18),
                showCheckmark: false,
                label: Text(tr(d.label)),
                selected: _domain == d.id,
                onSelected: (on) => setState(() {
                  _domain = on ? d.id : null;
                  _fieldErrors.remove('domain');
                  _scheduleCheck();
                }),
              ),
          ],
        ),
        if (_fieldErrors['domain'] != null) ...[
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(tr(_fieldErrors['domain']!), style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
        ],
      ],
    );
  }

  Widget _problemStep(ThemeData theme) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(
            theme: theme,
            label: tr('What problem should this solve?'),
            controller: _problem,
            helper: tr('At least 50 characters. Describe what happens today and why it is a problem.'),
            errorKey: 'problemStatement',
            maxLines: 6,
            maxLength: 2000,
          ),
          _field(
            theme: theme,
            label: tr('Who will use it? (optional)'),
            controller: _users,
            helper: tr('For example: "Salon customers on their phones, and the owner on a laptop."'),
            errorKey: 'targetUsers',
            maxLines: 3,
            maxLength: 1000,
          ),
        ],
      );

  Widget _criteriaStep(ThemeData theme) {
    final scheme = theme.colorScheme;
    final dl = theme.extension<DevLinkColors>() ?? DevLinkColors.light;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('List what the finished work must do. Programmers answer each one, and delivery is checked against the same list.'),
            style: theme.textTheme.bodyLarge),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(tr('Write something you could check yourself: "When I …, then …". 10–300 characters each, up to 20.'),
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        if (_fieldErrors['criteria'] != null) ...[
          const SizedBox(height: DevLinkTokens.spaceSm),
          Text(_fieldErrors['criteria']!, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error)),
        ],
        const SizedBox(height: DevLinkTokens.spaceLg),
        for (var i = 0; i < _criteria.length; i++)
          Padding(
            key: _criteria[i].key,
            padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: const EdgeInsets.only(top: DevLinkTokens.spaceMd), child: DLNumberChip(i + 1)),
                const SizedBox(width: DevLinkTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The label never floats, so it disappears once there is text; screen readers keep it.
                      Semantics(
                        label: trf('Requirement {n}', {'n': i + 1}),
                        child: TextField(
                          controller: _criteria[i].controller,
                          maxLength: 300,
                          maxLines: 3,
                          minLines: 1,
                          onChanged: (_) => setState(() => _fieldErrors.remove('criteria[$i]')),
                          decoration: InputDecoration(
                            labelText: trf('Requirement {n}', {'n': i + 1}),
                            floatingLabelBehavior: FloatingLabelBehavior.never,
                            hintText: i == 0 ? 'A customer can book a 30-minute slot from a phone.' : null,
                            errorText: _fieldErrors['criteria[$i]'],
                            counterText: '',
                          ),
                        ),
                      ),
                      if (_vague.hasMatch(_criteria[i].controller.text))
                        Padding(
                          padding: const EdgeInsets.only(top: DevLinkTokens.spaceXs),
                          child: Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, size: DevLinkTokens.iconSm, color: dl.warning),
                              const SizedBox(width: DevLinkTokens.spaceXs),
                              Expanded(
                                child: Text(tr('This may be hard to verify. Describe what you will check.'),
                                    style: theme.textTheme.bodySmall?.copyWith(color: dl.warning)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: trf('Move requirement {n} up', {'n': i + 1}),
                  onPressed: i == 0 ? null : () => setState(() => _criteria.insert(i - 1, _criteria.removeAt(i))),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
                IconButton(
                  tooltip: trf('Move requirement {n} down', {'n': i + 1}),
                  onPressed: i == _criteria.length - 1 ? null : () => setState(() => _criteria.insert(i + 1, _criteria.removeAt(i))),
                  icon: const Icon(Icons.arrow_downward_rounded),
                ),
                IconButton(
                  tooltip: trf('Remove requirement {n}', {'n': i + 1}),
                  onPressed: _criteria.length == 1
                      ? null
                      : () => setState(() {
                            _criteria.removeAt(i).controller.dispose();
                            _fieldErrors.removeWhere((k, _) => k.startsWith('criteria['));
                          }),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          onPressed: _criteria.length >= 20 ? null : () => setState(() => _criteria.add(_CriterionField(''))),
          icon: const Icon(Icons.add_rounded),
          label: Text(_criteria.length >= 20 ? tr('Up to 20 requirements') : tr('Add requirement')),
        ),
      ],
    );
  }

  Widget _reviewStep(ThemeData theme) {
    final scheme = theme.colorScheme;
    final draft = _draft;
    final criteria = draft.criteria.map((c) => c.trim()).where((c) => c.isNotEmpty).toList();
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];

    Widget section(String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: DevLinkTokens.spaceXs),
              Text(body.trim().isEmpty ? '—' : body.trim(), textDirection: contentDirection(body.trim().isEmpty ? '—' : body.trim()), style: theme.textTheme.bodyLarge),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _field(
                  theme: theme,
                  label: tr('Budget from'),
                  controller: _budgetMin,
                  errorKey: 'budgetMin',
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  formatters: digits,
                  prefix: '\$ '),
            ),
            const SizedBox(width: DevLinkTokens.spaceMd),
            Expanded(
              child: _field(
                  theme: theme,
                  label: tr('Budget up to'),
                  controller: _budgetMax,
                  errorKey: 'budgetMax',
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  formatters: digits,
                  prefix: '\$ '),
            ),
          ],
        ),
        _field(
          theme: theme,
          label: tr('Deadline'),
          controller: _deadline,
          helper: tr('Days from the start of the work, 1–365.'),
          errorKey: 'deadlineDays',
          keyboard: TextInputType.number,
          formatters: [FilteringTextInputFormatter.digitsOnly],
          suffix: 'days',
        ),
        const DLPaymentNotice(),
        const SizedBox(height: DevLinkTokens.spaceXl),
        DLReadinessPanel(readiness: _readiness, loading: _checking && _readiness == null),
        const SizedBox(height: DevLinkTokens.spaceXl),
        Text(tr('Review'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: DevLinkTokens.spaceMd),
        section(tr('Title'), draft.title),
        section(tr('Domain'), draft.domain == null ? tr('Other (not chosen)') : domainLabel(draft.domain)),
        section(tr('The problem'), draft.problemStatement),
        section(tr('Who will use it'), draft.targetUsers),
        Text(tr('Acceptance criteria'), style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceSm),
        criteria.isEmpty
            ? Text(tr('No requirements yet.'), style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant))
            : DLCriteriaList(criteria: criteria),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Text('${formatBudget(draft.budgetMin, draft.budgetMax)} · ${formatDeadline(draft.deadlineDays)}', style: theme.textTheme.titleMedium),
      ],
    );
  }

  Widget _bottomBar(ThemeData theme, bool isPhone) {
    final scheme = theme.colorScheme;
    final last = _step == _steps.length - 1;
    final blocked = last && (_readiness == null || !_readiness!.ready);
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      padding: EdgeInsets.symmetric(horizontal: isPhone ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl, vertical: DevLinkTokens.spaceMd),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Row(
            children: [
              if (_step > 0) OutlinedButton(onPressed: _submitting ? null : () => _go(_step - 1), child: Text(tr('Back'))),
              const Spacer(),
              if (blocked && !_checking)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceMd),
                    child: Text(tr('Fix the items above to submit.'),
                        textAlign: TextAlign.end, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                ),
              FilledButton(
                onPressed: _submitting || (last && (blocked || _checking)) ? null : (last ? _submit : () => _go(_step + 1)),
                child: _submitting
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(tr(last ? (_editing ? tr('Save and resubmit') : tr('Submit for review')) : tr('Next'))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
