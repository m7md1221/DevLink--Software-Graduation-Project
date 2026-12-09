import '../../l10n/language.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/engagement_service.dart';
import '../../services/realtime_service.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../../widgets/dl/engagement_widgets.dart';
import 'engagement_page.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_brand.dart';

/// The caller's engagements for either role: open ones first.
class ActiveWorkPage extends StatefulWidget {
  const ActiveWorkPage({super.key});

  @override
  State<ActiveWorkPage> createState() => _ActiveWorkPageState();
}

class _ActiveWorkPageState extends State<ActiveWorkPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;
  StreamSubscription<RealtimeEvent>? _live;

  @override
  void initState() {
    super.initState();
    _load();
    // New messages and status changes (which come with a notification) refresh the list.
    _live = Realtime.instance.events
        .where((e) => e.type == RealtimeEvent.unread || e.type == RealtimeEvent.notification)
        .listen((_) => _load());
    Realtime.instance.ensureStarted();
  }

  @override
  void dispose() {
    _live?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _rows.isEmpty;
      _error = null;
    });
    final result = await EngagementService.mine();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result.ok) {
        _rows = ((result.body['engagements'] as List?) ?? []).cast<Map<String, dynamic>>();
      } else {
        _error = tr("We couldn't load your work. Check your connection and try again.");
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget body;
    if (_loading) {
      body = const DLSkeletonList(rows: 3);
    } else if (_error != null) {
      body = DLErrorState(message: _error!, onRetry: _load);
    } else if (_rows.isEmpty) {
      body = DLEmptyState(
        icon: Icons.work_outline_rounded,
        title: tr('No work yet'),
        message: tr('When an application is accepted, the engagement appears here for both of you.'),
      );
    } else {
      body = Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
        child: Column(children: [
          for (var i = 0; i < _rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
            _row(theme, _rows[i]),
          ],
        ]),
      );
    }

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(), // The page header below carries the title.
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            DLPageHeader(title: tr('Active work'), subtitle: tr('Engagements you are part of. Open one to deliver, review or follow its timeline.')),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.spaceXl),
              child: Column(children: [Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: body))]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(ThemeData theme, Map<String, dynamic> r) {
    final scheme = theme.colorScheme;
    final total = r['criteriaTotal'] as int? ?? 0;
    final role = r['role'] as String? ?? 'customer';
    final detail = r['status'] == EngagementStatus.completed && r['criteriaMet'] != null
        ? criteriaMetLabel(r['criteriaMet'] as int, total)
        : acceptedLabel(r['criteriaAccepted'] as int? ?? 0, total);

    return InkWell(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => EngagementPage(engagementId: r['id'] as int)));
        if (mounted) _load();
      },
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
                  Text('${role == 'customer' ? tr('Programmer') : tr('Customer')}: ${isolated('${r['otherPartyName'] ?? ''}')} · $detail',
                      style: theme.textTheme.bodyMedium),
                  Text(trf('Due {date}', {'date': formatWhen(r['deadlineAt'] as String?, withTime: false)}),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  // Chips sit under the text so the title keeps the full width on every screen size.
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceXs, children: [
                    engagementStatusChip(r['status'] as String?, role: role, revisionsUsed: r['revisionsUsed'] as int? ?? 0),
                    if ((r['unreadMessages'] as int? ?? 0) > 0)
                      DLStatusChip(
                          label: r['unreadMessages'] == 1 ? '1 new message' : '${r['unreadMessages']} new messages',
                          icon: Icons.chat_bubble_outline_rounded,
                          kind: DLChipKind.info),
                    if (r['reviewPending'] == true)
                      DLStatusChip(label: tr('Leave a review'), icon: Icons.star_outline_rounded, kind: DLChipKind.info)
                    else if (r['needsMyAction'] == true)
                      DLStatusChip(label: tr('Your turn'), icon: Icons.priority_high_rounded, kind: DLChipKind.warning),
                  ]),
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
