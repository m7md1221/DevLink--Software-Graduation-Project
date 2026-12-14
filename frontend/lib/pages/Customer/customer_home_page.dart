import '../../l10n/language.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/motion/dl_motion.dart';
import '../../data/project_domains.dart';
import '../../widgets/own_avatar_image.dart';
import '../../services/media_url.dart';
import '../../widgets/sign_out_dialog.dart';
import 'package:devlink/main.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import 'create_post_page.dart';
import 'new_project_page.dart';
import '../../theme/devlink_tokens.dart';
import 'widgets/post_card.dart';
import 'user_profile_page.dart';
import 'search_users_page.dart';
import 'contact_support_page.dart';
import '../Common/active_work_page.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_top_bar.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_brand.dart';

/// "Your stats" counts only the signed-in person's own posts in the feed, and the likes on them.
({int posts, int likes}) ownPostStats(List<PostModel> feed, int userId) {
  final own = feed.where((p) => p.userId == userId);
  return (posts: own.length, likes: own.fold<int>(0, (sum, p) => sum + p.likeCount));
}

class CustomerHomePage extends StatefulWidget {
  final int userId;
  final String authorName;
  final String authorType;

  const CustomerHomePage({
    super.key,
    required this.userId,
    this.authorName = 'User',
    this.authorType = 'Customer',
  });

  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage> {
  int _currentIndex = 0;
  List<PostModel> _posts = [];
  String? _domain;  // feed filter; null shows every post
  ({int posts, int likes}) _stats = (posts: 0, likes: 0);
  List<UserSearchResult> _suggestedPeople = [];
  bool _isLoading = true;
  // Changes when a new set of posts arrives (first load, another domain), so the cards arrive again.
  int _feedRound = 0;
  String? _roundDomain;

  static double _getFeedWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 1400) return 700;
    if (width > 1100) return 650;
    if (width > 800) return 600;
    return width;
  }

  @override
  void initState() {
    super.initState();
    _loadFeed();
    _loadSuggestedPeople();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadFeed() async {
    setState(() => _isLoading = true);
    final posts = await PostService.getFeed(userId: widget.userId, domain: _domain);
    if (!mounted) return;
    setState(() {
      _posts = posts;
      // A filtered feed leaves out social posts, so the stats come from the unfiltered one.
      if (_domain == null) _stats = ownPostStats(posts, widget.userId);
      _isLoading = false;
      if (_feedRound == 0 || _roundDomain != _domain) {
        _feedRound++;
        _roundDomain = _domain;
      }
    });
  }

  Future<void> _loadSuggestedPeople() async {
    final people = await PostService.searchUsers(query: 'a');
    if (!mounted) return;
    setState(() {
      _suggestedPeople = people.where((p) => p.userId != widget.userId).take(5).toList();
    });
  }

  Future<void> _logout() async {
    // M2.12 (F10): ends the session on the server too; offers "all devices".
    await showSignOutDialog(context);
  }

  Future<void> _openCreatePost() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CreatePostPage(
          userId: widget.userId,
          authorName: widget.authorName,
          authorType: widget.authorType,
        ),
      ),
    );
    if (created == true) _loadFeed();
  }

  Future<void> _openNewProject() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NewProjectPage(userId: widget.userId)),
    );
    if (mounted) _loadFeed();
  }

  Widget _buildNewProjectCard() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.spaceMd),
      child: Container(
        padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
        child: Wrap(
          spacing: DevLinkTokens.spaceLg,
          runSpacing: DevLinkTokens.spaceMd,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Need something built?'), style: theme.textTheme.titleMedium),
                  const SizedBox(height: DevLinkTokens.spaceXs),
                  Text(tr('Describe it step by step, with requirements a programmer can check.'),
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: _openNewProject,
              icon: const Icon(Icons.add_rounded),
              label: Text(tr('New project')),
            ),
          ],
        ),
      ),
    );
  }

  void _openProfile(int userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfilePage(
          userId: userId,
          currentUserId: widget.userId,
          authorName: widget.authorName,
          authorType: widget.authorType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final borderColor = context.cs.outlineVariant;

    final pages = [
      _buildFeedTab(),
      SearchUsersPage(currentUserId: widget.userId, currentUserType: 'Customer'),
      ContactSupportPage(userId: widget.userId),
      UserProfilePage(
        userId: widget.userId,
        currentUserId: widget.userId,
        authorName: widget.authorName,
        authorType: widget.authorType,
      ),
    ];

    return Scaffold(
      backgroundColor: bgColor,
      appBar: _currentIndex == 0
          ? DLTopBar(
              userId: widget.userId,
              themeManager: themeManager,
              onSignOut: _logout,
              actions: [
                DLTopBarAction(
                  icon: Icons.work_outline_rounded,
                  label: tr('Active work'),
                  messageBadge: true,
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActiveWorkPage())),
                ),
              ],
            )
          : null,
      body: DLFadeIndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cardColor,
          border: Border(top: BorderSide(color: borderColor, width: 1.2)),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (i) => setState(() => _currentIndex = i),
            type: BottomNavigationBarType.fixed,
            backgroundColor: cardColor,
            selectedItemColor: context.cs.primary,
            unselectedItemColor: context.cs.onSurfaceVariant,
            selectedFontSize: DevLinkTokens.fontMicro,
            unselectedFontSize: DevLinkTokens.fontMicro,
            elevation: DevLinkTokens.elevationNone,
            items: [
              BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: tr('Home')),
              BottomNavigationBarItem(icon: const Icon(Icons.search_rounded), label: tr('Search')),
              BottomNavigationBarItem(icon: const Icon(Icons.support_agent_rounded), label: tr('Support')),
              BottomNavigationBarItem(icon: const Icon(Icons.person_rounded), label: tr('Profile')),
            ],
          ),
        ),
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              tooltip: tr('Write a post'),
              onPressed: _openCreatePost,
              backgroundColor: context.cs.primary,
              foregroundColor: context.cs.onPrimary,
              elevation: DevLinkTokens.elevationMenu,
              child: const Icon(Icons.add_rounded, size: DevLinkTokens.iconLg),
            )
          : null,
    );
  }

  Widget _buildFeedTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 1100;
        final feedWidth = _getFeedWidth(context);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isDesktop)
              SizedBox(
                width: 260,
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm, DevLinkTokens.space3xl),
                  child: _buildLeftSidebar(isDark, cardColor, textPrimary, textSecondary, borderColor),
                ),
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: feedWidth),
                  child: _buildFeedContent(isDark, cardColor, textPrimary, textSecondary, borderColor),
                ),
              ),
            ),
            if (isDesktop)
              SizedBox(
                width: 300,
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      DevLinkTokens.spaceSm, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.space3xl),
                  child: _buildRightSidebar(isDark, cardColor, textPrimary, textSecondary, borderColor),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFeedContent(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
  ) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: RefreshIndicator(
        color: context.cs.primary,
        onRefresh: () async {
          await _loadFeed();
        },
        child: DLGridBackdrop(
            child: DLEntranceScope(round: _feedRound, child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceMd),
                child: Material(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    onTap: _openCreatePost,
                    child: Container(
                      padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        border: Border.all(color: borderColor, width: 1.2),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.cs.primary.withValues(alpha: 0.12),
                            ),
                            child: ClipOval(
                              child: OwnAvatarImage(
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.person_rounded,
                                  color: context.cs.primary,
                                  size: DevLinkTokens.iconMd,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: DevLinkTokens.spaceMd),
                          Expanded(
                            child: Text(
                              tr("What's on your mind?"),
                              style: TextStyle(
                                fontSize: DevLinkTokens.fontLabel,
                                color: textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Icon(Icons.photo_library_rounded, color: context.dl.success, size: DevLinkTokens.iconMd),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildNewProjectCard()),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.spaceMd),
              sliver: SliverToBoxAdapter(
                child: DomainFilter(
                  selected: _domain,
                  onChanged: (d) {
                    setState(() => _domain = d);
                    _loadFeed();
                  },
                ),
              ),
            ),
            if (_isLoading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.space3xl),
                  child: DLSkeletonList(rows: 3, rowHeight: 120),
                ),
              )
            else if (_posts.isEmpty)
              SliverToBoxAdapter(
                child: _emptyFeed(textPrimary, textSecondary),
              )
            else
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.space3xl),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => dlListItem(context, i, PostCard(
                      post: _posts[i],
                      currentUserId: widget.userId,
                      currentUserType: widget.authorType,
                      onChanged: _loadFeed,
                      onOpenProfile: () => _openProfile(_posts[i].userId),
                    ),
                    ),
                    childCount: _posts.length,
                  ),
                ),
              ),
          ],
        ))),
      ),
    );
  }

  Widget _buildLeftSidebar(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
  ) {
    final stats = _stats;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Column(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: context.cs.primary, width: 3),
                ),
                child: ClipOval(
                  child: OwnAvatarImage(
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.person_rounded,
                      color: context.cs.primary,
                      size: DevLinkTokens.iconXl,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              Text(
                widget.authorName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: DevLinkTokens.fontBodySmall,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceXs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
                decoration: BoxDecoration(
                  color: context.dl.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                ),
                child: Text(
                  tr(widget.authorType),
                  style: TextStyle(
                    fontSize: DevLinkTokens.fontMicro,
                    fontWeight: FontWeight.w700,
                    color: context.dl.success,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Container(
          padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceSm),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Column(
            children: [
              _quickLink(Icons.home_rounded, tr('Home'), true, textPrimary, textSecondary),
              _quickLink(Icons.search_rounded, tr('Search'), false, textPrimary, textSecondary),
              _quickLink(Icons.support_agent_rounded, tr('Support'), false, textPrimary, textSecondary),
              _quickLink(Icons.person_rounded, tr('Profile'), false, textPrimary, textSecondary),
            ],
          ),
        ),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Container(
          padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Your stats'),
                style: TextStyle(
                  fontSize: DevLinkTokens.fontCaption,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              _statRow(Icons.article_rounded, tr('Posts'), '${stats.posts}', context.cs.primary, textPrimary),
              const SizedBox(height: DevLinkTokens.spaceSm),
              _statRow(Icons.favorite_rounded, tr('Likes'), '${stats.likes}', context.cs.error, textPrimary),
            ],
          ),
        ),
      ],
    );
  }

  Widget _quickLink(IconData icon, String label, bool active, Color textPrimary, Color textSecondary) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (label == 'Search') {
            setState(() => _currentIndex = 1);
          } else if (label == 'Support') {
            setState(() => _currentIndex = 2);
          } else if (label == 'Profile') {
            setState(() => _currentIndex = 3);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceMd),
          child: Row(
            children: [
              Icon(
                icon,
                size: DevLinkTokens.iconMd,
                color: active ? context.cs.primary : textSecondary,
              ),
              const SizedBox(width: DevLinkTokens.spaceMd),
              Text(
                tr(label),
                style: TextStyle(
                  fontSize: DevLinkTokens.fontCaption,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? context.cs.primary : textPrimary,
                ),
              ),
              if (active) ...[
                const Spacer(),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: context.cs.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statRow(IconData icon, String label, String value, Color color, Color textPrimary) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
          child: Icon(icon, size: DevLinkTokens.iconSm, color: color),
        ),
        const SizedBox(width: DevLinkTokens.spaceSm),
        Text(
          tr(label),
          style: TextStyle(
            fontSize: DevLinkTokens.fontMicro,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: DevLinkTokens.fontCaption,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildRightSidebar(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.people_alt_rounded, size: DevLinkTokens.iconSm, color: context.cs.primary),
                  const SizedBox(width: DevLinkTokens.spaceXs),
                  Text(
                    tr('Suggested people'),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontCaption,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              if (_suggestedPeople.isEmpty)
                Text(
                  tr('No suggestions'),
                  style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary),
                )
              else
                ..._suggestedPeople.map((p) => _suggestedPersonTile(p, textPrimary, textSecondary)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _suggestedPersonTile(UserSearchResult p, Color textPrimary, Color textSecondary) {
    final isProg = p.userType == 'Programmer';
    final accent = isProg ? context.cs.primary : context.dl.success;

    return Padding(
      padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
      child: InkWell(
        onTap: () => _openProfile(p.userId),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.12),
                border: Border.all(color: accent, width: 1.5),
              ),
              child: ClipOval(
                child: p.hasImage
                    ? Image.network(
                        MediaUrl.resolve(p.avatarUrl),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          isProg ? Icons.code_rounded : Icons.person_rounded,
                          size: DevLinkTokens.iconSm,
                          color: accent,
                        ),
                      )
                    : Icon(
                        isProg ? Icons.code_rounded : Icons.person_rounded,
                        size: DevLinkTokens.iconSm,
                        color: accent,
                      ),
              ),
            ),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontMicro,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  Text(
                    tr(p.userType),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontMicro,
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyFeed(Color textPrimary, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceXl),
      child: DLEmptyState(
        icon: Icons.article_outlined,
        title: tr(_domain == null ? 'No posts yet' : 'No projects in this domain yet'),
        message: tr('Projects and posts from people on DevLink appear here. Start one with New project.'),
      ),
    );
  }
}
