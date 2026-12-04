import 'package:flutter/material.dart';

import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import 'dl_widgets.dart';
import 'engagement_widgets.dart';

int _n(Map<String, dynamic>? r, String key) => (r?[key] as num?)?.toInt() ?? 0;

/// One line for summary rows, e.g. "3 done · 2 first round · 3/3 on time"; [compact] for table cells.
String trackRecordLabel(Map<String, dynamic>? record, {bool compact = false}) {
  final completed = _n(record, 'completed');
  if (completed == 0) return compact ? 'New' : 'New on DevLink';
  final outOf = _n(record, 'onTimeOutOf');
  final parts = ['$completed done', '${_n(record, 'firstRound')} first round'];
  if (outOf > 0 && !compact) parts.add('${_n(record, 'onTime')}/$outOf on time');
  return parts.join(' · ');
}

/// A programmer's track record as plain counts from completed DevLink projects (no score).
class DLTrackRecord extends StatelessWidget {
  final Map<String, dynamic>? record;

  const DLTrackRecord({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final completed = _n(record, 'completed');
    final outOf = _n(record, 'onTimeOutOf');
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    return DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Track record', style: context.tt.titleMedium),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text('Counted from completed DevLink projects only.', style: muted),
          const SizedBox(height: DevLinkTokens.spaceSm),
          if (completed == 0)
            Text('New on DevLink: no completed projects yet.', style: context.tt.bodyMedium)
          else ...[
            DLSummaryRow('Completed projects', '$completed'),
            const DLDashedDivider(),
            DLSummaryRow('Accepted in the first round', '${_n(record, 'firstRound')} of $completed'),
            const DLDashedDivider(),
            DLSummaryRow('Delivered on time', outOf == 0 ? 'No deadlines yet' : '${_n(record, 'onTime')} of $outOf'),
            const DLDashedDivider(),
            DLSummaryRow('Requirements accepted', '${_n(record, 'requirementsAccepted')}'),
          ],
        ],
      ),
    );
  }
}
