import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../theme/theme_manager.dart';
import '../../widgets/theme_toggle.dart';
import '../../widgets/dl/dl_top_bar.dart';
import 'login_page.dart';
import 'signup_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _entranceController;

  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<Offset> _headerSlide;
  late Animation<double> _headerFade;
  late Animation<Offset> _cardsSlide;
  late Animation<double> _cardsFade;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _logoScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.4, curve: Curves.elasticOut),
      ),
    );

    _logoFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
    );

    _headerSlide = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.2, 0.6, curve: Curves.easeOutCubic),
      ),
    );

    _headerFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.2, 0.6, curve: Curves.easeOut),
    );

    _cardsSlide = Tween<Offset>(
      begin: const Offset(0.1, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _cardsFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
    );

    _entranceController.forward();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && mounted) {
      _entranceController.reset();
      _entranceController.forward();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> openLoginWithLoading(BuildContext context, String userType) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: context.cs.shadow.withOpacity(0.7),
      builder: (dialogContext) => _LoadingOverlay(userType: userType),
    );

    await Future.delayed(const Duration(milliseconds: 1600));

    if (mounted) {
      Navigator.of(context).pop();
      Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (context, animation, secondaryAnimation) =>
              LoginPage(userType: userType),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.05, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
                child: child,
              ),
            );
          },
        ),
      );
    }
  }

  void openSignUp(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const SignUpPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                ),
              ),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Respect reduced motion: show the final frame at once.
    if (MediaQuery.maybeDisableAnimationsOf(context) == true && _entranceController.value < 1) {
      _entranceController.value = 1;
    }
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(context.gutter, DevLinkTokens.spaceMd, context.gutter - DevLinkTokens.spaceSm, 0),
              child: Row(children: [
                const DLWordmark(),
                const Spacer(),
                ThemeToggle(themeManager: themeManager, compact: true),
              ]),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.space2xl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: wide
                        ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                            Expanded(child: _hero(context, wide: true)),
                            const SizedBox(width: DevLinkTokens.space3xl),
                            SizedBox(width: 420, child: _roles(context)),
                          ])
                        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            _hero(context, wide: false),
                            const SizedBox(height: DevLinkTokens.space2xl),
                            _roles(context),
                          ]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, {required bool wide}) {
    final facts = [
      (Icons.format_list_numbered_rounded, 'Every project lists numbered requirements anyone can check.'),
      (Icons.compare_arrows_rounded, 'Customers compare applicants side by side; DevLink does not rank them.'),
      (Icons.handshake_outlined, 'You agree the amount and pay each other directly.'),
    ];
    return FadeTransition(
      opacity: _headerFade,
      child: SlideTransition(
        position: _headerSlide,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(
            header: true,
            child: Text('Welcome to DevLink', style: wide ? context.tt.displayMedium : context.tt.displaySmall),
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          Text('Connect. Build. Deliver.', style: context.tt.titleMedium?.copyWith(color: context.cs.primary)),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            'منصتك الأولى للربط بين المبرمجين وأصحاب المشاريع',
            textDirection: TextDirection.rtl,
            style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant),
          ),
          const SizedBox(height: DevLinkTokens.spaceXl),
          for (final (icon, text) in facts)
            Padding(
              padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: DevLinkTokens.iconMd, color: context.cs.primary),
                const SizedBox(width: DevLinkTokens.spaceMd),
                Expanded(child: Text(text, style: context.tt.bodyLarge)),
              ]),
            ),
        ]),
      ),
    );
  }

  Widget _roles(BuildContext context) {
    return FadeTransition(
      opacity: _cardsFade,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Continue as', style: context.tt.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceMd),
        _RoleCard(
          title: 'Customer',
          desc: 'Post a project and compare applicants',
          icon: Icons.person_outline_rounded,
          onTap: () => openLoginWithLoading(context, 'Customer'),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        _RoleCard(
          title: 'Programmer',
          desc: 'Find projects and apply with your plan',
          icon: Icons.code_rounded,
          onTap: () => openLoginWithLoading(context, 'Programmer'),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        _RoleCard(
          title: 'Admin',
          desc: 'Review posts, accounts and support',
          icon: Icons.admin_panel_settings_outlined,
          onTap: () => openLoginWithLoading(context, 'Admin'),
        ),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text("Don't have an account?", style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
            TextButton(onPressed: () => openSignUp(context), child: const Text('Sign up')),
          ],
        ),
      ]),
    );
  }
}

/// One role on the welcome screen: a whole-row button with hover, focus and pressed states.
class _RoleCard extends StatelessWidget {
  final String title;
  final String desc;
  final IconData icon;
  final VoidCallback onTap;

  const _RoleCard({required this.title, required this.desc, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $desc',
      excludeSemantics: true,
      child: Material(
        color: context.cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: context.cs.outlineVariant),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cs.primaryContainer,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
                  ),
                  child: Icon(icon, size: DevLinkTokens.iconLg, color: context.cs.onPrimaryContainer),
                ),
                const SizedBox(width: DevLinkTokens.spaceLg),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: context.tt.titleMedium),
                    const SizedBox(height: DevLinkTokens.space2xs),
                    Text(desc, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: context.cs.onSurfaceVariant),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingOverlay extends StatelessWidget {
  final String userType;

  const _LoadingOverlay({required this.userType});

  IconData _iconFor(String type) {
    switch (type) {
      case 'Admin':
        return Icons.admin_panel_settings_rounded;
      case 'Customer':
        return Icons.person_rounded;
      case 'Programmer':
        return Icons.code_rounded;
      default:
        return Icons.person_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.cs.primary;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: DevLinkTokens.elevationNone,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.space2xl, vertical: DevLinkTokens.space2xl),
          decoration: BoxDecoration(
            color: context.cs.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(color: context.cs.outlineVariant),
            
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                decoration: BoxDecoration(
                  color: context.cs.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(_iconFor(userType), size: DevLinkTokens.iconXl, color: context.cs.onPrimaryContainer),
              ),
              const SizedBox(height: DevLinkTokens.spaceXl),
              Text(
                'Opening $userType sign-in',
                style: context.tt.titleMedium,
              ),
              const SizedBox(height: DevLinkTokens.spaceLg),
              SizedBox(
                width: 200,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    backgroundColor: context.cs.surfaceContainerHigh,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}