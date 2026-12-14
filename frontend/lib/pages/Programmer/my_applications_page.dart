import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../widgets/motion/dl_motion.dart';

import '../../services/project_service.dart';
import '../../services/server_time.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../Common/application_details_page.dart';
import '../Common/engagement_page.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_brand.dart';

/// The programmer's applications to customer projects, with their answers one tap away.
class MyApplicationsPage extends StatefulWidget {
  final int userId;

  const MyApplicationsPage({super.key, required this.userId});

  @override
  State<MyApplicationsPage> createState() => _MyApplicationsPageState();
}

class _MyApplicationsPageState extends State<MyApplicationsPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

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
    final result = await ProjectService.myApplications();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result.ok) {
        _rows = ((result.body['applications'] as List?) ?? []).cast<Map<String, dynamic>>();
      } else {
        _error = tr("We couldn't load your applications. Check your connection and try again.");
      }
    });
  }

  static DLStatusChip _chip(Map<String, dynamic> r) {
    if (r['status'] == 'Accepted') return DLStatusChip(label: tr('Accepted'), icon: Icons.check_rounded, kind: DLChipKind.success);
    if (r['status'] == 'Rejected' || r['isClosed'] == true) {
      return DLStatusChip(label: tr('Not selected'), icon: Icons.close_rounded, kind: DLChipKind.neutral);
    }
    return DLStatusChip(label: tr('Submitted'), icon: Icons.schedule_rounded, kind: DLChipKind.info);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(), // The page header below carries the title.
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            DLPageHeader(title: tr('My applications'), subtitle: tr('Projects you applied to, with your answer to each requirement.')),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.spaceXl),
              child: Column(children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: _loading
                        ? const DLSkeletonList(rows: 3)
                        : _error != null
                            ? DLErrorState(message: _error!, onRetry: _load)
                            : _rows.isEmpty
                                ? DLEmptyState(
                                    icon: Icons.assignment_outlined,
                                    title: tr('No applications yet'),
                                    message: tr('Projects you apply to appear here with your answers.'),
                                  )
                                : DLEntranceScope(child: Builder(builder: (context) => Container(
                                    decoration: BoxDecoration(
                                      color: scheme.surfaceContainerLowest,
                                      border: Border.all(color: scheme.outlineVariant),
                                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                    ),
                                    child: Column(
                                      children: [
                                        for (var i = 0; i < _rows.length; i++) ...[
                                          if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                                          dlListItem(context, i, _row(theme, _rows[i])),
                                        ],
                                      ],
                                    ),
                                  ))),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(ThemeData theme, Map<String, dynamic> r) {
    final scheme = theme.colorScheme;
    final submitted = parseServerTime(r['submittedAt'] as String?);
    String two(int v) => v.toString().padLeft(2, '0');
    final when = submitted == null ? '' : trf('Sent {date}', {'date': '${two(submitted.day)}/${two(submitted.month)}/${submitted.year}'});
    final amount = (r['amount'] as num?)?.toDouble();

    return InkWell(
      // An accepted application opens its engagement; the answers stay one tap away from there.
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => r['engagementId'] is int
              ? EngagementPage(engagementId: r['engagementId'] as int)
              : ApplicationDetailsPage(
                  projectId: r['projectId'] as int,
                  applicationId: r['applicationId'] as int,
                  currentUserId: widget.userId,
                ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r['projectTitle'] ?? '', textDirection: contentDirection(r['projectTitle'] ?? ''), style: theme.textTheme.titleMedium),
                  const SizedBox(height: DevLinkTokens.spaceXs),
                  Text(
                      '${coverageLabel(r['coverage'] as Map<String, dynamic>?)} · ${formatBudget(amount, amount)} · ${formatDeadline(r['durationDays'] as int?)}',
                      style: theme.textTheme.bodyMedium),
                  if (when.isNotEmpty) Text(when, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  _chip(r),
                ],
              ),
            ),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
