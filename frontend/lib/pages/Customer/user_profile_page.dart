import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../services/media_url.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import '../../services/engagement_service.dart';
import '../../widgets/dl/engagement_widgets.dart';
import '../../theme/theme_manager.dart';
import '../../widgets/theme_toggle.dart';
import 'widgets/post_card.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class UserProfilePage extends StatefulWidget {
  final int userId;
  final int currentUserId;
  final String authorName;
  final String authorType;

  const UserProfilePage({
    super.key,
    required this.userId,
    required this.currentUserId,
    required this.authorName,
    required this.authorType,
  });

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  UserPublicProfile? _profile;
  List<PostModel> _posts = [];
  List<UserSearchResult> _suggestedPeople = [];
  List<Map<String, dynamic>> _completed = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final profile = await PostService.getUserProfile(widget.userId);
    final posts = await PostService.getUserPosts(
      userId: widget.userId,
      currentUserId: widget.currentUserId,
    );
    
    final people = await PostService.searchUsers(query: 'a');
    final completed = profile?.userType == 'Programmer' ? await EngagementService.completedFor(widget.userId) : <Map<String, dynamic>>[];

    if (!mounted) return;
    setState(() {
      _completed = completed;
      _profile = profile;
      _posts = posts;
      _suggestedPeople = people.where((p) => p.userId != widget.userId).take(4).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;

    final isProg = _profile?.userType == 'Programmer';
    final accent = isProg ? context.cs.primary : context.dl.success;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: DevLinkTokens.elevationNone,
        leading: IconButton(tooltip: 'Back', 
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
        ),
        title: Text(
          'Profile',
          style: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: DevLinkTokens.fontTitle,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceMd),
            child: ThemeToggle(themeManager: themeManager, compact: true),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: context.cs.primary))
          : _profile == null
              ? Center(
                  child: Text(
                    'Profile not found',
                    style: TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontBodySmall),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth > 1100;
                    
                    if (!isDesktop) {
                      // 🟢 الموبايل والتابلت (عمود واحد)
                      return _buildMainContent(isDark, cardColor, textPrimary, textSecondary, borderColor, accent);
                    }

                    // 🟢 الديسكتوب (3 أعمدة)
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // يسار: About & Skills
                        SizedBox(
                          width: 280,
                          child: SingleChildScrollView(
                            padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm, DevLinkTokens.space3xl),
                            child: _buildLeftSidebar(cardColor, textPrimary, textSecondary, borderColor, accent),
                          ),
                        ),

                        // الوسط: المحتوى الرئيسي
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 750),
                              child: _buildMainContent(isDark, cardColor, textPrimary, textSecondary, borderColor, accent),
                            ),
                          ),
                        ),

                        // يمين: Suggested People & Communities
                        SizedBox(
                          width: 280,
                          child: SingleChildScrollView(
                            padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceSm, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.space3xl),
                            child: _buildRightSidebar(cardColor, textPrimary, textSecondary, borderColor, accent),
                          ),
                        ),
                      ],
                    );
                  },
                ),
    );
  }

  // ============================================================
  // MAIN CONTENT
  // ============================================================
  Widget _buildMainContent(bool isDark, Color cardColor, Color textPrimary, Color textSecondary, Color borderColor, Color accent) {
    return RefreshIndicator(
      color: accent,
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                _buildHeader(isDark, cardColor, textPrimary, textSecondary, borderColor, accent),
                const SizedBox(height: DevLinkTokens.spaceLg),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg),
                  child: _buildStatsRow(cardColor, textPrimary, textSecondary, borderColor, accent),
                ),
                const SizedBox(height: DevLinkTokens.spaceMd),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg),
                  child: _buildLocationRow(cardColor, textPrimary, textSecondary, borderColor),
                ),
                if (_completed.isNotEmpty) ...[
                  const SizedBox(height: DevLinkTokens.spaceLg),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg),
                    child: _buildCompleted(cardColor, textPrimary, textSecondary, borderColor, accent),
                  ),
                ],
                const SizedBox(height: DevLinkTokens.spaceLg),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg),
                  child: Row(
                    children: [
                      Container(width: 4, height: 18, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(DevLinkTokens.radiusXs))),
                      const SizedBox(width: DevLinkTokens.spaceSm),
                      Text('Posts', style: TextStyle(fontSize: DevLinkTokens.fontTitle, fontWeight: FontWeight.w700, color: textPrimary)),
                    ],
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceMd),
              ],
            ),
          ),
          if (_posts.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg),
                child: Container(
                  padding: const EdgeInsets.all(DevLinkTokens.space2xl),
                  decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd), border: Border.all(color: borderColor, width: 1.2)),
                  child: Column(
                    children: [
                      Icon(Icons.article_outlined, size: DevLinkTokens.iconHero, color: textSecondary.withOpacity(0.4)),
                      const SizedBox(height: DevLinkTokens.spaceMd),
                      Text('No posts yet', style: TextStyle(fontSize: DevLinkTokens.fontBody, fontWeight: FontWeight.w700, color: textSecondary)),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.space3xl),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => PostCard(
                    post: _posts[i],
                    currentUserId: widget.currentUserId,
                    currentUserType: widget.authorType,
                    onChanged: _load,
                  ),
                  childCount: _posts.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // The amount of each engagement stays private; only the outcome is public.
  Widget _buildCompleted(Color cardColor, Color textPrimary, Color textSecondary, Color borderColor, Color accent) {
    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd), border: Border.all(color: borderColor, width: 1.2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Completed engagements', style: TextStyle(fontSize: DevLinkTokens.fontBody, fontWeight: FontWeight.w700, color: textPrimary)),
          const SizedBox(height: DevLinkTokens.spaceSm),
          for (final c in _completed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceXs),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: DevLinkTokens.iconMd, color: accent),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c['projectTitle'] ?? '', style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary)),
                        Text('Completed ${formatWhen(c['completedAt'] as String?, withTime: false)}',
                            style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary)),
                      ],
                    ),
                  ),
                  Text(criteriaMetLabel(c['criteriaMet'] as int? ?? 0, c['criteriaTotal'] as int? ?? 0),
                      style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // LEFT SIDEBAR
  // ============================================================
  Widget _buildLeftSidebar(Color cardColor, Color textPrimary, Color textSecondary, Color borderColor, Color accent) {
    return Column(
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
                  Icon(Icons.info_outline_rounded, size: DevLinkTokens.iconSm, color: accent),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Text('About', style: TextStyle(fontSize: DevLinkTokens.fontBodySmall, fontWeight: FontWeight.w700, color: textPrimary)),
                ],
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              Text(
                _profile?.userType == 'Programmer' 
                    ? 'Passionate programmer specializing in ${_profile?.specialty ?? "software development"}. Always eager to learn and build great things.'
                    : 'Active member on DevLink. Looking for talented programmers to bring ideas to life.',
                style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary, height: 1.6),
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              if (_profile?.university != null)
                _aboutRow(Icons.school_rounded, 'Studied at ${_profile!.university!}', textPrimary),
              if (_profile?.linkedInUrl != null && _profile!.linkedInUrl!.isNotEmpty)
                _aboutRow(Icons.link_rounded, 'LinkedIn Profile', textPrimary),
            ],
          ),
        ),
      ],
    );
  }

  Widget _aboutRow(IconData icon, String text, Color textPrimary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
      child: Row(
        children: [
          Icon(icon, size: DevLinkTokens.iconSm, color: context.cs.onSurfaceVariant),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w600, color: textPrimary)),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RIGHT SIDEBAR
  // ============================================================
  Widget _buildRightSidebar(Color cardColor, Color textPrimary, Color textSecondary, Color borderColor, Color accent) {
    return Column(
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
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Text('People you may know', style: TextStyle(fontSize: DevLinkTokens.fontLabel, fontWeight: FontWeight.w700, color: textPrimary)),
                ],
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              if (_suggestedPeople.isEmpty)
                Text('No suggestions', style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary))
              else
                ..._suggestedPeople.map((p) => _personTile(p, textPrimary, textSecondary)),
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
              Row(
                children: [
                  Icon(Icons.groups_rounded, size: DevLinkTokens.iconSm, color: context.dl.warning),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Text('Communities', style: TextStyle(fontSize: DevLinkTokens.fontLabel, fontWeight: FontWeight.w700, color: textPrimary)),
                ],
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              _communityTile('Flutter Devs', '12K members', context.dl.success, textPrimary, textSecondary),
              _communityTile('.NET Community', '8K members', context.cs.primary, textPrimary, textSecondary),
              _communityTile('UI/UX Design', '5K members', context.dl.warning, textPrimary, textSecondary),
            ],
          ),
        ),
      ],
    );
  }

  Widget _personTile(UserSearchResult p, Color textPrimary, Color textSecondary) {
    final isProg = p.userType == 'Programmer';
    final color = isProg ? context.cs.primary : context.dl.success;
    return Padding(
      padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.12)),
            child: ClipOval(
              child: p.hasImage 
                ? Image.network(MediaUrl.resolve(p.avatarUrl), fit: BoxFit.cover)
                : Icon(isProg ? Icons.code_rounded : Icons.person_rounded, size: DevLinkTokens.iconSm, color: color),
            ),
          ),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nickname, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: textPrimary)),
                Text(p.userType, style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _communityTile(String title, String members, Color color, Color textPrimary, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
            child: Icon(Icons.groups_rounded, size: DevLinkTokens.iconSm, color: color),
          ),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: textPrimary)),
                Text(members, style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HEADER (Responsive)
  // ============================================================
  Widget _buildHeader(bool isDark, Color cardColor, Color textPrimary, Color textSecondary, Color borderColor, Color accent) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    
    return Container(
      margin: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, 0),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(color: borderColor, width: 1.2),
        
      ),
      child: Column(
        children: [
          Container(
            height: isMobile ? 100 : 120,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(DevLinkTokens.radiusMd)),
              color: accent,
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl, 0, isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl, isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(0, -40),
                  child: Container(
                    width: isMobile ? 80 : 90,
                    height: isMobile ? 80 : 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cardColor,
                      border: Border.all(color: cardColor, width: 4),
                    ),
                    child: ClipOval(
                      child: _profile!.hasImage
                          ? Image.network(MediaUrl.resolve(_profile!.avatarUrl), fit: BoxFit.cover)
                          : Icon(
                              _profile!.userType == 'Programmer' ? Icons.code_rounded : Icons.person_rounded,
                              color: accent,
                              size: isMobile ? 36 : 40,
                            ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _profile!.nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isMobile ? DevLinkTokens.fontTitleLarge : DevLinkTokens.fontTitleLarge,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          if (_profile!.isVerified == true) ...[
                            const SizedBox(width: DevLinkTokens.spaceXs),
                            Icon(Icons.verified_rounded, color: context.dl.success, size: DevLinkTokens.iconSm),
                          ],
                        ],
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXs),
                      Text(
                        _profile!.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceSm),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceXs),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          border: Border.all(color: accent.withOpacity(0.3)),
                        ),
                        child: Text(
                          _profile!.userType,
                          style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: accent),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STATS & INFO
  // ============================================================
  Widget _buildStatsRow(Color cardColor, Color textPrimary, Color textSecondary, Color borderColor, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceLg, horizontal: DevLinkTokens.spaceLg),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd), border: Border.all(color: borderColor, width: 1.2)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _statItem(Icons.article_rounded, '${_profile!.postCount}', 'Posts', accent, textPrimary, textSecondary),
          Container(width: 1, height: 40, color: borderColor),
          _statItem(Icons.work_rounded, _profile!.specialty ?? '-', 'Specialty', context.dl.warning, textPrimary, textSecondary),
        ],
      ),
    );
  }

  Widget _statItem(IconData icon, String value, String label, Color color, Color textPrimary, Color textSecondary) {
    return Column(
      children: [
        Icon(icon, color: color, size: DevLinkTokens.iconMd),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: DevLinkTokens.fontLabel, fontWeight: FontWeight.w700, color: textPrimary)),
        const SizedBox(height: DevLinkTokens.space2xs),
        Text(label, style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildLocationRow(Color cardColor, Color textPrimary, Color textSecondary, Color borderColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceMd, horizontal: DevLinkTokens.spaceLg),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd), border: Border.all(color: borderColor, width: 1.2)),
      child: Row(
        children: [
          Icon(Icons.location_on_rounded, size: DevLinkTokens.iconSm, color: textSecondary),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Text('${_profile!.city ?? 'Unknown'}, ${_profile!.country ?? 'Unknown'}', style: TextStyle(fontSize: DevLinkTokens.fontCaption, fontWeight: FontWeight.w600, color: textPrimary)),
        ],
      ),
    );
  }
}