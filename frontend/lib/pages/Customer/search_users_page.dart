import '../../l10n/language.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/motion/dl_motion.dart';
import '../../services/media_url.dart';
import '../../models/post_model.dart';
import '../../data/project_domains.dart';
import '../../services/post_service.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../Common/project_details_page.dart';
import 'user_profile_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_brand.dart';

class SearchUsersPage extends StatefulWidget {
  final int currentUserId;
  final String currentUserType;

  const SearchUsersPage({super.key, required this.currentUserId, this.currentUserType = 'Programmer'});

  @override
  State<SearchUsersPage> createState() => _SearchUsersPageState();
}

class _SearchUsersPageState extends State<SearchUsersPage> {
  final _controller = TextEditingController();
  Timer? _debounce;

  List<UserSearchResult> _results = [];
  List<ProjectSearchResult> _projects = [];
  bool _isLoading = false;
  String _filter = 'All';
  String? _domain;  // null: any domain

  bool get _hasQuery => _controller.text.trim().isNotEmpty || _domain != null;

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _search(q);
    });
  }

  // With a domain chosen the text may be empty: it then lists that domain's projects and programmers.
  Future<void> _search(String q) async {
    if (q.trim().isEmpty && _domain == null) {
      setState(() {
        _results = [];
        _projects = [];
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    final wantPeople = _filter != 'Project';
    final wantProjects = _filter == 'All' || _filter == 'Project';
    final type = _filter == 'All' || _filter == 'Project' ? null : _filter;
    final results = await Future.wait([
      wantPeople ? PostService.searchUsers(query: q, userType: type, domain: _domain) : Future.value(<UserSearchResult>[]),
      wantProjects ? PostService.searchProjects(query: q, domain: _domain) : Future.value(<ProjectSearchResult>[]),
    ]);

    if (!mounted) return;
    setState(() {
      _results = results[0] as List<UserSearchResult>;
      _projects = results[1] as List<ProjectSearchResult>;
      _isLoading = false;
    });
  }

  Future<void> _openProject(int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProjectDetailsPage(projectId: id, currentUserId: widget.currentUserId, currentUserType: widget.currentUserType),
      ),
    );
  }

  Future<void> _openProfile(int userId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfilePage(
          userId: userId,
          currentUserId: widget.currentUserId,
          authorName: 'User',
          authorType: 'Customer',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Search'),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontHeadline,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.space2xs),
                  Text(
                    tr('Find projects, customers and programmers'),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontCaption,
                      color: textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg),
              child: Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  border: Border.all(color: borderColor, width: 1.2),
                ),
                child: TextField(
                  controller: _controller,
                  onChanged: _onChanged,
                  style: TextStyle(color: textPrimary, fontSize: DevLinkTokens.fontLabel),
                  decoration: InputDecoration(
                    hintText: tr('Search by name, specialty or project title...'),
                    hintStyle: TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontCaption),
                    prefixIcon: Icon(Icons.search_rounded, color: context.cs.primary),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceLg),
                  ),
                ),
              ),
            ),
            Padding(
              padding:
                  const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceMd, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip('All', 'All', isDark),
                    const SizedBox(width: DevLinkTokens.spaceSm),
                    _chip('Customer', 'Customers', isDark),
                    const SizedBox(width: DevLinkTokens.spaceSm),
                    _chip('Programmer', 'Programmers', isDark),
                    const SizedBox(width: DevLinkTokens.spaceSm),
                    _chip('Project', 'Projects', isDark),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DomainFilter(
                  selected: _domain,
                  onChanged: (d) {
                    setState(() => _domain = d);
                    _search(_controller.text);
                  },
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const DLSkeletonPage()
                  : !_hasQuery
                      ? _empty(tr('Start typing to search, or pick a domain'), Icons.search_rounded, textSecondary)
                      : _results.isEmpty && _projects.isEmpty
                          ? _empty(tr('No results found'), Icons.person_off_rounded, textSecondary)
                          : DLGridBackdrop(
                              child: DLEntranceScope(child: Builder(builder: (context) => ListView(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                  DevLinkTokens.spaceLg, DevLinkTokens.spaceSm, DevLinkTokens.spaceLg, DevLinkTokens.space3xl),
                              children: [
                                if (_projects.isNotEmpty) ...[
                                  _heading(trf('Projects ({n})', {'n': _projects.length}), textSecondary),
                                  for (final (i, p) in _projects.indexed) dlListItem(context, i, _projectTile(p, cardColor, textPrimary, textSecondary, borderColor)),
                                ],
                                if (_results.isNotEmpty) ...[
                                  if (_projects.isNotEmpty) _heading(trf('People ({n})', {'n': _results.length}), textSecondary),
                                  for (final (i, u) in _results.indexed) dlListItem(context, _projects.length + i, _userTile(u, cardColor, textPrimary, textSecondary, borderColor)),
                                ],
                              ],
                            )))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String value, String label, bool isDark) {
    final selected = _filter == value;
    final color = value == 'Programmer'
        ? context.cs.primary
        : value == 'Customer'
            ? context.dl.success
            : context.cs.primary;

    return InkWell(
      onTap: () {
        setState(() => _filter = value);
        _search(_controller.text);
      },
      child: AnimatedContainer(
        duration: context.motion(DevLinkTokens.motionShort),
        padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceSm),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: isDark ? 0.15 : 0.10),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.25),
            width: 1.5,
          ),
        ),
        child: Text(
          tr(label),
          style: TextStyle(
            fontSize: DevLinkTokens.fontMicro,
            fontWeight: FontWeight.w700,
            color: selected ? context.cs.onPrimary : color,
          ),
        ),
      ),
    );
  }

  Widget _userTile(
    UserSearchResult u,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
  ) {
    final isProg = u.userType == 'Programmer';
    final accent = isProg ? context.cs.primary : context.dl.success;

    return InkWell(
      onTap: () => _openProfile(u.userId),
      child: Container(
        margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
        padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.12),
                border: Border.all(color: accent, width: 2),
              ),
              child: ClipOval(
                child: u.hasImage
                    ? Image.network(
                        MediaUrl.resolve(u.avatarUrl),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          isProg ? Icons.code_rounded : Icons.person_rounded,
                          color: accent,
                          size: DevLinkTokens.iconLg,
                        ),
                      )
                    : Icon(
                        isProg ? Icons.code_rounded : Icons.person_rounded,
                        color: accent,
                        size: DevLinkTokens.iconLg,
                      ),
              ),
            ),
            const SizedBox(width: DevLinkTokens.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    u.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontBodySmall,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceXs),
                  Text(
                    specialtyLine(u.specialty ?? u.email, u.domains),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontMicro,
                      color: textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Text(
                u.userType,
                style: TextStyle(
                  fontSize: DevLinkTokens.fontMicro,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String text, Color color) => Padding(
        padding: const EdgeInsets.only(top: DevLinkTokens.spaceSm, bottom: DevLinkTokens.spaceSm),
        child: Text(text, style: TextStyle(fontSize: DevLinkTokens.fontCaption, fontWeight: FontWeight.w700, color: color)),
      );

  Widget _projectTile(ProjectSearchResult p, Color cardColor, Color textPrimary, Color textSecondary, Color borderColor) {
    final meta = [
      if (p.budgetMin != null || p.budgetMax != null) formatBudget(p.budgetMin, p.budgetMax),
      if (p.deadlineDays != null) formatDeadline(p.deadlineDays),
      if (p.isClosed) tr('Closed'),
    ].join(' · ');
    return Semantics(
      button: true,
      label: trf('Open project {title}', {'title': p.title}),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _openProject(p.id),
        child: Container(
          margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
          padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                DomainBadge(p.domain),
                const SizedBox(height: DevLinkTokens.spaceXs),
                Text(p.title, textDirection: contentDirection(p.title), maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: DevLinkTokens.fontBodySmall, fontWeight: FontWeight.w700, color: textPrimary)),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: DevLinkTokens.spaceXs),
                  Text(meta, style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary, fontWeight: FontWeight.w500)),
                ],
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: context.cs.primary),
          ]),
        ),
      ),
    );
  }

  Widget _empty(String text, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      child: Center(child: DLEmptyState(icon: icon, title: text)),
    );
  }
}
