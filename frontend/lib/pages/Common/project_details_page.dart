import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../widgets/dl/dl_components.dart';

import '../../data/project_domains.dart';
import '../../services/media_url.dart';
import '../../services/project_service.dart';
import '../../services/server_time.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../Customer/compare_applicants_page.dart';
import '../Customer/new_project_page.dart';
import '../Programmer/project_apply_page.dart';
import 'application_details_page.dart';
import 'engagement_page.dart';
import '../../widgets/dl/dl_brand.dart';

/// A customer project with its numbered acceptance criteria.
class ProjectDetailsPage extends StatefulWidget {
  final int projectId;
  final int currentUserId;
  final String currentUserType;

  const ProjectDetailsPage({super.key, required this.projectId, required this.currentUserId, required this.currentUserType});

  @override
  State<ProjectDetailsPage> createState() => _ProjectDetailsPageState();
}

class _ProjectDetailsPageState extends State<ProjectDetailsPage> {
  Map<String, dynamic>? _project;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ProjectService.get(widget.projectId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result.ok) {
        _project = result.body;
      } else {
        _error = result.statusCode == 404
            ? tr("This project isn't available. It may be under review or removed.")
            : tr("We couldn't load this project. Check your connection and try again.");
      }
    });
  }

  List<String> get _criteria => ((_project?['criteria'] as List?) ?? []).map((c) => (c as Map)['text'] as String? ?? '').toList();

  ProjectDraft _asDraft() {
    final p = _project!;
    return ProjectDraft(
      title: p['title'] ?? '',
      problemStatement: p['problemStatement'] ?? '',
      targetUsers: p['targetUsers'] ?? '',
      budgetMin: (p['budgetMin'] as num?)?.toDouble(),
      budgetMax: (p['budgetMax'] as num?)?.toDouble(),
      deadlineDays: p['deadlineDays'] as int?,
      criteria: _criteria,
      domain: p['domain'] as String?,
    );
  }

  Future<void> _primaryAction() async {
    final p = _project!;
    final isMine = p['isMine'] == true;
    final status = p['status'] as String? ?? '';
    if (p['engagementId'] is int) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => EngagementPage(engagementId: p['engagementId'] as int)));
      if (mounted) _load();
    } else if (isMine && (status == 'Pending' || status == 'Rejected')) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NewProjectPage(userId: widget.currentUserId, projectId: widget.projectId, initial: _asDraft()),
        ),
      );
      if (mounted) _load();
    } else if (isMine) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CompareApplicantsPage(
            projectId: widget.projectId,
            projectTitle: p['title'] ?? '',
            currentUserId: widget.currentUserId,
            projectClosed: p['isClosed'] == true,
          ),
        ),
      );
      if (mounted) _load();
    } else if (p['myApplicationId'] is int) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ApplicationDetailsPage(
            projectId: widget.projectId,
            applicationId: p['myApplicationId'] as int,
            currentUserId: widget.currentUserId,
          ),
        ),
      );
    } else {
      final applied = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ProjectApplyPage(projectId: widget.projectId, project: p)),
      );
      if (applied == true && mounted) _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(title: Text(tr('Project'))),
      body: _loading
          ? const DLSkeletonPage()
          : _error != null
              ? _errorState(theme)
              : _content(theme),
    );
  }

  Widget _errorState(ThemeData theme) => Center(
        child: Padding(
          padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
              const SizedBox(height: DevLinkTokens.spaceLg),
              OutlinedButton(onPressed: _load, child: Text(tr('Try again'))),
            ],
          ),
        ),
      );

  Widget _content(ThemeData theme) {
    final p = _project!;
    final scheme = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final gutter = width < 720 ? 16.0 : (wide ? 32.0 : 24.0);
    final status = p['status'] as String? ?? 'Pending';
    final isClosed = p['isClosed'] == true;
    final reason = p['rejectionReason'] as String?;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Projects'), style: theme.textTheme.bodyMedium?.copyWith(color: scheme.primary)),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(p['title'] ?? '', textDirection: contentDirection(p['title'] ?? ''),
                  style: (width < 720 ? theme.textTheme.headlineSmall : theme.textTheme.displaySmall)?.copyWith(color: scheme.onSurface)),
            ),
            const SizedBox(width: DevLinkTokens.spaceMd),
            DLStatusChip.forPostStatus(isClosed ? 'Closed' : status),
          ],
        ),
        if (domainById(p['domain'] as String?) != null) ...[
          const SizedBox(height: DevLinkTokens.spaceSm),
          DomainBadge(p['domain'] as String?),
        ],
        if (parseServerTime(p['createdAt'] as String?) case final posted?) ...[
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(trf('Posted {when}', {'when': _formatLocal(posted)}), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        ],
        if (status == 'Rejected' && reason != null) ...[
          const SizedBox(height: DevLinkTokens.spaceLg),
          _reviewerNote(theme, reason),
        ],
      ],
    );

    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section(theme, tr('The problem'), p['problemStatement']),
        if ((p['targetUsers'] as String?)?.isNotEmpty == true) _section(theme, tr('Who will use it'), p['targetUsers']),
        Text(tr('Acceptance criteria'), style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(tr('Each application answers every one. Delivery is checked against the same list.'),
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceMd),
        DLCriteriaList(criteria: _criteria),
      ],
    );

    final side = _summaryCard(theme);

    return SingleChildScrollView(
      child: DLPageFrame(
          child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter, vertical: DevLinkTokens.spaceXl),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      header,
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: main),
                            const SizedBox(width: DevLinkTokens.space2xl),
                            SizedBox(width: 320, child: side),
                          ],
                        )
                      else ...[
                        side,
                        const SizedBox(height: DevLinkTokens.spaceXl),
                        main,
                      ],
                    ],
                  ),
                ),
              ))),
    );
  }

  static String _formatLocal(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return ltr('${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)}');
  }

  Widget _section(ThemeData theme, String title, String? body) => Padding(
        padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceXl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: DevLinkTokens.spaceSm),
            // People write in either language; the text keeps its own direction so punctuation stays at its end.
            Text(body ?? '', textDirection: contentDirection(body ?? ''), style: theme.textTheme.bodyLarge),
          ],
        ),
      );

  Widget _reviewerNote(ThemeData theme, String reason) {
    final dl = theme.extension<DevLinkColors>() ?? DevLinkColors.light;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
      decoration: BoxDecoration(
        color: dl.warningC,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
        border: BorderDirectional(start: BorderSide(color: dl.warning, width: 4)),
      ),
      child: Text(trf('Reviewer note: {note}', {'note': reason}), style: theme.textTheme.bodyMedium?.copyWith(color: dl.onWarningC)),
    );
  }

  Widget _summaryCard(ThemeData theme) {
    final p = _project!;
    final scheme = theme.colorScheme;
    final isMine = p['isMine'] == true;
    final status = p['status'] as String? ?? '';
    final isClosed = p['isClosed'] == true;
    final isProgrammer = widget.currentUserType == 'Programmer';
    final avatar = MediaUrl.resolve(p['avatarUrl'] as String?);
    final name = (p['authorName'] as String?) ?? tr('Customer');

    String? action;
    String? reason;
    if (p['engagementId'] is int) {
      action = 'Open engagement';
    } else if (isMine) {
      action = status == 'Pending' || status == 'Rejected' ? 'Edit project' : 'Compare applicants';
    } else if (isProgrammer) {
      if (p['myApplicationId'] is int) {
        action = 'View my application';
      } else if (isClosed) {
        reason = tr('This project has already been assigned.');
      } else {
        action = 'Apply with your plan';
      }
    }

    final rows = [
      DLSummaryRow(tr('Budget'), formatBudget((p['budgetMin'] as num?)?.toDouble(), (p['budgetMax'] as num?)?.toDouble())),
      DLSummaryRow(tr('Deadline'), formatDeadline(p['deadlineDays'] as int?)),
      DLSummaryRow(tr('Requirements'), '${p['criteriaCount'] ?? 0}'),
      DLSummaryRow(tr('Applicants'), '${p['applicationsCount'] ?? 0}'),
    ];

    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[rows[i], const DLDashedDivider()],
          const SizedBox(height: DevLinkTokens.spaceLg),
          if (action != null)
            FilledButton(onPressed: _primaryAction, child: Text(tr(action)))
          else if (reason != null)
            Text(reason, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: scheme.primaryContainer,
                foregroundImage: avatar.isEmpty ? null : NetworkImage(avatar),
                child:
                    Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: theme.textTheme.labelLarge?.copyWith(color: scheme.onPrimaryContainer)),
              ),
              const SizedBox(width: DevLinkTokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.titleMedium),
                    Text(isMine ? tr('Your project') : tr('Customer'), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          const DLPaymentNotice(),
        ],
      ),
    );
  }
}
