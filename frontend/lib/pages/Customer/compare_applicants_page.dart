import '../../l10n/language.dart';
import 'package:flutter/material.dart';

import '../../services/project_service.dart';
import '../../services/server_time.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../Common/application_details_page.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/engagement_widgets.dart' show DLCard;
import '../../widgets/dl/points_widgets.dart';
import '../../widgets/dl/track_record_widgets.dart';

/// The owner's applicants side by side. Sorting is the customer's choice; there is no ranking.
class CompareApplicantsPage extends StatefulWidget {
  final int projectId;
  final String projectTitle;
  final int currentUserId;
  final bool projectClosed;

  const CompareApplicantsPage({
    super.key,
    required this.projectId,
    required this.projectTitle,
    required this.currentUserId,
    this.projectClosed = false,
  });

  @override
  State<CompareApplicantsPage> createState() => _CompareApplicantsPageState();
}

class _Column {
  final String label;
  final String sort;
  final bool numeric;
  final bool descendingFirst;

  const _Column(this.label, this.sort, {this.numeric = false, this.descendingFirst = false});
}

class _CompareApplicantsPageState extends State<CompareApplicantsPage> {
  static const _columns = [
    _Column('Applicant', 'submitted'),
    _Column('Submitted', 'submitted'),
    _Column('Requirements', 'coverage', descendingFirst: true),
    _Column('Amount', 'amount', numeric: true),
    _Column('Duration', 'duration', numeric: true),
    _Column('Rating', 'rating', numeric: true, descendingFirst: true),
    _Column('Level', 'points', descendingFirst: true),
    _Column('Verified', 'verified', descendingFirst: true),
  ];

  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;
  int _sortColumn = 1;
  bool _ascending = true;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _closed = widget.projectClosed;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final column = _columns[_sortColumn];
    final result = await ProjectService.applicants(widget.projectId, sort: column.sort, dir: _ascending ? 'asc' : 'desc');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result.ok) {
        _rows = ((result.body['applicants'] as List?) ?? []).cast<Map<String, dynamic>>();
        _closed = _closed || _rows.any((r) => r['status'] == 'Accepted');
      } else {
        _error = tr("We couldn't load the applicants. Check your connection and try again.");
      }
    });
  }

  void _sortBy(int index) {
    final column = _columns[index];
    setState(() {
      if (_sortColumn == index) {
        _ascending = !_ascending;
      } else {
        _sortColumn = index;
        _ascending = !column.descendingFirst;
      }
    });
    _load();
  }

  Future<void> _open(Map<String, dynamic> row) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ApplicationDetailsPage(
          projectId: widget.projectId,
          applicationId: row['applicationId'] as int,
          currentUserId: widget.currentUserId,
          projectClosed: _closed,
        ),
      ),
    );
    if (changed == true && mounted) {
      _closed = true;
      _load();
    }
  }

  static String _date(String? value) {
    final t = parseServerTime(value);
    if (t == null) return '—';
    String two(int v) => v.toString().padLeft(2, '0');
    return ltr('${two(t.day)}/${two(t.month)} ${two(t.hour)}:${two(t.minute)}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(title: Text(tr('Compare applicants'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            DLPageFrame(
                child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.spaceXl),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(widget.projectTitle, textDirection: contentDirection(widget.projectTitle), style: theme.textTheme.bodyMedium?.copyWith(color: scheme.primary)),
                      const SizedBox(height: DevLinkTokens.spaceSm),
                      Text(_rows.length == 1 ? tr('1 applicant') : trf('{n} applicants', {'n': _rows.length}), style: theme.textTheme.headlineSmall),
                      const SizedBox(height: DevLinkTokens.spaceXs),
                      Text(tr('Sort by any column. DevLink does not rank applicants. Tap a row to read the full application.'),
                          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      if (_loading && _rows.isEmpty)
                        const DLSkeletonList(rows: 3, rowHeight: 56)
                      else if (_error != null)
                        DLErrorState(message: _error!, onRetry: _load)
                      else if (_rows.isEmpty)
                        DLEmptyState(
                          icon: Icons.people_outline_rounded,
                          title: tr('No applications yet'),
                          message: tr('Programmers who apply appear here with their answer to each requirement.'),
                        )
                      else
                        LayoutBuilder(
                          // A phone can't show eight columns: each applicant becomes a card with every value on it.
                          builder: (context, constraints) => constraints.maxWidth < 600 ? _cards(theme) : _table(theme),
                        ),
                    ])))
          ],
        ),
      ),
    );
  }

  // The review average, with the track record underneath once the programmer has completed projects.
  Widget _ratingCell(Map<String, dynamic> r) {
    final rating = r['rating'] == null ? tr('No reviews') : '${(r['rating'] as num).toStringAsFixed(1)}/5 (${r['ratingCount'] ?? 0})';
    final record = (r['trackRecord'] as Map?)?.cast<String, dynamic>();
    if (((record?['completed'] as num?) ?? 0) == 0) return Text(rating);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(rating),
        Text(trackRecordLabel(record, compact: true), style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant)),
      ],
    );
  }

  Widget _cards(ThemeData theme) {
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    Widget fact(String label, Widget value) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(tr(label), style: muted),
          const SizedBox(height: 2),
          value,
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: _sortColumn,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Sort by'), isDense: true),
            items: [
              for (var i = 1; i < _columns.length; i++) DropdownMenuItem(value: i, child: Text(tr(_columns[i].label))),
            ],
            onChanged: (i) {
              if (i != null && i != _sortColumn) _sortBy(i);
            },
          ),
        ),
        IconButton(
          tooltip: _ascending ? tr('Ascending') : tr('Descending'),
          icon: Icon(_ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded),
          onPressed: () => _sortBy(_sortColumn),
        ),
      ]),
      const SizedBox(height: DevLinkTokens.spaceMd),
      for (final r in _rows) ...[
        DLCard(
          onTap: () => _open(r),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceXs, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(r['programmerName'] ?? tr('Programmer'), style: theme.textTheme.titleSmall),
              DLLevelChip((r['points'] as Map?)?.cast<String, dynamic>()),
              if (r['isVerified'] == true) DLStatusChip(label: tr('Verified'), icon: Icons.verified_outlined, kind: DLChipKind.info),
              if (r['status'] == 'Accepted') DLStatusChip(label: tr('Accepted'), icon: Icons.check_rounded, kind: DLChipKind.success),
            ]),
            const SizedBox(height: DevLinkTokens.spaceMd),
            Wrap(spacing: DevLinkTokens.spaceLg, runSpacing: DevLinkTokens.spaceMd, children: [
              fact('Amount', Text(formatBudget((r['amount'] as num?)?.toDouble(), (r['amount'] as num?)?.toDouble()))),
              fact('Duration', Text(formatDeadline(r['durationDays'] as int?))),
              fact('Requirements', Text(coverageLabel(r['coverage'] as Map<String, dynamic>?))),
              fact('Rating', _ratingCell(r)),
              fact('Submitted', Text(_date(r['submittedAt'] as String?))),
            ]),
          ]),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
      ],
    ]);
  }

  Widget _table(ThemeData theme) {
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      clipBehavior: Clip.antiAlias,
      // Narrow screens scroll the table sideways inside its card, never the page.
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              sortColumnIndex: _sortColumn,
              sortAscending: _ascending,
              headingRowColor: WidgetStatePropertyAll(scheme.surfaceContainerHigh),
              dataRowMinHeight: 56,
              dataRowMaxHeight: 64,
              showCheckboxColumn: false,
              columns: [
                for (var i = 0; i < _columns.length; i++)
                  DataColumn(label: Text(tr(_columns[i].label)), numeric: _columns[i].numeric, onSort: (_, __) => _sortBy(i)),
              ],
              rows: [
                for (final r in _rows)
                  DataRow(
                    onSelectChanged: (_) => _open(r),
                    cells: [
                      // The name is the row's button for screen readers; the whole row opens it by pointer.
                      DataCell(Semantics(
                        button: true,
                        onTap: () => _open(r),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(r['programmerName'] ?? tr('Programmer'), style: theme.textTheme.labelLarge),
                          if (r['status'] == 'Accepted') ...[
                            const SizedBox(width: DevLinkTokens.spaceSm),
                            DLStatusChip(label: tr('Accepted'), icon: Icons.check_rounded, kind: DLChipKind.success),
                          ],
                        ]),
                      )),
                      DataCell(Text(_date(r['submittedAt'] as String?))),
                      DataCell(Text(coverageLabel(r['coverage'] as Map<String, dynamic>?))),
                      DataCell(Text(formatBudget((r['amount'] as num?)?.toDouble(), (r['amount'] as num?)?.toDouble()))),
                      DataCell(Text(formatDeadline(r['durationDays'] as int?))),
                      DataCell(_ratingCell(r)),
                      DataCell(DLLevelChip((r['points'] as Map?)?.cast<String, dynamic>())),
                      DataCell(r['isVerified'] == true
                          ? DLStatusChip(label: tr('Verified'), icon: Icons.verified_outlined, kind: DLChipKind.info)
                          : Text('—', style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant))),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
