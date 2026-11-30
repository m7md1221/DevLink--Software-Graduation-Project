import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/media_url.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import 'user_profile_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class SearchUsersPage extends StatefulWidget {
  final int currentUserId;

  const SearchUsersPage({super.key, required this.currentUserId});

  @override
  State<SearchUsersPage> createState() => _SearchUsersPageState();
}

class _SearchUsersPageState extends State<SearchUsersPage> {
  final _controller = TextEditingController();
  Timer? _debounce;

  List<UserSearchResult> _results = [];
  bool _isLoading = false;
  String _filter = 'All';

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

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() {
        _results = [];
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    final type = _filter == 'All' ? null : _filter;
    final results = await PostService.searchUsers(query: q, userType: type);

    if (!mounted) return;
    setState(() {
      _results = results;
      _isLoading = false;
    });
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
              padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Find people',
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontHeadline,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.space2xs),
                  Text(
                    'Search customers & programmers',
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
                    hintText: 'Search by name, email, or specialty...',
                    hintStyle: TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontCaption),
                    prefixIcon: Icon(Icons.search_rounded, color: context.cs.primary),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceLg),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceMd, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip('All', 'All', isDark),
                    const SizedBox(width: DevLinkTokens.spaceSm),
                    _chip('Customer', 'Customers', isDark),
                    const SizedBox(width: DevLinkTokens.spaceSm),
                    _chip('Programmer', 'Programmers', isDark),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: context.cs.primary))
                  : _controller.text.isEmpty
                      ? _empty('Start typing to search', Icons.search_rounded, textSecondary)
                      : _results.isEmpty
                          ? _empty('No results found', Icons.person_off_rounded, textSecondary)
                          : ListView.builder(
                              padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceSm, DevLinkTokens.spaceLg, DevLinkTokens.space3xl),
                              itemCount: _results.length,
                              itemBuilder: (_, i) => _userTile(
                                _results[i],
                                cardColor,
                                textPrimary,
                                textSecondary,
                                borderColor,
                              ),
                            ),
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
          color: selected ? color : color.withOpacity(isDark ? 0.15 : 0.10),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
          border: Border.all(
            color: selected ? color : color.withOpacity(0.25),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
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
                color: accent.withOpacity(0.12),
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
                    u.specialty ?? u.email,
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
                color: accent.withOpacity(0.12),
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

  Widget _empty(String text, IconData icon, Color color) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: DevLinkTokens.iconHero, color: color.withOpacity(0.4)),
          const SizedBox(height: DevLinkTokens.spaceMd),
          Text(
            text,
            style: TextStyle(
              fontSize: DevLinkTokens.fontBodySmall,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}