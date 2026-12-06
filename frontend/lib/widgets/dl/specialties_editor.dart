import 'package:flutter/material.dart';

import '../../data/project_domains.dart';
import '../../l10n/language.dart';
import '../../theme/devlink_tokens.dart';
import 'dl_components.dart';
import 'engagement_widgets.dart';

/// The programmer's specialties: any of the project domains. Customers find programmers by them in search.
class DLSpecialtiesEditor extends StatefulWidget {
  final List<String> initial;

  /// Saves the choice; returns an error message, or null when it was saved.
  final Future<String?> Function(List<String> domains) save;

  const DLSpecialtiesEditor({super.key, required this.initial, required this.save});

  @override
  State<DLSpecialtiesEditor> createState() => _DLSpecialtiesEditorState();
}

class _DLSpecialtiesEditorState extends State<DLSpecialtiesEditor> {
  late final Set<String> _picked = {...widget.initial};
  late Set<String> _saved = {...widget.initial};
  bool _saving = false;
  String? _error;

  bool get _changed => _picked.length != _saved.length || !_picked.containsAll(_saved);

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final ordered = [for (final d in projectDomains) if (_picked.contains(d.id)) d.id];
    final error = await widget.save(ordered);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
      if (error == null) _saved = {..._picked};
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Specialties'), style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(tr('Choose the kinds of projects you take on. Customers can find you by them.'),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceMd),
        Wrap(spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceSm, children: [
          for (final d in projectDomains)
            FilterChip(
              avatar: Icon(d.icon, size: 18),
              showCheckmark: false,
              label: Text(tr(d.label)),
              selected: _picked.contains(d.id),
              onSelected: (on) => setState(() => on ? _picked.add(d.id) : _picked.remove(d.id)),
            ),
        ]),
        if (_error != null) ...[
          const SizedBox(height: DevLinkTokens.spaceSm),
          Text(tr(_error!), style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
        ],
        const SizedBox(height: DevLinkTokens.spaceMd),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FilledButton.tonal(
            onPressed: _changed && !_saving ? _save : null,
            child: DLButtonLabel(tr('Save specialties'), loading: _saving),
          ),
        ),
      ]),
    );
  }
}
