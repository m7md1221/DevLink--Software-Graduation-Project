import '../../l10n/language.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/motion/dl_motion.dart';
import 'package:devlink/main.dart';
import '../../data/project_domains.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import '../../services/media_url.dart';
import '../../widgets/own_avatar_image.dart';
import '../../widgets/sign_out_dialog.dart';
import '../Customer/search_users_page.dart';
import '../Customer/user_profile_page.dart';
import '../Customer/widgets/post_card.dart';
import 'programmer_dashboard_page.dart';
import 'programmer_saved_posts_page.dart';
import 'my_applications_page.dart';
import '../Common/active_work_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_top_bar.dart';
import '../../widgets/dl/dl_brand.dart';

class ProgrammerHomePage extends StatefulWidget {
  final int userId;
  final String authorName;
  final String authorType;

  const ProgrammerHomePage({
    super.key,
    required this.userId,
    this.authorName = 'Programmer',
    this.authorType = 'Programmer',
  });

  @override
  State<ProgrammerHomePage> createState() => _ProgrammerHomePageState();
}

class _ProgrammerHomePageState extends State<ProgrammerHomePage> {
  int _currentIndex = 0;
  List<PostModel> _posts = [];
  String? _domain;  // feed filter; null shows every post
  List<UserSearchResult> _suggestedPeople = [];
  bool _isLoading = true;
  // Changes when a new set of posts arrives (first load, another domain), so the cards arrive again.
  int _feedRound = 0;
  String? _roundDomain;

  // ✅ الألوان صارت أزرق (للمبرمج)
  Color get primary => context.cs.primary;
  Color get primaryDark => context.cs.primary;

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
      SearchUsersPage(currentUserId: widget.userId, currentUserType: 'Programmer'),
      ProgrammerSavedPostsPage(userId: widget.userId, authorType: widget.authorType),
      ProgrammerDashboardPage(userId: widget.userId),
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
                DLTopBarAction(
                  icon: Icons.assignment_outlined,
                  label: tr('My applications'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MyApplicationsPage(userId: widget.userId)),
                  ),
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
            selectedItemColor: primary,
            unselectedItemColor: context.cs.onSurfaceVariant,
            selectedFontSize: DevLinkTokens.fontMicro,
            unselectedFontSize: DevLinkTokens.fontMicro,
            elevation: DevLinkTokens.elevationNone,
            items: [
              BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: tr('Home')),
              BottomNavigationBarItem(icon: const Icon(Icons.search_rounded), label: tr('Search')),
              BottomNavigationBarItem(icon: const Icon(Icons.bookmark_rounded), label: tr('Saved')),
              BottomNavigationBarItem(icon: const Icon(Icons.person_rounded), label: tr('Profile')),
            ],
          ),
        ),
      ),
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
        color: primary,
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
                child: Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                  decoration: BoxDecoration(
                    color: context.cs.primary,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                        decoration: BoxDecoration(
                          color: context.cs.surfaceContainerLowest.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        ),
                        child: Icon(Icons.work_rounded, color: context.cs.onPrimary, size: DevLinkTokens.iconLg),
                      ),
                      const SizedBox(width: DevLinkTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('Find projects'),
                              style: TextStyle(
                                fontSize: DevLinkTokens.fontBody,
                                fontWeight: FontWeight.w700,
                                color: context.cs.onPrimary,
                              ),
                            ),
                            const SizedBox(height: DevLinkTokens.space2xs),
                            Text(
                              tr('Browse open projects and submit proposals'),
                              style: TextStyle(
                                fontSize: DevLinkTokens.fontMicro,
                                color: context.cs.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
                      currentUserType: 'Programmer',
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
          decoration: BoxDecoration(
            color: context.cs.primary,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
          child: Column(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: context.cs.surfaceContainerLowest, width: 3),
                ),
                child: ClipOval(
                  child: OwnAvatarImage(
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.code_rounded,
                      color: context.cs.onPrimary,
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
                  color: context.cs.onPrimary,
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceXs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
                decoration: BoxDecoration(
                  color: context.cs.surfaceContainerLowest.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                ),
                child: Text(
                  tr('Programmer'),
                  style: TextStyle(
                    fontSize: DevLinkTokens.fontMicro,
                    fontWeight: FontWeight.w700,
                    color: context.cs.onPrimary,
                  ),
                ),
              ),
            ],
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
                    style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: textPrimary),
                  ),
                  Text(
                    tr(p.userType),
                    style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: accent, fontWeight: FontWeight.w700),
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
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.space3xl, horizontal: DevLinkTokens.spaceLg),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
            decoration: BoxDecoration(
              color: context.cs.primary.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.work_outline_rounded, size: DevLinkTokens.iconHero, color: context.cs.primary),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Text(
            tr(_domain == null ? 'No projects yet' : 'No projects in this domain yet'),
            style: TextStyle(fontSize: DevLinkTokens.fontTitle, fontWeight: FontWeight.w700, color: textPrimary),
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            tr('Check back soon for new opportunities!'),
            style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary),
          ),
        ],
      ),
    );
  }
}
