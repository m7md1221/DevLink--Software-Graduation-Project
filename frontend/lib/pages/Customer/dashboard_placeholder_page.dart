import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../services/media_url.dart';
import '../../widgets/sign_out_dialog.dart';
import '../../services/api_service.dart';
import '../../theme/theme_manager.dart';
import '../../widgets/theme_toggle.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class DashboardPlaceholderPage extends StatefulWidget {
  final int userId;

  const DashboardPlaceholderPage({
    super.key,
    required this.userId,
  });

  @override
  State<DashboardPlaceholderPage> createState() =>
      _DashboardPlaceholderPageState();
}

class _DashboardPlaceholderPageState
    extends State<DashboardPlaceholderPage>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;

  Color get primary => context.dl.success;
  Color get primaryDark => context.dl.success;
  Color get primaryDeep => context.dl.success;

  // ✅ نفس maxWidth المستخدم في AdminDashboardPage
  static const double maxWidth = 1200;

  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();
    _loadProfile();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final result = await ApiService.getCustomerProfile(widget.userId);

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (result.success) _profile = result.data;
    });
  }

  Future<void> _logout() async {
    // M2.12 (F10): ends the session on the server too; offers "all devices".
    await showSignOutDialog(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark
        ? context.cs.inverseSurface
        : context.dl.successC;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = isDark
        ? context.cs.surfaceContainerHigh
        : context.dl.success;
    final textSecondary = isDark
        ? context.cs.outline
        : context.cs.outline;
    final borderColor = isDark
        ? context.cs.outlineVariant
        : primary.withOpacity(0.15);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          
          Positioned(
            top: 200,
            left: -140,
            child: _glowCircle(
              300,
              primary.withOpacity(isDark ? 0.08 : 0.15),
            ),
          ),
          

          // ===== Content (Responsive + maxWidth) =====
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // ✅ نفس breakpoints الداشبورد
                final isDesktop = constraints.maxWidth > 1100;
                final isTablet = constraints.maxWidth > 700 &&
                    constraints.maxWidth <= 1100;

                final hPad = isDesktop ? 40.0 : 20.0;
                final vTop = isDesktop ? 32.0 : 12.0;
                final vBottom = isDesktop ? 60.0 : 30.0;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxWidth),
                    child: FadeTransition(
                      opacity: _fade,
                      child: SlideTransition(
                        position: _slide,
                        child: SingleChildScrollView(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            hPad,
                            vTop,
                            hPad,
                            vBottom,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTopBar(
                                isDark,
                                cardColor,
                                textPrimary,
                                textSecondary,
                                borderColor,
                                isDesktop: isDesktop,
                              ),
                              SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
                              _isLoading
                                  ? _buildLoading(isDark, cardColor)
                                  : _buildHeroCard(
                                      isDesktop: isDesktop,
                                    ),
                              SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
                              if (!_isLoading)
                                _buildStatsRow(
                                  isDark,
                                  isDesktop: isDesktop,
                                ),
                              SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
                              if (!_isLoading)
                                _buildInfoGrid(
                                  isDark,
                                  isDesktop: isDesktop,
                                ),
                              SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
                              _buildComingSoon(
                                isDesktop: isDesktop,
                              ),
                            ],
                          ),
                        ),
                      ),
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
  // TOP BAR — responsive
  // ============================================================
  Widget _buildTopBar(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor, {
    required bool isDesktop,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dashboard',
                style: TextStyle(
                  fontSize: isDesktop ? DevLinkTokens.fontDisplay : DevLinkTokens.fontHeadlineLarge,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: DevLinkTokens.space2xs),
              Text(
                'Welcome back 👋',
                style: TextStyle(
                  fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                  color: textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            ThemeToggle(
              themeManager: themeManager,
              compact: true,
            ),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Material(
              color: cardColor,
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              elevation: isDark ? 0 : 2,
              shadowColor: primary.withOpacity(0.2),
              child: InkWell(
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                onTap: _logout,
                child: Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(
                      color: borderColor,
                      width: 1.2,
                    ),
                  ),
                  child: Icon(
                    Icons.logout_rounded,
                    color: context.cs.error,
                    size: DevLinkTokens.iconMd,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // LOADING
  // ============================================================
  Widget _buildLoading(bool isDark, Color cardColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DevLinkTokens.space3xl),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        
      ),
      child: Center(
        child: CircularProgressIndicator(color: primary),
      ),
    );
  }

  // ============================================================
  // HERO CARD — responsive
  // ============================================================
  Widget _buildHeroCard({required bool isDesktop}) {
    final nickname = _profile?['nickname'] ?? 'User';
    final city = _profile?['city'] ?? '-';
    final hasImage = _profile?['hasImage'] == true;

    final avatarSize = isDesktop ? 104.0 : 86.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
      decoration: BoxDecoration(color: context.cs.surfaceContainerLowest, 
        
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        
      ),
      child: Stack(
        children: [
          
          

          Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: avatarSize,
                    height: avatarSize,
                    padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
                    decoration: BoxDecoration(color: context.cs.primary, 
                      shape: BoxShape.circle,
                      
                      
                    ),
                    child: ClipOval(
                      child: hasImage
                          ? Image.network(
                              MediaUrl.resolve(_profile?['avatarUrl'] as String?),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: context.cs.surfaceContainerLowest.withOpacity(0.2),
                                child: Icon(
                                  Icons.person_rounded,
                                  size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconXl,
                                  color: context.cs.onPrimary,
                                ),
                              ),
                            )
                          : Container(
                              color: context.cs.surfaceContainerLowest.withOpacity(0.2),
                              child: Icon(
                                Icons.person_rounded,
                                size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconXl,
                                color: context.cs.onPrimary,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
              SizedBox(width: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isDesktop ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                        fontWeight: FontWeight.w700,
                        color: context.cs.onPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: DevLinkTokens.spaceXs),
                    Text(
                      city,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                        color: context.cs.onPrimary.withOpacity(0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: DevLinkTokens.spaceSm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DevLinkTokens.spaceSm,
                        vertical: DevLinkTokens.spaceXs,
                      ),
                      decoration: BoxDecoration(
                        color: context.cs.surfaceContainerLowest.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        border: Border.all(
                          color: context.cs.surfaceContainerLowest.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_rounded,
                            size: DevLinkTokens.iconSm,
                            color: context.cs.onPrimary,
                          ),
                          SizedBox(width: DevLinkTokens.spaceXs),
                          Text(
                            'Customer',
                            style: TextStyle(
                              fontSize: DevLinkTokens.fontMicro,
                              fontWeight: FontWeight.w700,
                              color: context.cs.onPrimary,
                              letterSpacing: 0,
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
        ],
      ),
    );
  }

  // ============================================================
  // STATS ROW — responsive
  // ============================================================
  Widget _buildStatsRow(bool isDark, {required bool isDesktop}) {
    final phone = _profile?['phoneNumber'] ?? '-';
    final city = _profile?['city'] ?? '-';
    final country = _profile?['country'] ?? '-';

    return Row(
      children: [
        Expanded(
          child: _statCard(
            icon: Icons.phone_rounded,
            value: phone.length > 10
                ? '${phone.substring(0, 10)}...'
                : phone,
            label: 'Phone',
            color: context.cs.primary,
            isDark: isDark,
            isDesktop: isDesktop,
          ),
        ),
        SizedBox(width: isDesktop ? DevLinkTokens.spaceMd : DevLinkTokens.spaceSm),
        Expanded(
          child: _statCard(
            icon: Icons.location_city_rounded,
            value: city,
            label: 'City',
            color: context.dl.warning,
            isDark: isDark,
            isDesktop: isDesktop,
          ),
        ),
        SizedBox(width: isDesktop ? DevLinkTokens.spaceMd : DevLinkTokens.spaceSm),
        Expanded(
          child: _statCard(
            icon: Icons.public_rounded,
            value: country.length > 8
                ? '${country.substring(0, 8)}...'
                : country,
            label: 'Country',
            color: context.dl.success,
            isDark: isDark,
            isDesktop: isDesktop,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required bool isDark,
    required bool isDesktop,
  }) {
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = isDark
        ? context.cs.surfaceContainerHigh
        : context.dl.success;
    final textSecondary = isDark
        ? context.cs.outline
        : context.cs.outline;

    return Container(
      padding: EdgeInsets.symmetric(
        vertical: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg,
        horizontal: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceMd,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(
          color: color.withOpacity(isDark ? 0.3 : 0.15),
          width: 1.5,
        ),
        
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceSm : DevLinkTokens.spaceSm),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: isDesktop ? DevLinkTokens.iconMd : DevLinkTokens.iconSm),
          ),
          const SizedBox(height: DevLinkTokens.spaceSm),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: DevLinkTokens.space2xs),
          Text(
            label,
            style: TextStyle(
              fontSize: isDesktop ? DevLinkTokens.fontMicro : DevLinkTokens.fontMicro,
              color: textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFO GRID — responsive
  // ============================================================
  Widget _buildInfoGrid(bool isDark, {required bool isDesktop}) {
    final phone = _profile?['phoneNumber'] ?? '-';
    final city = _profile?['city'] ?? '-';
    final country = _profile?['country'] ?? '-';

    final textPrimary = isDark
        ? context.cs.surfaceContainerHigh
        : context.dl.success;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: DevLinkTokens.spaceXs, bottom: DevLinkTokens.spaceMd),
          child: Text(
            'Profile Information',
            style: TextStyle(
              fontSize: isDesktop ? DevLinkTokens.fontTitle : DevLinkTokens.fontBody,
              fontWeight: FontWeight.w700,
              color: textPrimary,
              letterSpacing: 0,
            ),
          ),
        ),
        _infoCard(
          icon: Icons.phone_rounded,
          label: 'Phone Number',
          value: phone,
          color: context.cs.primary,
          isDark: isDark,
          isDesktop: isDesktop,
        ),
        SizedBox(height: isDesktop ? DevLinkTokens.spaceMd : DevLinkTokens.spaceSm),
        _infoCard(
          icon: Icons.location_city_rounded,
          label: 'City / Village',
          value: city,
          color: context.dl.warning,
          isDark: isDark,
          isDesktop: isDesktop,
        ),
        SizedBox(height: isDesktop ? DevLinkTokens.spaceMd : DevLinkTokens.spaceSm),
        _infoCard(
          icon: Icons.public_rounded,
          label: 'Country',
          value: country,
          color: context.dl.success,
          isDark: isDark,
          isDesktop: isDesktop,
        ),
      ],
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required bool isDark,
    required bool isDesktop,
    Widget? trailing,
  }) {
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = isDark
        ? context.cs.surfaceContainerHigh
        : context.dl.success;
    final textSecondary = isDark
        ? context.cs.outline
        : context.cs.outline;
    final borderColor = isDark
        ? context.cs.outlineVariant
        : context.dl.successC;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg,
        vertical: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceMd,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
        
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceMd : DevLinkTokens.spaceSm),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            ),
            child: Icon(icon, color: color, size: isDesktop ? DevLinkTokens.iconMd : DevLinkTokens.iconSm),
          ),
          SizedBox(width: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontMicro : DevLinkTokens.fontMicro,
                    color: textSecondary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceXs),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  // ============================================================
  // COMING SOON — responsive
  // ============================================================
  Widget _buildComingSoon({required bool isDesktop}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceXl),
      decoration: BoxDecoration(color: context.cs.primary, 
        
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        
      ),
      child: Stack(
        children: [
          
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceSm : DevLinkTokens.spaceSm),
                    decoration: BoxDecoration(
                      color: context.cs.surfaceContainerLowest.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    ),
                    child: Icon(
                      Icons.rocket_launch_rounded,
                      color: context.cs.onPrimary,
                      size: isDesktop ? DevLinkTokens.iconMd : DevLinkTokens.iconSm,
                    ),
                  ),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Text(
                    'Coming Soon',
                    style: TextStyle(
                      fontSize: isDesktop ? DevLinkTokens.fontTitle : DevLinkTokens.fontBody,
                      fontWeight: FontWeight.w700,
                      color: context.cs.onPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              Text(
                'Browse services, place orders, and connect with programmers — all from your dashboard.',
                style: TextStyle(
                  fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
                  color: context.cs.onPrimary,
                  height: 1.55,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================
  Widget _glowCircle(double size, Color color) {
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