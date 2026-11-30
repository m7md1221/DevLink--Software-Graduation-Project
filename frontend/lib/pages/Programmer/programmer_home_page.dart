import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:devlink/main.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import '../../services/media_url.dart';
import '../../widgets/own_avatar_image.dart';
import '../../widgets/sign_out_dialog.dart';
import '../../services/weather_service.dart';
import '../../services/location_service.dart'
    if (dart.library.html) '../../services/location_service_web.dart';
import '../../widgets/theme_toggle.dart';
import '../../widgets/notification_bell.dart';
import '../../theme/theme_manager.dart';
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

class _ProgrammerHomePageState extends State<ProgrammerHomePage>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  List<PostModel> _posts = [];
  List<UserSearchResult> _suggestedPeople = [];
  bool _isLoading = true;

  WeatherData? _weather;
  Timer? _clockTimer;
  DateTime _currentTime = DateTime.now();

  // ✅ الألوان صارت أزرق (للمبرمج)
  Color get primary => context.cs.primary;
  Color get primaryDark => context.cs.primary;

  List<Map<String, dynamic>> get _proTips => [
    {
      'icon': Icons.rocket_launch_rounded,
      'title': 'Apply fast',
      'desc': 'Submit proposals early to increase acceptance chances.',
      'color': context.dl.warning,
    },
    {
      'icon': Icons.star_rounded,
      'title': 'Build your rating',
      'desc': 'Deliver quality work to earn 5-star reviews.',
      'color': context.dl.success,
    },
    {
      'icon': Icons.verified_rounded,
      'title': 'Get verified',
      'desc': 'Upload certificates for the verified badge.',
      'color': context.cs.primary,
    },
  ];
  int _currentTipIndex = 0;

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
    WidgetsBinding.instance.addObserver(this);
    _loadFeed();
    _loadSuggestedPeople();
    _loadWeatherFromGps();

    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _currentTime = DateTime.now());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadWeatherFromGps();
    }
  }

  Future<void> _loadFeed() async {
    setState(() => _isLoading = true);
    final posts = await PostService.getFeed(userId: widget.userId);
    if (!mounted) return;
    setState(() {
      _posts = posts;
      _isLoading = false;
    });
  }

  Future<void> _loadSuggestedPeople() async {
    final people = await PostService.searchUsers(query: 'a');
    if (!mounted) return;
    setState(() {
      _suggestedPeople =
          people.where((p) => p.userId != widget.userId).take(5).toList();
    });
  }

  Future<void> _loadWeatherFromGps() async {
    try {
      final position = await LocationService.getCurrentPosition();
      if (position == null) {
        await _loadWeatherFromProfile();
        return;
      }
      final weather = await WeatherService.getWeatherByLocation(
        position.latitude,
        position.longitude,
      );
      if (weather != null) {
        if (mounted) setState(() => _weather = weather);
        return;
      } else {
        await _loadWeatherFromProfile();
      }
    } catch (e) {
      await _loadWeatherFromProfile();
    }
  }

  Future<void> _loadWeatherFromProfile() async {
    try {
      final weather = await WeatherService.getWeather(widget.userId);
      if (mounted && weather != null) {
        setState(() => _weather = weather);
      }
    } catch (e) {
      // ignore
    }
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final borderColor =
        context.cs.outlineVariant;

    final pages = [
      _buildFeedTab(),
      SearchUsersPage(currentUserId: widget.userId),
      ProgrammerSavedPostsPage(
          userId: widget.userId, authorType: widget.authorType),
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
                  label: 'Active work',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActiveWorkPage())),
                ),
                DLTopBarAction(
                  icon: Icons.assignment_outlined,
                  label: 'My applications',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MyApplicationsPage(userId: widget.userId)),
                  ),
                ),
              ],
            )
          : null,
      body: IndexedStack(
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
            unselectedItemColor:
                context.cs.onSurfaceVariant,
            selectedFontSize: DevLinkTokens.fontMicro,
            unselectedFontSize: DevLinkTokens.fontMicro,
            elevation: DevLinkTokens.elevationNone,
            items: const [
              BottomNavigationBarItem(
                  icon: Icon(Icons.home_rounded), label: 'Home'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.search_rounded), label: 'Search'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.bookmark_rounded), label: 'Saved'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.person_rounded), label: 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary =
        context.cs.onSurface;
    final textSecondary =
        context.cs.onSurfaceVariant;
    final borderColor =
        context.cs.outlineVariant;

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
                  padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm, DevLinkTokens.space3xl),
                  child: _buildLeftSidebar(
                      isDark, cardColor, textPrimary, textSecondary, borderColor),
                ),
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: feedWidth),
                  child: _buildFeedContent(
                      isDark, cardColor, textPrimary, textSecondary, borderColor),
                ),
              ),
            ),
            if (isDesktop)
              SizedBox(
                width: 300,
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceSm, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.space3xl),
                  child: _buildRightSidebar(
                      isDark, cardColor, textPrimary, textSecondary, borderColor),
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
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1100;

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: RefreshIndicator(
        color: primary,
        onRefresh: () async {
          await _loadFeed();
          await _loadWeatherFromGps();
        },
        child: CustomScrollView(
          physics:
              const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceMd),
                child: Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                  decoration: BoxDecoration(color: context.cs.primary, 
                    
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                        decoration: BoxDecoration(
                          color: context.cs.surfaceContainerLowest.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        ),
                        child: Icon(Icons.work_rounded,
                            color: context.cs.onPrimary, size: DevLinkTokens.iconLg),
                      ),
                      const SizedBox(width: DevLinkTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Find projects',
                              style: TextStyle(
                                fontSize: DevLinkTokens.fontBody,
                                fontWeight: FontWeight.w700,
                                color: context.cs.onPrimary,
                              ),
                            ),
                            SizedBox(height: DevLinkTokens.space2xs),
                            Text(
                              'Browse open projects and submit proposals',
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

            if (!isDesktop)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.spaceMd),
                  child: Container(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      border: Border.all(color: borderColor, width: 1.2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.location_on_rounded,
                                size: DevLinkTokens.iconSm, color: context.cs.primary),
                            const SizedBox(width: DevLinkTokens.spaceXs),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _weather?.city ?? "Loading...",
                                  style: TextStyle(
                                      fontSize: DevLinkTokens.fontLabel,
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary),
                                ),
                                Text(
                                  _weather?.weatherText ?? "Waiting for GPS...",
                                  style: TextStyle(
                                      fontSize: DevLinkTokens.fontMicro, color: textSecondary),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              _weather?.weatherIcon ?? "⏳",
                              style: const TextStyle(fontSize: DevLinkTokens.fontHeadlineLarge),
                            ),
                            const SizedBox(width: DevLinkTokens.spaceSm),
                            Text(
                              _weather != null
                                  ? '${_weather!.temperature.round()}°C'
                                  : '--°C',
                              style: TextStyle(
                                  fontSize: DevLinkTokens.fontHeadline,
                                  fontWeight: FontWeight.w700,
                                  color: primary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (_isLoading)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: DevLinkTokens.space3xl),
                  child: Center(
                      child: CircularProgressIndicator(color: context.cs.primary)),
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
                    (_, i) => PostCard(
                      post: _posts[i],
                      currentUserId: widget.userId,
                      currentUserType: 'Programmer',
                      onChanged: _loadFeed,
                      onOpenProfile: () => _openProfile(_posts[i].userId),
                    ),
                    childCount: _posts.length,
                  ),
                ),
              ),
          ],
        ),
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
          decoration: BoxDecoration(color: context.cs.primary, 
            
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
                padding:
                    const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
                decoration: BoxDecoration(
                  color: context.cs.surfaceContainerLowest.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                ),
                child: Text(
                  'Programmer',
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(_proTips[_currentTipIndex]['icon'] as IconData,
                          size: DevLinkTokens.iconSm,
                          color: _proTips[_currentTipIndex]['color'] as Color),
                      const SizedBox(width: DevLinkTokens.spaceXs),
                      Text(
                        'Pro tip',
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontCaption,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _currentTipIndex =
                            (_currentTipIndex + 1) % _proTips.length;
                      });
                    },
                    child: Icon(Icons.refresh_rounded,
                        size: DevLinkTokens.iconSm, color: textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              Text(
                _proTips[_currentTipIndex]['title'] as String,
                style: TextStyle(
                  fontSize: DevLinkTokens.fontLabel,
                  fontWeight: FontWeight.w700,
                  color: _proTips[_currentTipIndex]['color'] as Color,
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceXs),
              Text(
                _proTips[_currentTipIndex]['desc'] as String,
                style: TextStyle(
                    fontSize: DevLinkTokens.fontMicro, color: textSecondary, height: 1.5),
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
                  Icon(Icons.people_alt_rounded,
                      size: DevLinkTokens.iconSm, color: context.cs.primary),
                  const SizedBox(width: DevLinkTokens.spaceXs),
                  Text(
                    'Suggested people',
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
                  'No suggestions',
                  style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary),
                )
              else
                ..._suggestedPeople.map(
                    (p) => _suggestedPersonTile(p, textPrimary, textSecondary)),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded,
                          size: DevLinkTokens.iconSm, color: context.cs.primary),
                      const SizedBox(width: DevLinkTokens.spaceXs),
                      Text(
                        _weather?.city ?? "Loading...",
                        style: TextStyle(
                            fontSize: DevLinkTokens.fontCaption,
                            fontWeight: FontWeight.w700,
                            color: textPrimary),
                      ),
                    ],
                  ),
                  Text(
                    _weather?.weatherIcon ?? "⏳",
                    style: const TextStyle(fontSize: DevLinkTokens.fontHeadline),
                  ),
                ],
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_currentTime.hour.toString().padLeft(2, '0')}:${_currentTime.minute.toString().padLeft(2, '0')}',
                        style: TextStyle(
                            fontSize: DevLinkTokens.fontDisplay,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                            letterSpacing: 0),
                      ),
                      Text(
                        _weather?.weatherText ?? "Waiting for GPS...",
                        style:
                            TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _weather != null
                            ? '${_weather!.temperature.round()}°C'
                            : '--°C',
                        style: TextStyle(
                            fontSize: DevLinkTokens.fontHeadlineLarge,
                            fontWeight: FontWeight.w700,
                            color: primary),
                      ),
                      Text(
                        _weather != null
                            ? '${_weather!.windSpeed.round()} km/h'
                            : '-- km/h',
                        style:
                            TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _suggestedPersonTile(
      UserSearchResult p, Color textPrimary, Color textSecondary) {
    final isProg = p.userType == 'Programmer';
    final accent =
        isProg ? context.cs.primary : context.dl.success;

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
                color: accent.withOpacity(0.12),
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
                        color: textPrimary),
                  ),
                  Text(
                    p.userType,
                    style: TextStyle(
                        fontSize: DevLinkTokens.fontMicro,
                        color: accent,
                        fontWeight: FontWeight.w700),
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
              color: context.cs.primary.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.work_outline_rounded,
                size: DevLinkTokens.iconHero, color: context.cs.primary),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Text(
            'No projects yet',
            style: TextStyle(
                fontSize: DevLinkTokens.fontTitle,
                fontWeight: FontWeight.w700,
                color: textPrimary),
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            'Check back soon for new opportunities!',
            style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary),
          ),
        ],
      ),
    );
  }
}