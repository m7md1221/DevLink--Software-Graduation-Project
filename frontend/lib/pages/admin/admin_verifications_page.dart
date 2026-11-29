import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../services/media_url.dart';
import '../../services/api_service.dart';
import '../../theme/theme_manager.dart';
import '../../widgets/theme_toggle.dart';
import 'admin_verification_details_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class AdminVerificationsPage extends StatefulWidget {
  const AdminVerificationsPage({super.key});

  @override
  State<AdminVerificationsPage> createState() =>
      _AdminVerificationsPageState();
}

class _AdminVerificationsPageState
    extends State<AdminVerificationsPage> {
  Color get primary => context.cs.primary;
  Color get accentGreen => context.dl.success;
  Color get accentAmber => context.dl.warning;

  // ✅ نفس maxWidth المستخدم في AdminDashboardPage
  static const double maxWidth = 1200;

  List<dynamic> _allProgrammers = [];
  List<dynamic> _filtered = [];
  bool _isLoading = true;

  String _searchQuery = '';
  String _filter = 'All';

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProgrammers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProgrammers() async {
    setState(() => _isLoading = true);

    final result = await ApiService.getProgrammersForVerification();

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (result.success) {
        _allProgrammers = result.data?['programmers'] ?? [];
        _applyFilters();
      }
    });
  }

  void _applyFilters() {
    final q = _searchQuery.trim().toLowerCase();

    _filtered = _allProgrammers.where((p) {
      final isVerified = p['isVerified'] == true;

      if (_filter == 'Pending' && isVerified) return false;
      if (_filter == 'Verified' && !isVerified) return false;

      if (q.isEmpty) return true;

      final nickname = (p['nickname'] ?? '').toString().toLowerCase();
      final email = (p['email'] ?? '').toString().toLowerCase();
      final specialty = (p['specialty'] ?? '').toString().toLowerCase();

      return nickname.contains(q) ||
          email.contains(q) ||
          specialty.contains(q);
    }).toList();
  }

  void _onSearchChanged(String v) {
    setState(() {
      _searchQuery = v;
      _applyFilters();
    });
  }

  void _onFilterChanged(String f) {
    setState(() {
      _filter = f;
      _applyFilters();
    });
  }

  Future<void> _openDetails(Map<String, dynamic> programmer) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminVerificationDetailsPage(
          programmer: programmer,
        ),
      ),
    );

    if (changed == true) _loadProgrammers();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = isDark
        ? context.cs.surfaceContainerHigh
        : context.dl.success;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final iconColor = context.cs.onSurface;
    final inputFill = context.cs.surface;

    return Scaffold(
      body: Stack(
        children: [
          // ===== Background Gradient =====
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(color: context.cs.surface, 
              
            ),
          ),

          // ===== Glow Circles =====
          
          

          // ===== Content (Responsive + maxWidth) =====
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // ✅ نفس breakpoints الداشبورد
                final isDesktop = constraints.maxWidth > 1100;
                final isTablet = constraints.maxWidth > 700 &&
                    constraints.maxWidth <= 1100;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxWidth),
                    child: Column(
                      children: [
                        _buildAppBar(
                          isDark,
                          cardColor,
                          textPrimary,
                          textSecondary,
                          borderColor,
                          iconColor,
                          isDesktop: isDesktop,
                        ),
                        _buildSearchAndFilter(
                          isDark,
                          cardColor,
                          textPrimary,
                          textSecondary,
                          inputFill,
                          isDesktop: isDesktop,
                        ),
                        const SizedBox(height: DevLinkTokens.spaceSm),
                        Expanded(
                          child: _buildBody(
                            isDark,
                            cardColor,
                            textPrimary,
                            textSecondary,
                            isDesktop: isDesktop,
                            isTablet: isTablet,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // APP BAR (مع ThemeToggle) — responsive
  // ============================================================
  Widget _buildAppBar(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
    Color iconColor, {
    required bool isDesktop,
  }) {
    final hPad = isDesktop ? 40.0 : 20.0;
    final vTop = isDesktop ? 24.0 : 16.0;
    final vBottom = isDesktop ? 16.0 : 12.0;

    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(hPad, vTop, hPad, vBottom),
      child: Row(
        children: [
          Material(
            color: cardColor,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            elevation: isDark ? 0 : 2,
            child: InkWell(
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  border: Border.all(
                    color: borderColor,
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: iconColor,
                  size: DevLinkTokens.iconMd,
                ),
              ),
            ),
          ),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'User Verification',
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.space2xs),
                Text(
                  'Review CVs and verify programmers',
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          ThemeToggle(
            themeManager: themeManager,
            compact: true,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SEARCH + FILTER — responsive
  // ============================================================
  Widget _buildSearchAndFilter(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color inputFill, {
    required bool isDesktop,
  }) {
    final hPad = isDesktop ? 40.0 : 20.0;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: hPad),
      padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceMd),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            style: TextStyle(
              fontSize: DevLinkTokens.fontLabel,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Search by name, email, or specialty...',
              hintStyle: TextStyle(
                color: textSecondary,
                fontSize: DevLinkTokens.fontCaption,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: context.dl.success,
                size: DevLinkTokens.iconMd,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(tooltip: 'Close', 
                      icon: Icon(
                        Icons.close_rounded,
                        size: DevLinkTokens.iconSm,
                        color: textSecondary,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: inputFill,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: DevLinkTokens.spaceMd,
                vertical: DevLinkTokens.spaceMd,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                borderSide: BorderSide(
                  color: context.dl.success,
                  width: 1.8,
                ),
              ),
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip('All', 'All', isDark),
                const SizedBox(width: DevLinkTokens.spaceSm),
                _filterChip('Pending', 'Pending', isDark),
                const SizedBox(width: DevLinkTokens.spaceSm),
                _filterChip('Verified', 'Verified', isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label, bool isDark) {
    final selected = _filter == value;

    Color color;
    IconData icon;

    switch (value) {
      case 'Pending':
        color = accentAmber;
        icon = Icons.pending_rounded;
        break;
      case 'Verified':
        color = accentGreen;
        icon = Icons.verified_rounded;
        break;
      default:
        color = primary;
        icon = Icons.list_rounded;
    }

    return InkWell(
      onTap: () => _onFilterChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: DevLinkTokens.spaceMd,
          vertical: DevLinkTokens.spaceSm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? color
              : color.withOpacity(isDark ? 0.20 : 0.10),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusFull),
          border: Border.all(
            color: selected ? color : color.withOpacity(0.25),
            width: 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: DevLinkTokens.iconSm,
              color: selected ? context.cs.onPrimary : color,
            ),
            const SizedBox(width: DevLinkTokens.spaceXs),
            Text(
              label,
              style: TextStyle(
                fontSize: DevLinkTokens.fontMicro,
                fontWeight: FontWeight.w700,
                color: selected ? context.cs.onPrimary : color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BODY — responsive
  // ============================================================
  Widget _buildBody(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary, {
    required bool isDesktop,
    required bool isTablet,
  }) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.dl.success),
      );
    }

    if (_filtered.isEmpty) {
      return _buildEmpty(textPrimary, textSecondary);
    }

    // ✅ padding متغير حسب حجم الشاشة
    final hPad = isDesktop ? 40.0 : 20.0;
    final bottomPad = isDesktop ? 60.0 : 30.0;

    return RefreshIndicator(
      color: accentGreen,
      onRefresh: _loadProgrammers,
      child: ListView.builder(
        padding: EdgeInsetsDirectional.fromSTEB(hPad, DevLinkTokens.spaceSm, hPad, bottomPad),
        itemCount: _filtered.length,
        itemBuilder: (context, i) {
          return _buildCard(
            _filtered[i],
            isDark,
            cardColor,
            textPrimary,
            textSecondary,
            isDesktop: isDesktop,
          );
        },
      ),
    );
  }

  Widget _buildCard(
    Map<String, dynamic> p,
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary, {
    required bool isDesktop,
  }) {
    final userId = p['userId'] ?? 0;
    final nickname = p['nickname'] ?? 'User';
    final email = p['email'] ?? '';
    final specialty = p['specialty'] ?? '-';
    final university = p['university'] ?? '-';
    final isVerified = p['isVerified'] == true;
    final hasImage = p['hasImage'] == true;
    final hasCV = p['hasCV'] == true;
    final hasCertificate = p['hasCertificate'] == true;

    final statusColor = isVerified ? accentGreen : accentAmber;
    final avatarSize = isDesktop ? 64.0 : 56.0;

    return InkWell(
      onTap: () => _openDetails(p),
      child: Container(
        margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
        padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          border: Border.all(
            color: statusColor.withOpacity(isDark ? 0.3 : 0.20),
            width: 1.5,
          ),
          
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: avatarSize,
                  height: avatarSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: statusColor,
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: hasImage
                        ? Image.network(
                            MediaUrl.resolve(p['avatarUrl'] as String?),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _avatarFallback(statusColor),
                          )
                        : _avatarFallback(statusColor),
                  ),
                ),
                SizedBox(width: isDesktop ? DevLinkTokens.spaceMd : DevLinkTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: DevLinkTokens.spaceSm,
                              vertical: DevLinkTokens.spaceXs,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isVerified
                                      ? Icons.verified_rounded
                                      : Icons.pending_rounded,
                                  size: 11,
                                  color: statusColor,
                                ),
                                const SizedBox(width: DevLinkTokens.spaceXs),
                                Text(
                                  isVerified ? 'Verified' : 'Pending',
                                  style: TextStyle(
                                    fontSize: DevLinkTokens.fontMicro,
                                    fontWeight: FontWeight.w700,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXs),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXs),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _miniTag(
                            Icons.workspace_premium_outlined,
                            specialty,
                            context.cs.primary,
                          ),
                          if (hasCV)
                            _miniTag(
                              Icons.description_outlined,
                              'CV',
                              context.cs.primary,
                            ),
                          if (hasCertificate)
                            _miniTag(
                              Icons.verified_outlined,
                              'Cert',
                              context.dl.success,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: DevLinkTokens.spaceXs),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: DevLinkTokens.iconSm,
                  color: textSecondary,
                ),
              ],
            ),
            const SizedBox(height: DevLinkTokens.spaceSm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DevLinkTokens.spaceMd,
                vertical: DevLinkTokens.spaceSm,
              ),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.school_outlined,
                    size: DevLinkTokens.iconSm,
                    color: textSecondary,
                  ),
                  const SizedBox(width: DevLinkTokens.spaceXs),
                  Expanded(
                    child: Text(
                      university,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: DevLinkTokens.fontMicro,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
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

  Widget _avatarFallback(Color color) {
    return Container(
      color: color.withOpacity(0.12),
      child: Icon(
        Icons.person_rounded,
        color: color,
        size: DevLinkTokens.iconLg,
      ),
    );
  }

  Widget _miniTag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DevLinkTokens.spaceXs,
        vertical: DevLinkTokens.space2xs,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: DevLinkTokens.iconSm, color: color),
          const SizedBox(width: DevLinkTokens.spaceXs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 70),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: DevLinkTokens.fontMicro,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(Color textPrimary, Color textSecondary) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
            decoration: BoxDecoration(
              color: accentGreen.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_user_outlined,
              size: DevLinkTokens.iconHero,
              color: accentGreen,
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Text(
            'No Programmers Found',
            style: TextStyle(
              fontSize: DevLinkTokens.fontBody,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            'Try adjusting your search or filters',
            style: TextStyle(
              fontSize: DevLinkTokens.fontCaption,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}