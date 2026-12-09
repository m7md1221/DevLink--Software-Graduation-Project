import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../services/engagement_service.dart';
import '../../services/project_service.dart' show ProjectResponse;
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/engagement_widgets.dart';
import '../Common/engagement_page.dart';

/// Open engagements an admin may need to mediate: both revision rounds used, or a cancellation request.
class AdminEngagementsPage extends StatefulWidget {
  final Future<ProjectResponse> Function() load;
  final void Function(BuildContext context, int engagementId)? onOpen;

  const AdminEngagementsPage({super.key, this.load = EngagementService.needingHelp, this.onOpen});

  @override
  State<AdminEngagementsPage> createState() => _AdminEngagementsPageState();
}

class _AdminEngagementsPageState extends State<AdminEngagementsPage> {
  late Future<ProjectResponse> _future = widget.load();

  void _reload() => setState(() => _future = widget.load());

  Future<void> _open(int id) async {
    if (widget.onOpen != null) return widget.onOpen!(context, id);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EngagementPage(engagementId: id)));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Engagements that need help'))),
      body: FutureBuilder<ProjectResponse>(
        future: _future,
        builder: (context, snapshot) {
          final Widget body;
          if (snapshot.connectionState != ConnectionState.done) {
            body = const DLSkeletonList(rows: 3);
          } else if (!(snapshot.data?.ok ?? false)) {
            body = DLErrorState(message: tr("We couldn't load the engagements. Try again."), onRetry: _reload);
          } else {
            final rows = ((snapshot.data!.body['engagements'] as List?) ?? const []).cast<Map<String, dynamic>>();
            body = rows.isEmpty
                ? DLEmptyState(
                    icon: Icons.handshake_outlined,
                    title: tr('Nothing needs you right now'),
                    message: tr('Engagements show here when both revision rounds are used or someone asks to cancel.'),
                  )
                : Column(children: [
                    for (final e in rows) ...[
                      _EngagementRow(e: e, onTap: () => _open(e['id'] as int)),
                      const SizedBox(height: DevLinkTokens.spaceMd),
                    ],
                  ]);
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(
                    tr('Open engagements where both revision rounds are used or a cancellation is requested. Open one to read it and prepare a mediation brief.'),
                    style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceLg),
                  body,
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EngagementRow extends StatelessWidget {
  final Map<String, dynamic> e;
  final VoidCallback onTap;

  const _EngagementRow({required this.e, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final title = e['projectTitle'] as String? ?? '';
    final reasons = [
      if ((e['revisionsUsed'] as int? ?? 0) >= (e['maxRevisions'] as int? ?? 2)) tr('Both revision rounds used'),
      if (e['cancellationPending'] == true) tr('Cancellation requested'),
    ];
    // One button for screen readers: title, parties and reasons read together.
    return DLCard(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: context.tt.titleMedium, textDirection: contentDirection(title)),
                  const SizedBox(height: DevLinkTokens.spaceXs),
                  Text(trf('{customer} and {programmer}', {'customer': e['customerName'], 'programmer': e['programmerName']}),
                      style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceXs, children: [
                    for (final r in reasons)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
                        decoration: BoxDecoration(
                          border: Border.all(color: context.cs.outline),
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
                        ),
                        child: Text(r, style: context.tt.labelMedium),
                      ),
                  ]),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ),
      ),
    );
  }
}
