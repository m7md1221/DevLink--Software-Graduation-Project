import '../../l10n/language.dart';
import 'package:flutter/material.dart';

import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import 'dl_widgets.dart';
import 'engagement_widgets.dart';

int _n(Map<String, dynamic>? r, String key) => (r?[key] as num?)?.toInt() ?? 0;

/// One line for summary rows, e.g. "3 done · 2 first round · 3/3 on time"; [compact] for table cells.
String trackRecordLabel(Map<String, dynamic>? record, {bool compact = false}) {
  final completed = _n(record, 'completed');
  if (completed == 0) return compact ? tr('New') : tr('New on DevLink');
  final outOf = _n(record, 'onTimeOutOf');
  final parts = [trf('{n} done', {'n': completed}), trf('{n} first round', {'n': _n(record, 'firstRound')})];
  if (outOf > 0 && !compact) parts.add(trf('{n} on time', {'n': '${_n(record, 'onTime')}/$outOf'}));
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
          Text(tr('Track record'), style: context.tt.titleMedium),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(tr('Counted from completed DevLink projects only.'), style: muted),
          const SizedBox(height: DevLinkTokens.spaceSm),
          if (completed == 0)
            Text(tr('New on DevLink: no completed projects yet.'), style: context.tt.bodyMedium)
          else ...[
            DLSummaryRow(tr('Completed projects'), '$completed'),
            const DLDashedDivider(),
            DLSummaryRow(tr('Accepted in the first round'), trf('{a} of {b}', {'a': _n(record, 'firstRound'), 'b': completed})),
            const DLDashedDivider(),
            DLSummaryRow(tr('Delivered on time'), outOf == 0 ? tr('No deadlines yet') : trf('{a} of {b}', {'a': _n(record, 'onTime'), 'b': outOf})),
            const DLDashedDivider(),
            DLSummaryRow(tr('Requirements accepted'), '${_n(record, 'requirementsAccepted')}'),
          ],
        ],
      ),
    );
  }
}
