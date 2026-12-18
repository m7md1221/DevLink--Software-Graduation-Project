import 'dart:ui' show ImageFilter;

import 'package:devlink/main.dart';
import 'package:flutter/material.dart';

import '../../demo/demo_content.dart';
import '../../l10n/language.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../../theme/motion.dart';
import '../../widgets/dl/dl_top_bar.dart';
import '../../widgets/theme_toggle.dart';
import 'landing/landing_hero.dart';
import 'landing/landing_sections.dart';
import 'landing/landing_team.dart';
import 'about_page.dart';
import 'login_page.dart';
import 'signup_page.dart';

/// The public landing page (docs/design/motion/RESEARCH.md). Customers and programmers start here; staff sign
/// in from the footer link or /admin.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  static const double _barHeight = 68;

  final _scroll = ScrollController();
  final _howKey = GlobalKey();
  final _whyKey = GlobalKey();
  final _storiesKey = GlobalKey();
  final _coachKey = GlobalKey();
  final _teamKey = GlobalKey();
  String _role = 'Customer';
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final scrolled = _scroll.offset > 8;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void openLogin(String userType) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => LoginPage(userType: userType)));

  void openSignUp() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const SignUpPage()));

  void _jumpTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(target,
        duration: DLMotion.of(context, DLMotion.slow * 1.5),
        curve: DLMotion.standard,
        alignment: 0.02);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(children: [
          SingleChildScrollView(
            controller: _scroll,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: _barHeight),
                  // Each section paints on its own layer: scrolling then moves the
                  // layers instead of repainting the whole page, and one section's
                  // animation does not repaint the others.
                  for (final section in <Widget>[
                    LandingHero(
                      role: _role,
                      onRoleChanged: (r) => setState(() => _role = r),
                      onGetStarted: openSignUp,
                      onSignIn: () => openLogin(_role),
                    ),
                    const LandingStats(),
                    const LandingDomains(),
                    KeyedSubtree(
                        key: _howKey, child: const LandingHowItWorks()),
                    KeyedSubtree(
                        key: _coachKey,
                        child: LandingScopeTeaser(onStart: openSignUp)),
                    KeyedSubtree(key: _whyKey, child: const LandingWhy()),
                    const LandingReputation(),
                    if (kDemoContent)
                      KeyedSubtree(
                          key: _storiesKey, child: const LandingStories()),
                    const LandingTrust(),
                    KeyedSubtree(key: _teamKey, child: const LandingTeam()),
                    LandingFinalCta(
                        onCustomer: openSignUp, onProgrammer: openSignUp),
                    _footer(context),
                  ])
                    RepaintBoundary(child: section),
                ]),
          ),
          Positioned(top: 0, left: 0, right: 0, child: _bar(context)),
        ]),
      ),
    );
  }

  /// Sticky header: clear over the hero, then frosted with a soft shadow once the page has scrolled.
  Widget _bar(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final reduced = DLMotion.reduced(context);
    final scheme = context.cs;
    final content = Container(
      height: _barHeight,
      padding: EdgeInsets.symmetric(horizontal: context.gutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Row(children: [
            const DLWordmark(),
            if (wide) ...[
              const SizedBox(width: DevLinkTokens.space2xl),
              _navLink(tr('How it works'), () => _jumpTo(_howKey)),
              _navLink(tr('Scope Coach'), () => _jumpTo(_coachKey)),
              _navLink(tr('Why DevLink'), () => _jumpTo(_whyKey)),
            ],
            const Spacer(),
            // On phones the hero's own sign-in button sits right below; the bar keeps the language and theme.
            if (MediaQuery.sizeOf(context).width >= 600)
              TextButton(
                  onPressed: () => openLogin(_role),
                  child: Text(tr('Sign in'))),
            if (wide) ...[
              const SizedBox(width: DevLinkTokens.spaceSm),
              FilledButton(
                  onPressed: openSignUp, child: Text(tr('Get started'))),
              const SizedBox(width: DevLinkTokens.spaceSm),
            ],
            ThemeToggle(themeManager: themeManager, compact: true),
          ]),
        ),
      ),
    );
    final bar = AnimatedContainer(
      duration: reduced ? Duration.zero : DLMotion.base,
      curve: DLMotion.standard,
      decoration: BoxDecoration(
        color: _scrolled
            ? scheme.surface.withValues(alpha: 0.82)
            : scheme.surface.withValues(alpha: 0),
        border: Border(
            bottom: BorderSide(
                color: _scrolled
                    ? scheme.outlineVariant
                    : scheme.outlineVariant.withValues(alpha: 0))),
        boxShadow: [
          if (_scrolled)
            BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4)),
        ],
      ),
      child: content,
    );
    if (!_scrolled) return bar;
    return ClipRect(
        child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: bar));
  }

  // Flexible, so a long label (Arabic, large text) shortens with an ellipsis instead of pushing the bar over.
  Widget _navLink(String label, VoidCallback onTap) => Flexible(
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
              foregroundColor: context.cs.onSurface,
              padding: const EdgeInsets.symmetric(
                  horizontal: DevLinkTokens.spaceMd)),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );

  Widget _footer(BuildContext context) => LandingFooter(
        columns: [
          LandingFooterColumn(tr('Product'), [
            (tr('How it works'), () => _jumpTo(_howKey)),
            (tr('Scope Coach'), () => _jumpTo(_coachKey)),
            (tr('Why DevLink'), () => _jumpTo(_whyKey)),
            if (kDemoContent) (tr('Stories'), () => _jumpTo(_storiesKey)),
            (tr('About DevLink'), () => Navigator.pushNamed(context, AboutPage.route)),
          ]),
          LandingFooterColumn(tr('For customers'), [
            (tr('Post a project'), openSignUp),
            (tr('Sign in as customer'), () => openLogin('Customer')),
          ]),
          LandingFooterColumn(tr('For programmers'), [
            (tr('Find projects'), openSignUp),
            (tr('Sign in as programmer'), () => openLogin('Programmer')),
          ]),
        ],
        onStaffSignIn: () => openLogin('Admin'),
        onMadeBy: () => _jumpTo(_teamKey),
        settings: ThemeToggle(themeManager: themeManager, compact: true),
      );
}
