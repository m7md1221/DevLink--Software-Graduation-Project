import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../widgets/dl/dl_components.dart';

import '../../services/engagement_service.dart' show ratingLabel;
import '../../services/post_service.dart';
import '../../services/project_service.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/points_widgets.dart';
import '../../widgets/dl/track_record_widgets.dart';

/// One application with every requirement and its answer. The owner may accept it from here.
class ApplicationDetailsPage extends StatefulWidget {
  final int projectId;
  final int applicationId;
  final int currentUserId;
  final bool projectClosed;

  const ApplicationDetailsPage({
    super.key,
    required this.projectId,
    required this.applicationId,
    required this.currentUserId,
    this.projectClosed = false,
  });

  @override
  State<ApplicationDetailsPage> createState() => _ApplicationDetailsPageState();
}

class _ApplicationDetailsPageState extends State<ApplicationDetailsPage> {
  Map<String, dynamic>? _app;
  String? _error;
  bool _loading = true;
  bool _accepting = false;
  bool _changed = false;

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
    final result = await ProjectService.application(widget.projectId, widget.applicationId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result.ok) {
        _app = result.body;
      } else {
        _error = result.statusCode == 403 || result.statusCode == 404
            ? tr("This application isn't available to you.")
            : tr("We couldn't load this application. Check your connection and try again.");
      }
    });
  }

  Future<void> _accept() async {
    final name = _app?['programmerName'] ?? 'this programmer';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(trf('Accept {name}?', {'name': name})),
        content: Text(tr('The project is assigned to this programmer and closes to new applications.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Keep looking'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Accept'))),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _accepting = true);
    final result =
        await PostService.acceptApplication(postId: widget.projectId, applicationId: widget.applicationId, requesterId: widget.currentUserId);
    if (!mounted) return;
    setState(() => _accepting = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(result['message'] ?? ''))));
    if (result['success'] == true) {
      _changed = true;
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(title: Text(tr('Application'))),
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
                : _content(theme),
      ),
    );
  }

  Widget _content(ThemeData theme) {
    final a = _app!;
    final scheme = theme.colorScheme;
    final isMine = a['isMine'] == true;
    final status = a['status'] as String? ?? 'Pending';
    final canAccept = !isMine && status == 'Pending' && !widget.projectClosed;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final answers = ((a['answers'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .map((x) => DLAnswer(order: x['order'] as int, text: x['text'] ?? '', response: x['response'], note: x['note']))
        .toList();

    final statusChip = switch (status) {
      'Accepted' => DLStatusChip(label: tr('Accepted'), icon: Icons.check_rounded, kind: DLChipKind.success),
      'Rejected' => DLStatusChip(label: tr('Not selected'), icon: Icons.close_rounded, kind: DLChipKind.neutral),
      _ => DLStatusChip(label: tr('Submitted'), icon: Icons.schedule_rounded, kind: DLChipKind.info),
    };

    final summary = Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DLSummaryRow(tr('Amount'), formatBudget((a['amount'] as num?)?.toDouble(), (a['amount'] as num?)?.toDouble())),
          const DLDashedDivider(),
          DLSummaryRow(tr('Duration'), formatDeadline(a['durationDays'] as int?)),
          const DLDashedDivider(),
          DLSummaryRow(tr('Requirements'), coverageLabel(a['coverage'] as Map<String, dynamic>?)),
          const DLDashedDivider(),
          DLSummaryRow(tr('Rating'), ratingLabel(a['rating'] as num?, a['ratingCount'] as int? ?? 0)),
          const DLDashedDivider(),
          DLSummaryRow(tr('Track record'), trackRecordLabel((a['trackRecord'] as Map?)?.cast<String, dynamic>())),
          const DLDashedDivider(),
          DLSummaryRow(tr('Level'), pointsLabel((a['points'] as Map?)?.cast<String, dynamic>())),
          const SizedBox(height: DevLinkTokens.spaceLg),
          if (canAccept)
            FilledButton(
              onPressed: _accepting ? null : _accept,
              child: _accepting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(tr('Accept this application')),
            ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          const DLPaymentNotice(),
        ],
      ),
    );

    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Answers to the requirements'), style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceMd),
        DLAnswerList(answers: answers),
        const SizedBox(height: DevLinkTokens.spaceXl),
        Text(tr('Approach'), style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(a['approach'] ?? '', style: theme.textTheme.bodyLarge),
        if ((a['framework'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: DevLinkTokens.spaceLg),
          Text(trf('Framework: {name}', {'name': a['framework']}), style: theme.textTheme.bodyMedium),
        ],
      ],
    );

    return SingleChildScrollView(
      child: DLPageFrame(
          child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.spaceXl),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a['projectTitle'] ?? '', textDirection: contentDirection(a['projectTitle'] ?? ''), style: theme.textTheme.bodyMedium?.copyWith(color: scheme.primary)),
                      const SizedBox(height: DevLinkTokens.spaceSm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: DevLinkTokens.spaceMd,
                              runSpacing: DevLinkTokens.spaceSm,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(isMine ? tr('Your application') : (a['programmerName'] ?? tr('Programmer')),
                                    style: (width < 720 ? theme.textTheme.headlineSmall : theme.textTheme.displaySmall)),
                                // Shown only when the server says the programmer is verified.
                                if (a['isVerified'] == true)
                                  DLStatusChip(label: tr('Verified'), icon: Icons.verified_outlined, kind: DLChipKind.info),
                              ],
                            ),
                          ),
                          statusChip,
                        ],
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      if (wide)
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: main),
                          const SizedBox(width: DevLinkTokens.space2xl),
                          SizedBox(width: 320, child: summary),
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
}
