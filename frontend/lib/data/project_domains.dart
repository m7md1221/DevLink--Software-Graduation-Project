import 'package:flutter/material.dart';

import '../l10n/language.dart';

/// The project domains from the proposal. The server keeps the same list (ProjectDomains) and
/// refuses anything else.
class ProjectDomain {
  final String id;
  final String label;
  final String hint;
  final IconData icon;

  const ProjectDomain(this.id, this.label, this.hint, this.icon);
}

const projectDomains = [
  ProjectDomain('Web', 'Web', 'A website or web app', Icons.language_rounded),
  ProjectDomain('Mobile', 'Mobile', 'A phone app', Icons.smartphone_rounded),
  ProjectDomain('Embedded', 'Embedded', 'Software on a device or hardware', Icons.memory_rounded),
  ProjectDomain('Other', 'Other', 'Anything else', Icons.category_rounded),
];

ProjectDomain? domainById(String? id) {
  for (final d in projectDomains) {
    if (d.id == id) return d;
  }
  return null;
}

/// The domain's name in the current language.
String domainLabel(String? id) => tr(domainById(id)?.label ?? id ?? '');

/// "Flutter · Web · Mobile": the free-text specialty, then the domains it does not already name.
String specialtyLine(String? specialty, List<String> domains) {
  final text = specialty?.trim() ?? '';
  final extra = domains.where((d) => d.toLowerCase() != text.toLowerCase()).map(domainLabel);
  return [text, ...extra].where((s) => s.isNotEmpty).join(' · ');
}

/// A small badge with the domain's icon and name, used on project cards and pages.
class DomainBadge extends StatelessWidget {
  final String? domain;
  const DomainBadge(this.domain, {super.key});

  @override
  Widget build(BuildContext context) {
    final d = domainById(domain);
    if (d == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: trf('Domain: {name}', {'name': tr(d.label)}),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(d.icon, size: 14, color: scheme.onSecondaryContainer),
          const SizedBox(width: 4),
          Text(tr(d.label), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onSecondaryContainer)),
        ]),
      ),
    );
  }
}

/// One row of chips: "All" plus each domain. [selected] null means all.
class DomainFilter extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onChanged;
  const DomainFilter({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    // One choice at a time: announced as radio buttons, not as checkboxes (Flutter web's chip default).
    Widget radio(Widget chip) => MergeSemantics(child: Semantics(inMutuallyExclusiveGroup: true, child: chip));
    return Wrap(spacing: 8, runSpacing: 8, children: [
      radio(ChoiceChip(
        label: Text(tr('All domains')),
        selected: selected == null,
        onSelected: (_) => onChanged(null),
      )),
      for (final d in projectDomains)
        radio(ChoiceChip(
          avatar: Icon(d.icon, size: 16),
          showCheckmark: false,
          label: Text(tr(d.label)),
          selected: selected == d.id,
          onSelected: (on) => onChanged(on ? d.id : null),
        )),
    ]);
  }
}
