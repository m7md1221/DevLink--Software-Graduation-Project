import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../widgets/dl/dl_components.dart';

import '../../services/ai_service.dart';
import '../../services/engagement_service.dart';
import '../../widgets/dl/ai_widgets.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../../widgets/dl/dispute_widgets.dart';
import '../../widgets/dl/engagement_widgets.dart';
import '../../widgets/dl/message_widgets.dart';
import '../../widgets/dl/portfolio_widgets.dart';
import '../../widgets/dl/review_widgets.dart';
import '../../widgets/dl/scope_change_widgets.dart';
import '../Customer/review_delivery_page.dart';
import '../Programmer/delivery_form_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/motion.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/motion/dl_feedback.dart';

/// One engagement for either party: the requirements checklist, progress, timeline and the caller's actions.
class EngagementPage extends StatefulWidget {
  final int engagementId;

  const EngagementPage({super.key, required this.engagementId});

  @override
  State<EngagementPage> createState() => _EngagementPageState();
}

class _EngagementPageState extends State<EngagementPage> {
  Map<String, dynamic>? _e;
  String? _error;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _e == null;
      _error = null;
    });
    final before = _e?['status'];
    final result = await EngagementService.get(widget.engagementId);
    if (!mounted) return;
    // Seen finishing here (the customer's last accept, then this reload): a short celebration, once.
    if (result.ok &&
        before != null &&
        before != EngagementStatus.completed &&
        result.body['status'] == EngagementStatus.completed) {
      // The accepted checks and the bar play first; the card would cover them.
      Future.delayed(DLMotion.of(context, const Duration(milliseconds: 900)), () => _celebrate(result.body['role'] as String?));
    }
    setState(() {
      _loading = false;
      if (result.ok) {
        _e = result.body;
      } else {
        _error = result.statusCode == 403 || result.statusCode == 404
            ? tr("This engagement isn't available to you.")
            : tr("We couldn't load this engagement. Check your connection and try again.");
      }
    });
  }

  void _celebrate(String? role) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    showDLCelebration(
      context,
      title: tr('Engagement completed'),
      message: role == 'programmer'
          ? tr('Every requirement was accepted. Well done.')
          : tr('Every requirement is accepted. You can leave a review below.'),
    );
  }

  void _toast(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _open(Widget page) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => page));
    if (changed == true && mounted) _load();
  }

  Future<String?> _askReason({required String title, required String action}) {
    final controller = TextEditingController();
    String? error;
    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 440,
            child: TextField(
              controller: controller,
              maxLength: 500,
              maxLines: 3,
              decoration: InputDecoration(labelText: tr('Reason'), errorText: error),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Keep working'))),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().length < 5) {
                  setDialog(() => error = tr('Give a reason of 5–500 characters.'));
                  return;
                }
                Navigator.pop(context, controller.text.trim());
              },
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _run(Future<dynamic> Function() call) async {
    setState(() => _busy = true);
    final result = await call();
    if (!mounted) return;
    setState(() => _busy = false);
    _toast(result.message);
    _load();
  }

  Future<void> _requestCancellation() async {
    final reason = await _askReason(title: tr('Request cancellation?'), action: tr('Send request'));
    if (reason == null) return;
    await _run(() => EngagementService.requestCancellation(widget.engagementId, reason));
  }

  Future<void> _adminCancel() async {
    final reason = await _askReason(title: tr('Cancel this engagement?'), action: tr('Cancel engagement'));
    if (reason == null) return;
    await _run(() => EngagementService.adminCancel(widget.engagementId, reason));
  }

  Future<void> _answer(bool agree) async {
    if (agree) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('Agree to cancel?')),
          content: Text(tr('The engagement ends for both of you. This cannot be undone.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Not now'))),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Agree to cancel'))),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _run(() => EngagementService.answerCancellation(widget.engagementId, agree: agree));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(title: Text(tr('Engagement'))),
      body: _loading
          ? const DLSkeletonPage()
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error!, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      OutlinedButton(onPressed: _load, child: Text(tr('Try again'))),
                    ]),
                  ),
                )
              : RefreshIndicator(onRefresh: _load, child: _content(theme)),
    );
  }

  Widget _content(ThemeData theme) {
    final e = _e!;
    final scheme = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final role = e['role'] as String? ?? 'customer';
    final actions = (e['actions'] as Map?)?.cast<String, dynamic>() ?? {};
    final criteria = ((e['criteria'] as List?) ?? []).cast<Map<String, dynamic>>();
    final timeline = ((e['timeline'] as List?) ?? []).cast<Map<String, dynamic>>();
    final other = role == 'programmer' ? e['customerName'] : e['programmerName'];
    final heading = role == 'admin' ? '${e['customerName']} and ${e['programmerName']}' : trf('Working with {name}', {'name': other});
    final amount = (e['agreedAmount'] as num?)?.toDouble();
    final revisionsUsed = e['revisionsUsed'] as int? ?? 0;
    final maxRevisions = e['maxRevisions'] as int? ?? 2;

    final summary = DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DLAcceptedProgress(accepted: e['criteriaAccepted'] as int? ?? 0, total: e['criteriaTotal'] as int? ?? 0),
          const SizedBox(height: DevLinkTokens.spaceLg),
          DLSummaryRow(tr('Agreed amount'), formatBudget(amount, amount)),
          const DLDashedDivider(),
          DLSummaryRow(tr('Deadline'), formatWhen(e['deadlineAt'] as String?, withTime: false)),
          const DLDashedDivider(),
          DLSummaryRow(tr('Revision rounds'), trf('{a} of {b} used', {'a': revisionsUsed, 'b': maxRevisions})),
          if (e['criteriaMet'] != null) ...[
            const DLDashedDivider(),
            DLSummaryRow(tr('Result'), criteriaMetLabel(e['criteriaMet'] as int, e['criteriaTotal'] as int? ?? 0),
                count: e['criteriaMet'] as int, format: (n) => criteriaMetLabel(n, e['criteriaTotal'] as int? ?? 0)),
          ],
          const SizedBox(height: DevLinkTokens.spaceLg),
          if (actions['canDeliver'] == true)
            FilledButton(
              onPressed: _busy ? null : () => _open(DeliveryFormPage(engagement: e)),
              child: Text(revisionsUsed > 0 ? tr('Submit revised delivery') : tr('Submit delivery')),
            ),
          if (actions['canReview'] == true)
            FilledButton(
              onPressed: _busy ? null : () => _open(ReviewDeliveryPage(engagement: e)),
              child: Text(tr('Review delivery')),
            ),
          if (actions['canRequestCancellation'] == true) ...[
            const SizedBox(height: DevLinkTokens.spaceSm),
            OutlinedButton(onPressed: _busy ? null : _requestCancellation, child: Text(tr('Request cancellation'))),
          ],
          if (actions['canAdminCancel'] == true) OutlinedButton(onPressed: _busy ? null : _adminCancel, child: Text(tr('Cancel as admin'))),
          const SizedBox(height: DevLinkTokens.spaceLg),
          const DLPaymentNotice(),
        ],
      ),
    );

    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_cancellationBanner(theme, e, actions) case final banner?) ...[banner, const SizedBox(height: DevLinkTokens.spaceXl)],
        if (role == 'admin' && revisionsUsed >= maxRevisions && (e['status'] == EngagementStatus.active || e['status'] == EngagementStatus.delivered))
          DLAiPanel(
            title: tr('AI mediation brief'),
            description: tr('Both revision rounds are used. The AI summarises each side neutrally and suggests ways forward. It decides nothing and changes nothing.'),
            buttonLabel: tr('Prepare a brief'),
            unavailableHint: tr('Read the deliveries, notes and messages below to mediate as usual.'),
            ask: () => AiApi.mediationBrief(widget.engagementId),
            onAnswer: (_) {},
            summary: (s) => DLAiMediationBrief(brief: s),
          ),
        Text((e['scopeVersion'] as int? ?? 1) > 1 ? trf('Requirements (version {n})', {'n': e['scopeVersion']}) : tr('Requirements'),
            style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceMd),
        DLCard(
          child: Column(children: [
            for (var i = 0; i < criteria.length; i++) ...[
              if (i > 0) const DLDashedDivider(),
              KeyedSubtree(key: ValueKey('criterion-${criteria[i]['id']}'), child: _criterion(theme, criteria[i])),
            ],
          ]),
        ),
        const SizedBox(height: DevLinkTokens.spaceXl),
        Text(tr('Scope changes'), style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceMd),
        // Keyed on the engagement's state so it reloads after a delivery, review or cancellation.
        DLScopeChanges(
          key: ValueKey('${e['status']}-${e['scopeVersion']}-${timeline.length}'),
          engagementId: widget.engagementId,
          criteria: criteria,
          onChanged: _load,
        ),
        if (role == 'admin') ...[
          const SizedBox(height: DevLinkTokens.spaceXl),
          Text(tr('Resolve'), style: theme.textTheme.titleMedium),
          const SizedBox(height: DevLinkTokens.spaceMd),
          DLAdminCase(key: ValueKey('case-${e['status']}'), engagementId: widget.engagementId, onChanged: _load),
        ],
        if (role != 'admin') ...[
          const SizedBox(height: DevLinkTokens.spaceXl),
          Text(tr('Messages'), style: theme.textTheme.titleMedium),
          const SizedBox(height: DevLinkTokens.spaceMd),
          DLMessageThread(engagementId: widget.engagementId, otherName: '$other'),
        ],
        if ((e['portfolio'] as Map?)?.cast<String, dynamic>() case final portfolio?) ...[
          const SizedBox(height: DevLinkTokens.spaceXl),
          if (portfolio['role'] == 'customer')
            DLCustomerPortfolioChoice(
              key: ValueKey('portfolio-customer-${portfolio['hiddenByCustomer']}'),
              engagementId: widget.engagementId,
              state: portfolio,
              onChanged: _load,
            )
          else
            DLPortfolioToggle(
              key: ValueKey('portfolio-${portfolio['listed']}-${portfolio['hiddenByCustomer']}'),
              engagementId: widget.engagementId,
              state: portfolio,
              onChanged: _load,
            ),
        ],
        if ((e['reviews'] as Map?)?.cast<String, dynamic>() case final reviews?) ...[
          const SizedBox(height: DevLinkTokens.spaceXl),
          Text(tr('Reviews'), style: theme.textTheme.titleMedium),
          const SizedBox(height: DevLinkTokens.spaceMd),
          DLEngagementReviews(
            engagementId: widget.engagementId,
            reviews: reviews,
            role: role,
            otherName: '$other',
            onChanged: _load,
          ),
        ],
        const SizedBox(height: DevLinkTokens.spaceXl),
        Text(tr('Timeline'), style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceMd),
        DLCard(child: DLTimeline(events: timeline)),
      ],
    );

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: DLPageFrame(
          child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.spaceXl),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e['projectTitle'] ?? '', textDirection: contentDirection(e['projectTitle'] ?? ''), style: theme.textTheme.bodyMedium?.copyWith(color: scheme.primary)),
                      const SizedBox(height: DevLinkTokens.spaceSm),
                      Wrap(
                        spacing: DevLinkTokens.spaceMd,
                        runSpacing: DevLinkTokens.spaceSm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(heading, style: width < 720 ? theme.textTheme.headlineSmall : theme.textTheme.displaySmall),
                          engagementStatusChip(e['status'] as String?, role: role, revisionsUsed: revisionsUsed),
                        ],
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXs),
                      Text(trf('Started {date}', {'date': formatWhen(e['createdAt'] as String?)}),
                          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      if (wide)
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: main),
                          const SizedBox(width: DevLinkTokens.space2xl),
                          SizedBox(width: 340, child: summary),
                        ])
                      else ...[
                        summary,
                        const SizedBox(height: DevLinkTokens.spaceXl),
                        main,
                      ],
                    ],
                  ),
                ),
              ))),
    );
  }

  Widget? _cancellationBanner(ThemeData theme, Map<String, dynamic> e, Map<String, dynamic> actions) {
    final c = (e['cancellation'] as Map?)?.cast<String, dynamic>();
    if (c == null || e['status'] == EngagementStatus.completed) return null;
    final scheme = theme.colorScheme;
    final cancelled = e['status'] == EngagementStatus.cancelled;
    final text = cancelled
        ? 'Cancelled${(c['reason'] as String?)?.isNotEmpty == true ? ': ${c['reason']}' : '.'}'
        : trf('{name} asked to cancel: {reason}', {'name': c['requestedByName'], 'reason': c['reason']});
    return DLCard(
      borderColor: scheme.error,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.info_outline_rounded, color: scheme.error),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
          ]),
          if (actions['canAnswerCancellation'] == true) ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            Wrap(spacing: DevLinkTokens.spaceMd, runSpacing: DevLinkTokens.spaceSm, children: [
              FilledButton(onPressed: _busy ? null : () => _answer(true), child: Text(tr('Agree to cancel'))),
              OutlinedButton(onPressed: _busy ? null : () => _answer(false), child: Text(tr('Decline and keep working'))),
            ]),
          ] else if (!cancelled) ...[
            const SizedBox(height: DevLinkTokens.spaceSm),
            Text(tr('Waiting for the other party to answer.'), style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }

  // A requirement that has just been accepted (seen on the reload after a review) pops once, with a ring.
  Widget _status(Map<String, dynamic> c) => DLBump(
        value: c['status'],
        when: (_, now) => now == CriterionStatus.accepted,
        ring: true,
        child: criterionStatusChip(c['status'] as String?, waived: c['waived'] == true),
      );

  Widget _criterion(ThemeData theme, Map<String, dynamic> c) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final scheme = theme.colorScheme;
    final claim = c['claim'] as String?;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DLNumberChip(c['order'] as int? ?? 0),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c['text'] ?? '', textDirection: contentDirection(c['text'] ?? ''), style: theme.textTheme.bodyLarge),
                if (narrow) ...[
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  _status(c),
                ],
                if (claim != null) ...[
                  const SizedBox(height: DevLinkTokens.spaceXs),
                  Text('${claim == 'Met' ? tr('Marked met') : tr('Marked not met')} · ${c['evidence'] ?? ''}',
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ],
                if ((c['reviewNote'] as String?)?.isNotEmpty == true) ...[
                  const SizedBox(height: DevLinkTokens.spaceXs),
                  Text(trf('Customer: {note}', {'note': c['reviewNote']}), style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          if (!narrow) ...[
            const SizedBox(width: DevLinkTokens.spaceMd),
            _status(c),
          ],
        ],
      ),
    );
  }
}
