import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../data/project_domains.dart';
import '../../l10n/language.dart';
import '../../services/engagement_service.dart';
import '../../services/project_service.dart' show ProjectResponse;
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import 'dl_widgets.dart';
import 'engagement_widgets.dart';

// Reporting on agreed amounts (P16). No money passes through DevLink; every figure here is what the parties agreed.

const paymentNote = 'DevLink does not process payments. Amounts are what the two parties agreed; they pay each other directly.';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "$1,200" or "$300.50"; a dash when there is no amount.
String formatMoney(num? value) {
  if (value == null) return '—';
  final v = value.toDouble();
  final cents = (v.abs() * 100).round();
  final whole = (cents ~/ 100).toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  final rest = cents % 100 == 0 ? '' : '.${(cents % 100).toString().padLeft(2, '0')}';
  return ltr('${v < 0 ? '-' : ''}\$$whole$rest');
}

/// Axis labels: "$800", "$1.2k", "$15k".
String compactMoney(num value) {
  final v = value.toDouble();
  if (v.abs() < 1000) return ltr('\$${v.round()}');
  final k = v / 1000;
  return ltr('\$${k == k.roundToDouble() || k.abs() >= 10 ? k.round() : k.toStringAsFixed(1)}k');
}

/// A round gridline step (1, 2, 2.5 or 5 times a power of ten) giving about four steps up to [max].
double niceStep(double max) {
  if (max <= 0) return 25;
  final raw = max / 4;
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final n = raw / mag;
  return mag * (n <= 1 ? 1 : n <= 2 ? 2 : n <= 2.5 ? 2.5 : n <= 5 ? 5 : 10);
}

/// "Mar 2026" from "2026-03".
String monthLabel(String? yyyyMm, {bool year = true}) {
  final parts = (yyyyMm ?? '').split('-');
  final m = parts.length == 2 ? int.tryParse(parts[1]) : null;
  if (m == null || m < 1 || m > 12) return yyyyMm ?? '';
  return year ? '${tr(_months[m - 1])} ${parts[0]}' : tr(_months[m - 1]);
}

num _num(Map? m, String key) => (m?[key] as num?) ?? 0;

/// The standing reminder that payments happen between the parties.
class DLPaymentNote extends StatelessWidget {
  const DLPaymentNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
      decoration: BoxDecoration(color: context.cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline_rounded, size: DevLinkTokens.iconSm, color: context.cs.onSurfaceVariant),
        const SizedBox(width: DevLinkTokens.spaceSm),
        Expanded(child: Text(tr(paymentNote), style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant))),
      ]),
    );
  }
}

/// A member's own agreed amounts, on their own profile only.
class DLMyTotals extends StatefulWidget {
  final Future<ProjectResponse> Function() load;
  const DLMyTotals({super.key, this.load = EngagementService.myTotals});

  @override
  State<DLMyTotals> createState() => _DLMyTotalsState();
}

