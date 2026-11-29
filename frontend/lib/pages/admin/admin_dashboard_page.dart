
import 'dart:ui';
import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../widgets/sign_out_dialog.dart';
import '../../theme/theme_manager.dart';
import '../../widgets/theme_toggle.dart';
import 'admin_users_page.dart';
import 'admin_posts_page.dart';
import 'admin_verifications_page.dart';
import 'admin_add_admin_page.dart';
import 'admin_support_page.dart';
import 'admin_statistics_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class AdminDashboardPage extends StatefulWidget {
  final int userId;

  const AdminDashboardPage({
    super.key,
    required this.userId,
  });

  @override
  State<AdminDashboardPage> createState() =>
      _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage>
    with SingleTickerProviderStateMixin {
  Color get primary => context.cs.primary;
  Color get violet => context.cs.primary;
  Color get green => context.dl.success;
  Color get amber => context.dl.warning;
  Color get pink => context.cs.tertiary;
  Color get cyan => context.cs.primary;

  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    // M2.12 (F10): ends the session on the server too; offers "all devices".
    await showSignOutDialog(context);
  }

  void _navigate(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? context.cs.surface
          : context.cs.surface,
      body: Stack(
        children: [
          Positioned.fill(
            child: _buildBackground(isDark),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final horizontalPadding =
                        width < 600 ? 16.0 : 28.0;

                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 1440,
                        ),
                        child: CustomScrollView(
                          physics:
                              const BouncingScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  horizontalPadding,
                                  DevLinkTokens.spaceLg,
                                  horizontalPadding,
                                  0,
                                ),
                                child: _buildTopBar(isDark),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  horizontalPadding,
                                  DevLinkTokens.spaceXl,
                                  horizontalPadding,
                                  0,
                                ),
                                child: _buildHero(
                                  isDark,
                                  width,
                                ),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  horizontalPadding,
                                  DevLinkTokens.spaceXl,
                                  horizontalPadding,
                                  0,
                                ),
                                child: _buildSectionHeading(
                                  isDark,
                                ),
                              ),
                            ),
                            SliverPadding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                horizontalPadding,
                                DevLinkTokens.spaceLg,
                                horizontalPadding,
                                DevLinkTokens.space2xl,
                              ),
                              sliver: SliverLayoutBuilder(
                                builder: (context, sliver) {
                                  final availableWidth =
                                      sliver.crossAxisExtent;

                                  final columns =
                                      availableWidth >= 1100
                                          ? 3
                                          : availableWidth >= 650
                                              ? 2
                                              : 1;

                                  return SliverGrid(
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 16,
                                      mainAxisExtent:
                                          columns == 1
                                              ? 116
                                              : 156,
                                    ),
                                    delegate:
                                        SliverChildListDelegate(
                                      _buildCards(isDark),
                                    ),
                                  );
                                },
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  horizontalPadding,
                                  0,
                                  horizontalPadding,
                                  DevLinkTokens.spaceXl,
                                ),
                                child: _buildFooter(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground(bool isDark) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _GridPainter(
              color: isDark
                  ? context.cs.surfaceContainerLowest.withOpacity(0.025)
                  : context.cs.outline
                      .withOpacity(0.045),
            ),
          ),
        ),
        
        
      ],
    );
  }

  Widget _orb(double size, Color color) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: 90,
        sigmaY: 90,
      ),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildTopBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DevLinkTokens.spaceLg,
        vertical: DevLinkTokens.spaceMd,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? context.cs.surface.withOpacity(0.94)
            : context.cs.surfaceContainerLowest.withOpacity(0.94),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(
          color: isDark
              ? context.cs.surfaceContainerLowest.withOpacity(0.07)
              : context.cs.outlineVariant,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 400;

          return Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: context.cs.primary, 
                  
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  
                ),
                child: Icon(
                  Icons.hub_rounded,
                  color: context.cs.onPrimary,
                  size: DevLinkTokens.iconLg,
                ),
              ),
              const SizedBox(width: DevLinkTokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DevLink',
                      style: TextStyle(
                        fontSize: DevLinkTokens.fontTitleLarge,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        color: isDark
                            ? context.cs.onPrimary
                            : context.cs.onSurface,
                      ),
                    ),
                    if (!compact)
                      Text(
                        'ADMINISTRATION PORTAL',
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          letterSpacing: 0,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? context.cs.onPrimary
                              : context.cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              ThemeToggle(
                themeManager: themeManager,
                compact: true,
              ),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Tooltip(
                message: 'Logout',
                child: Material(
                  color: context.cs.error
                      .withOpacity(0.10),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  child: InkWell(
                    onTap: _logout,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.logout_rounded,
                        color: context.cs.error,
                        size: DevLinkTokens.iconMd,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHero(bool isDark, double width) {
    final compact = width < 700;

    return Container(
      padding: EdgeInsets.all(compact ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl),
      decoration: BoxDecoration(color: context.cs.primary, 
        
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusFull),
        
      ),
      child: Stack(
        children: [
          
          Positioned(
            right: compact ? 0 : 30,
            bottom: -25,
            child: Icon(
              Icons.code_rounded,
              size: compact ? DevLinkTokens.iconHero : DevLinkTokens.iconHero,
              color: context.cs.onPrimary.withOpacity(0.06),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: DevLinkTokens.spaceMd,
                  vertical: DevLinkTokens.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: context.cs.surfaceContainerLowest.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusFull),
                  border: Border.all(
                    color: context.cs.surfaceContainerLowest.withOpacity(0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shield_rounded,
                      color: context.cs.onPrimary,
                      size: DevLinkTokens.iconSm,
                    ),
                    SizedBox(width: DevLinkTokens.spaceSm),
                    Text(
                      'ADMIN CONTROL CENTER',
                      style: TextStyle(
                        color: context.cs.onPrimary,
                        fontSize: DevLinkTokens.fontMicro,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceXl),
              Text(
                'Welcome back, Admin',
                style: TextStyle(
                  fontSize: compact ? DevLinkTokens.fontHeadlineLarge : DevLinkTokens.fontDisplay,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: context.cs.onPrimary,
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceMd),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 510,
                ),
                child: Text(
                  'Your platform, your control. Manage users, '
                  'review projects and keep DevLink running smoothly.',
                  style: TextStyle(
                    fontSize: compact ? DevLinkTokens.fontCaption : DevLinkTokens.fontBodySmall,
                    height: 1.7,
                    color: context.cs.onPrimary.withOpacity(0.83),
                  ),
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceXl),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _heroPill(
                    Icons.bolt_rounded,
                    'Platform management',
                  ),
                  _heroPill(
                    Icons.verified_user_rounded,
                    'Admin access',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroPill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DevLinkTokens.spaceMd,
        vertical: DevLinkTokens.spaceSm,
      ),
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerLowest.withOpacity(0.12),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: context.cs.onPrimary, size: DevLinkTokens.iconSm),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Text(
            label,
            style: TextStyle(
              color: context.cs.onPrimary,
              fontSize: DevLinkTokens.fontMicro,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(bool isDark) {
    return Row(
      children: [
        Container(
          width: 5,
          height: 34,
          decoration: BoxDecoration(
            color: primary,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
        ),
        const SizedBox(width: DevLinkTokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Workspace',
                style: TextStyle(
                  fontSize: DevLinkTokens.fontTitleLarge,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                  color: isDark
                      ? context.cs.onPrimary
                      : context.cs.onSurface,
                ),
              ),
              const SizedBox(height: DevLinkTokens.spaceXs),
              Text(
                'Everything you need, in one place.',
                style: TextStyle(
                  fontSize: DevLinkTokens.fontMicro,
                  color: isDark
                      ? context.cs.onPrimary
                      : context.cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DevLinkTokens.spaceMd,
            vertical: DevLinkTokens.spaceSm,
          ),
          decoration: BoxDecoration(
            color: primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.dashboard_customize_rounded,
                color: primary,
                size: DevLinkTokens.iconSm,
              ),
              SizedBox(width: DevLinkTokens.spaceXs),
              Text(
                '6 modules',
                style: TextStyle(
                  color: primary,
                  fontSize: DevLinkTokens.fontMicro,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCards(bool isDark) {
    return [
      _moduleCard(
        title: 'User Management',
        subtitle: 'Manage platform accounts',
        description: 'Users & roles',
        icon: Icons.people_alt_rounded,
        color: primary,
        isDark: isDark,
        onTap: () => _navigate(const AdminUsersPage()),
        number: '01',
      ),
      _moduleCard(
        title: 'Posts Management',
        subtitle: 'Review project requests',
        description: 'Posts & moderation',
        icon: Icons.article_rounded,
        color: amber,
        isDark: isDark,
        onTap: () => _navigate(const AdminPostsPage()),
        number: '02',
      ),
      _moduleCard(
        title: 'Verifications',
        subtitle: 'Review programmer profiles',
        description: 'Verification center',
        icon: Icons.verified_user_rounded,
        color: green,
        isDark: isDark,
        onTap: () =>
            _navigate(const AdminVerificationsPage()),
        number: '03',
      ),
      _moduleCard(
        title: 'Support Center',
        subtitle: 'Manage support requests',
        description: 'Tickets & assistance',
        icon: Icons.support_agent_rounded,
        color: cyan,
        isDark: isDark,
        onTap: () => _navigate(const AdminSupportPage()),
        number: '04',
      ),
      _moduleCard(
        title: 'Statistics',
        subtitle: 'Explore platform insights',
        description: 'Reports & analytics',
        icon: Icons.insights_rounded,
        color: pink,
        isDark: isDark,
        onTap: () =>
            _navigate(const AdminStatisticsPage()),
        number: '05',
      ),
      _moduleCard(
        title: 'Add Administrator',
        subtitle: 'Create an admin account',
        description: 'Access management',
        icon: Icons.admin_panel_settings_rounded,
        color: violet,
        isDark: isDark,
        onTap: () =>
            _navigate(const AdminAddAdminPage()),
        number: '06',
      ),
    ];
  }

  Widget _moduleCard({
    required String title,
    required String subtitle,
    required String description,
    required IconData icon,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
    required String number,
  }) {
    return _ModuleCard(
      title: title,
      subtitle: subtitle,
      description: description,
      icon: icon,
      color: color,
      isDark: isDark,
      number: number,
      onTap: onTap,
    );
  }

  Widget _buildFooter(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: isDark
            ? context.cs.surface
            : context.cs.surfaceContainerLowest.withOpacity(0.85),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(
          color: isDark
              ? context.cs.surfaceContainerLowest.withOpacity(0.06)
              : context.cs.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.hub_rounded,
            color: primary,
            size: DevLinkTokens.iconMd,
          ),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Expanded(
            child: Text(
              'DevLink Administration',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: DevLinkTokens.fontMicro,
                color: isDark
                    ? context.cs.onPrimary
                    : context.cs.onSurface,
              ),
            ),
          ),
          Text(
            'CONTROL PANEL',
            style: TextStyle(
              fontSize: DevLinkTokens.fontMicro,
              letterSpacing: 0,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? context.cs.onPrimary
                  : context.cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final bool isDark;
  final String number;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.isDark,
    required this.number,
    required this.onTap,
  });

  @override
  State<_ModuleCard> createState() => _ModuleCardState();
}

class _ModuleCardState extends State<_ModuleCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final color = widget.color;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.translationValues(
          0,
          _hovered ? -4 : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: isDark
              ? context.cs.surface
              : context.cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          border: Border.all(
            color: _hovered
                ? color.withOpacity(0.55)
                : isDark
                    ? context.cs.surfaceContainerLowest.withOpacity(0.07)
                    : context.cs.outlineVariant,
            width: 1.2,
          ),
          
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            child: Padding(
              padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontal =
                      constraints.maxWidth < 450;

                  return Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: color.withOpacity(
                            isDark ? 0.16 : 0.10,
                          ),
                          borderRadius:
                              BorderRadius.circular(DevLinkTokens.radiusMd),
                        ),
                        child: Icon(
                          widget.icon,
                          size: DevLinkTokens.iconLg,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: DevLinkTokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: horizontal ? DevLinkTokens.fontLabel : DevLinkTokens.fontBody,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                color: isDark
                                    ? context.cs.onPrimary
                                    : context.cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: DevLinkTokens.spaceXs),
                            Text(
                              widget.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: DevLinkTokens.fontMicro,
                                height: 1.4,
                                color: isDark
                                    ? context.cs.onPrimary
                                    : context.cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: DevLinkTokens.spaceSm),
                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: DevLinkTokens.spaceXs),
                                Flexible(
                                  child: Text(
                                    widget.description,
                                    maxLines: 1,
                                    overflow:
                                        TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: DevLinkTokens.fontMicro,
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: DevLinkTokens.spaceSm),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isDark
                              ? context.cs.surfaceContainerLowest.withOpacity(0.04)
                              : context.cs.surface,
                          borderRadius:
                              BorderRadius.circular(DevLinkTokens.radiusMd),
                        ),
                        child: Icon(
                          _hovered
                              ? Icons.arrow_forward_rounded
                              : Icons.chevron_right_rounded,
                          color: _hovered
                              ? color
                              : isDark
                                  ? context.cs.onPrimary
                                  : context.cs.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color color;

  const _GridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    const spacing = 44.0;

    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }

    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