class _DLMyTotalsState extends State<DLMyTotals> {
  late final Future<ProjectResponse> _future = widget.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProjectResponse>(
      future: _future,
      builder: (context, snap) {
        final body = snap.data?.ok == true ? snap.data!.body : null;
        if (body == null) return const SizedBox.shrink();
        final active = body['active'] as Map?, completed = body['completed'] as Map?;
        return DLCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.payments_outlined, color: context.cs.primary),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Expanded(child: Text(tr('Your agreed amounts'), style: context.tt.titleMedium)),
            ]),
            const SizedBox(height: DevLinkTokens.spaceSm),
            DLSummaryRow(trf('Active work ({n})', {'n': _num(active, 'count')}), formatMoney(_num(active, 'value'))),
            const DLDashedDivider(),
            DLSummaryRow(trf('Completed ({n})', {'n': _num(completed, 'count')}), formatMoney(_num(completed, 'value'))),
            const DLDashedDivider(),
            DLSummaryRow(tr('Average per completed engagement'), formatMoney(body['averageCompleted'] as num?)),
            const SizedBox(height: DevLinkTokens.spaceMd),
            const DLPaymentNote(),
          ]),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  final String label, value, detail;
  final IconData icon;
  const _Tile(this.label, this.value, this.detail, this.icon);

  @override
  Widget build(BuildContext context) {
    return DLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: context.cs.primary, size: DevLinkTokens.iconMd),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(value, style: context.tt.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: DevLinkTokens.space2xs),
        Text(label, style: context.tt.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(detail, style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

/// Platform figures for the admin statistics page: headline tiles, value by start month, and a domain table.
class DLFinanceOverview extends StatelessWidget {
  final Map<String, dynamic> data;
  const DLFinanceOverview({super.key, required this.data});

  String _count(num n) => n == 1 ? tr('1 engagement') : trf('{n} engagements', {'n': n});

  @override
  Widget build(BuildContext context) {
    final active = data['active'] as Map?, completed = data['completed'] as Map?, cancelled = data['cancelled'] as Map?;
    final missing = _num(data, 'withoutAmount');
    final tiles = [
      _Tile(tr('Agreed in active work'), formatMoney(_num(active, 'value')), _count(_num(active, 'count')), Icons.work_outline_rounded),
      _Tile(tr('Agreed in completed work'), formatMoney(_num(completed, 'value')), _count(_num(completed, 'count')), Icons.task_alt_rounded),
      _Tile(tr('Average agreed amount'), formatMoney(data['averageAgreed'] as num?), trf('Completed: {amount}', {'amount': formatMoney(data['averageCompleted'] as num?)}),
          Icons.functions_rounded),
      _Tile(tr('Cancelled'), formatMoney(_num(cancelled, 'value')), _count(_num(cancelled, 'count')), Icons.block_rounded),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr('Agreed amounts'), style: context.tt.titleLarge),
      const SizedBox(height: DevLinkTokens.spaceSm),
      const DLPaymentNote(),
      if (missing > 0) ...[
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(missing == 1 ? tr('1 engagement has no agreed amount and is counted without one.') : trf('{n} engagements have no agreed amount and are counted without one.', {'n': missing}),
            style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
      ],
      const SizedBox(height: DevLinkTokens.spaceMd),
      LayoutBuilder(builder: (context, c) {
        final perRow = c.maxWidth > 800 ? 4 : 2;
        final w = (c.maxWidth - DevLinkTokens.spaceMd * (perRow - 1)) / perRow;
        return Wrap(
          spacing: DevLinkTokens.spaceMd,
          runSpacing: DevLinkTokens.spaceMd,
          children: [for (final t in tiles) SizedBox(width: w, child: t)],
        );
      }),
      const SizedBox(height: DevLinkTokens.spaceLg),
      DLMonthlyValueChart(months: ((data['byMonth'] as List?) ?? const []).cast<Map>()),
      const SizedBox(height: DevLinkTokens.spaceLg),
      _DomainTable(rows: ((data['byDomain'] as List?) ?? const []).cast<Map>()),
    ]);
  }
}

/// One series: the agreed value of engagements started each month (cancelled left out). Hover for the figures;
/// "Show as table" gives the same numbers as text.
class DLMonthlyValueChart extends StatefulWidget {
  final List<Map> months;
  const DLMonthlyValueChart({super.key, required this.months});

  @override
  State<DLMonthlyValueChart> createState() => _DLMonthlyValueChartState();
}

class _DLMonthlyValueChartState extends State<DLMonthlyValueChart> {
  bool _table = false;

  @override
  Widget build(BuildContext context) {
    final months = widget.months;
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    final maxValue = months.fold<double>(0, (m, x) => _num(x, 'value').toDouble() > m ? _num(x, 'value').toDouble() : m);
    final step = niceStep(maxValue);
    final top = maxValue <= 0 ? step * 4 : step * (maxValue / step).ceil();

    return DLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Agreed value by start month'), style: context.tt.titleMedium),
              Text(tr('Last 12 months. Cancelled engagements are left out.'), style: muted),
            ]),
          ),
          TextButton(onPressed: () => setState(() => _table = !_table), child: Text(_table ? tr('Show as chart') : tr('Show as table'))),
        ]),
        const SizedBox(height: DevLinkTokens.spaceMd),
        if (_table)
          Table(
            columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(), 2: FlexColumnWidth(2)},
            children: [
              TableRow(children: [
                Text(tr('Month'), style: context.tt.labelMedium),
                Text(tr('Started'), style: context.tt.labelMedium),
                Text(tr('Agreed value'), style: context.tt.labelMedium, textAlign: TextAlign.end),
              ]),
              for (final m in months)
                TableRow(children: [
                  Padding(padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.space2xs), child: Text(monthLabel(m['month'] as String?))),
                  Text('${_num(m, 'started')}'),
                  Text(formatMoney(_num(m, 'value')), textAlign: TextAlign.end),
                ]),
            ],
          )
        else
          AspectRatio(
            aspectRatio: 3,
            child: BarChart(
              BarChartData(
                maxY: top,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (_) => FlLine(color: context.cs.outlineVariant.withValues(alpha: 0.6), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      interval: step,
                      getTitlesWidget: (v, meta) => Text(compactMoney(v), style: muted),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (v, meta) {
                        final i = v.toInt();
                        if (i < 0 || i >= months.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: DevLinkTokens.space2xs),
                          child: Text(monthLabel(months[i]['month'] as String?, year: false), style: muted),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => context.cs.inverseSurface,
                    getTooltipItem: (group, _, rod, __) {
                      final m = months[group.x];
                      return BarTooltipItem(
                        '${monthLabel(m['month'] as String?)}\n${formatMoney(_num(m, 'value'))} · ${trf('{n} started', {'n': _num(m, 'started')})}',
                        TextStyle(color: context.cs.onInverseSurface, fontSize: DevLinkTokens.fontCaption),
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (final (i, m) in months.indexed)
                    BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: _num(m, 'value').toDouble(),
                        width: 14,
                        color: context.cs.primary,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ]),
                ],
              ),
            ),
          ),
      ]),
    );
  }
}

class _DomainTable extends StatelessWidget {
  final List<Map> rows;
  const _DomainTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    final head = context.tt.labelMedium;
    Widget cell(String text, {TextStyle? style, bool end = true}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceXs),
          child: Text(text, style: style, textAlign: end ? TextAlign.end : TextAlign.start),
        );
    String bucket(Map? b) => '${formatMoney(_num(b, 'value'))} (${_num(b, 'count')})';

    return DLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('By domain'), style: context.tt.titleMedium),
        Text(tr('Agreed value, with the number of engagements in brackets.'),
            style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Table(
          columnWidths: const {0: FlexColumnWidth(1.4), 1: FlexColumnWidth(), 2: FlexColumnWidth(), 3: FlexColumnWidth()},
          border: TableBorder(horizontalInside: BorderSide(color: context.cs.outlineVariant)),
          children: [
            TableRow(children: [
              cell(tr('Domain'), style: head, end: false),
              cell(tr('Active'), style: head),
              cell(tr('Completed'), style: head),
              cell(tr('Average'), style: head),
            ]),
            for (final r in rows)
              TableRow(children: [
                cell(domainLabel(r['domain'] as String?), end: false),
                cell(bucket(r['active'] as Map?)),
                cell(bucket(r['completed'] as Map?)),
                cell(formatMoney(r['average'] as num?)),
              ]),
          ],
        ),
      ]),
    );
  }
}
