import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_top_bar.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../../widgets/dl/engagement_widgets.dart';
import '../../widgets/theme_toggle.dart';
import 'login_page.dart';
import 'signup_page.dart';

/// The public landing page. Customers and programmers start here; staff sign in from the footer link or /admin.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(vsync: this, duration: DevLinkTokens.motionMedium * 3);
  String _role = 'Customer';

  @override
  void initState() {
    super.initState();
    _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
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
          pageBuilder: (context, animation, secondaryAnimation) => LoginPage(userType: userType),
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
        pageBuilder: (context, animation, secondaryAnimation) => const SignUpPage(),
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
    // Reduced motion: show the final frame at once.
    if (MediaQuery.maybeDisableAnimationsOf(context) == true && _entrance.value < 1) _entrance.value = 1;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _bar(context),
            _hero(context),
            _section(context, _howItWorks(context)),
            _trustStrip(context),
            _footer(context),
          ]),
        ),
      ),
    );
  }

  // Centres content at the shared maximum width with the page gutter.
  Widget _section(BuildContext context, Widget child, {double top = DevLinkTokens.space3xl, double bottom = DevLinkTokens.space3xl}) => Padding(
        padding: EdgeInsetsDirectional.fromSTEB(context.gutter, top, context.gutter, bottom),
        child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1200), child: child)),
      );

  Widget _bar(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: context.cs.surfaceContainerLowest,
          border: Border(bottom: BorderSide(color: context.cs.outlineVariant)),
        ),
        child: _section(
          context,
          top: DevLinkTokens.spaceSm,
          bottom: DevLinkTokens.spaceSm,
          Row(children: [
            const DLWordmark(),
            const Spacer(),
            TextButton(onPressed: () => openLoginWithLoading(context, _role), child: const Text('Sign in')),
            ThemeToggle(themeManager: themeManager, compact: true),
          ]),
        ),
      );

  Widget _hero(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1024;
    final fade = CurvedAnimation(parent: _entrance, curve: Curves.easeOut);
    final copy = FadeTransition(opacity: fade, child: _heroCopy(context, wide));
    final preview = FadeTransition(
      opacity: CurvedAnimation(parent: _entrance, curve: const Interval(0.25, 1, curve: Curves.easeOut)),
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
            .animate(CurvedAnimation(parent: _entrance, curve: const Interval(0.25, 1, curve: Curves.easeOutCubic))),
        child: const _ProjectPreview(),
      ),
    );
    return Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _BlueprintGrid(context.cs.outlineVariant))),
      _section(
        context,
        top: wide ? DevLinkTokens.space3xl + DevLinkTokens.spaceXl : DevLinkTokens.space2xl,
        bottom: wide ? DevLinkTokens.space3xl + DevLinkTokens.spaceXl : DevLinkTokens.space3xl,
        wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(flex: 6, child: copy),
                const SizedBox(width: DevLinkTokens.space3xl),
                Expanded(flex: 5, child: preview),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                copy,
                const SizedBox(height: DevLinkTokens.space2xl),
                Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: preview)),
              ]),
      ),
    ]);
  }

  Widget _heroCopy(BuildContext context, bool wide) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceXs),
        decoration: BoxDecoration(color: context.cs.primaryContainer, borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.format_list_numbered_rounded, size: DevLinkTokens.iconSm, color: context.cs.onPrimaryContainer),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Text('For customers and programmers', style: context.tt.labelLarge?.copyWith(color: context.cs.onPrimaryContainer)),
        ]),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      Semantics(
        header: true,
        child: Text('Projects with clear scope, delivered requirement by requirement.',
            style: (wide ? context.tt.displayMedium : context.tt.displaySmall)?.copyWith(height: 1.15)),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Text(
          'Describe what you need as numbered requirements, compare programmers side by side, '
          'and accept the work one requirement at a time.',
          style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant, fontSize: DevLinkTokens.fontTitle, height: 1.5),
        ),
      ),
      const SizedBox(height: DevLinkTokens.spaceXs),
      Text('منصتك الأولى للربط بين المبرمجين وأصحاب المشاريع',
          textDirection: TextDirection.rtl, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
      const SizedBox(height: DevLinkTokens.spaceXl),
      Text('I am a', style: context.tt.labelLarge),
      const SizedBox(height: DevLinkTokens.spaceSm),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'Customer', label: Text('Customer'), icon: Icon(Icons.person_outline_rounded)),
          ButtonSegment(value: 'Programmer', label: Text('Programmer'), icon: Icon(Icons.code_rounded)),
        ],
        selected: {_role},
        showSelectedIcon: false,
        onSelectionChanged: (s) => setState(() => _role = s.first),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      Wrap(spacing: DevLinkTokens.spaceMd, runSpacing: DevLinkTokens.spaceSm, children: [
        FilledButton(onPressed: () => openSignUp(context), child: const DLButtonLabel('Get started', icon: Icons.arrow_forward_rounded)),
        OutlinedButton(onPressed: () => openLoginWithLoading(context, _role), child: Text('Sign in as ${_role.toLowerCase()}')),
      ]),
    ]);
  }

  Widget _howItWorks(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    const steps = [
      (
        Icons.edit_note_rounded,
        'Describe your project',
        'Write what you need as numbered requirements that anyone can check. DevLink helps you make them clear before you post.'
      ),
      (
        Icons.compare_arrows_rounded,
        'Compare applicants',
        'Each programmer answers every requirement. Sort and compare them side by side; DevLink never ranks them.'
      ),
      (Icons.fact_check_outlined, 'Review the delivery', 'Accept the work requirement by requirement, or ask for a revision with a note.'),
    ];
    final cards = [
      for (var i = 0; i < steps.length; i++) _StepCard(number: i + 1, icon: steps[i].$1, title: steps[i].$2, body: steps[i].$3),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(header: true, child: Text('How it works', style: context.tt.headlineSmall)),
      const SizedBox(height: DevLinkTokens.spaceXs),
      Text('Three steps from an idea to accepted work.', style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant)),
      const SizedBox(height: DevLinkTokens.spaceXl),
      if (wide)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: DevLinkTokens.spaceLg),
              Expanded(child: cards[i]),
            ],
          ]),
        )
      else
        Column(children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: DevLinkTokens.spaceMd),
            cards[i],
          ],
        ]),
    ]);
  }

  Widget _trustStrip(BuildContext context) {
    const items = [
      (Icons.handshake_outlined, 'You agree the amount and pay each other directly'),
      (Icons.format_list_numbered_rounded, 'Every requirement is checked one by one'),
      (Icons.balance_rounded, 'Applicants are compared side by side, never ranked'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerHigh,
        border: Border.symmetric(horizontal: BorderSide(color: context.cs.outlineVariant)),
      ),
      child: _section(
        context,
        top: DevLinkTokens.spaceXl,
        bottom: DevLinkTokens.spaceXl,
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: DevLinkTokens.space2xl,
          runSpacing: DevLinkTokens.spaceMd,
          children: [
            for (final (icon, text) in items)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: DevLinkTokens.iconMd, color: context.cs.primary),
                const SizedBox(width: DevLinkTokens.spaceSm),
                Flexible(child: Text(text, style: context.tt.labelLarge)),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _footer(BuildContext context) {
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    return _section(
      context,
      top: DevLinkTokens.spaceXl,
      bottom: DevLinkTokens.spaceXl,
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: DevLinkTokens.spaceLg,
        runSpacing: DevLinkTokens.spaceSm,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            const DLWordmark(size: 24),
            const SizedBox(width: DevLinkTokens.spaceMd),
            Text('© ${DateTime.now().year} DevLink', style: muted),
          ]),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            TextButton(onPressed: () => openSignUp(context), child: const Text('Create an account')),
            TextButton(onPressed: () => openLoginWithLoading(context, _role), child: const Text('Sign in')),
            // Discreet on purpose: staff accounts are created by other admins, never from this page.
            TextButton(
              onPressed: () => openLoginWithLoading(context, 'Admin'),
              style: TextButton.styleFrom(foregroundColor: context.cs.onSurfaceVariant),
              child: const Text('Staff sign in'),
            ),
          ]),
        ],
      ),
    );
  }
}

/// One step of "How it works".
class _StepCard extends StatelessWidget {
  final int number;
  final IconData icon;
  final String title;
  final String body;

  const _StepCard({required this.number, required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerLowest,
        border: Border.all(color: context.cs.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: context.cs.primaryContainer, borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm)),
            child: Icon(icon, color: context.cs.onPrimaryContainer),
          ),
          const Spacer(),
          Text('Step $number', style: context.tt.labelLarge?.copyWith(color: context.cs.onSurfaceVariant)),
        ]),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Text(title, style: context.tt.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(body, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
      ]),
    );
  }
}

/// The hero visual: an example project card, built from the app's own components.
class _ProjectPreview extends StatelessWidget {
  const _ProjectPreview();

  @override
  Widget build(BuildContext context) {
    const reqs = [
      ('A patient can book a visit from a phone in under two minutes.', true),
      ('The clinic gets a reminder list every evening at 6 pm.', true),
      ('Two patients cannot book the same slot at once.', true),
      ('Patients get an SMS reminder the day before their visit.', false),
    ];
    final card = Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerLowest,
        border: Border.all(color: context.cs.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusLg),
        // The one place with depth: a soft lift so the example reads as an object, not a page section.
        boxShadow: [
          BoxShadow(color: context.cs.shadow.withValues(alpha: context.isDarkTheme ? 0.35 : 0.08), blurRadius: 32, offset: const Offset(0, 16)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text('Booking app for a dental clinic', style: context.tt.titleMedium)),
          const SizedBox(width: DevLinkTokens.spaceSm),
          const DLStatusChip(label: 'In progress', icon: Icons.schedule_rounded, kind: DLChipKind.info),
        ]),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text('${formatBudget(600, 900)} · 21 days · ${requirementsLabel(reqs.length)}',
            style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceLg),
        for (var i = 0; i < reqs.length; i++) ...[
          if (i > 0) const DLDashedDivider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceSm),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              DLNumberChip(i + 1),
              const SizedBox(width: DevLinkTokens.spaceMd),
              Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(reqs[i].$1, style: context.tt.bodyMedium))),
              const SizedBox(width: DevLinkTokens.spaceSm),
              reqs[i].$2
                  ? Icon(Icons.check_circle_rounded, size: DevLinkTokens.iconMd, color: context.dl.success, semanticLabel: 'Accepted')
                  : Icon(Icons.radio_button_unchecked_rounded, size: DevLinkTokens.iconMd, color: context.cs.outline, semanticLabel: 'Pending'),
            ]),
          ),
        ],
        const SizedBox(height: DevLinkTokens.spaceMd),
        const DLAcceptedProgress(accepted: 3, total: 4),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Row(children: [
          const DLAvatar(name: 'Hala Codes', size: 36),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hala Codes', style: context.tt.labelLarge),
              Text('Accepted applicant', style: context.tt.bodySmall),
            ]),
          ),
          Text(formatBudget(750, 750), style: context.tt.titleMedium),
        ]),
      ]),
    );
    return Semantics(
      label: 'Example project: 3 of 4 requirements accepted',
      excludeSemantics: true,
      child: Padding(
        // Room for the sheet behind the card.
        padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceLg, bottom: DevLinkTokens.spaceLg),
        child: Stack(clipBehavior: Clip.none, children: [
          PositionedDirectional(
            start: DevLinkTokens.spaceLg,
            top: DevLinkTokens.spaceLg,
            end: -DevLinkTokens.spaceLg,
            bottom: -DevLinkTokens.spaceLg,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerHigh,
                border: Border.all(color: context.cs.outlineVariant),
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusLg),
              ),
            ),
          ),
          card,
        ]),
      ),
    );
  }
}

/// A faint blueprint grid behind the hero, in the line token so it follows the theme.
class _BlueprintGrid extends CustomPainter {
  final Color line;

  _BlueprintGrid(this.line);

  @override
  void paint(Canvas canvas, Size size) {
    const step = DevLinkTokens.space2xl;
    final minor = Paint()
      ..color = line.withValues(alpha: 0.28)
      ..strokeWidth = 1;
    final major = Paint()
      ..color = line.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    var i = 0;
    for (double x = 0; x <= size.width; x += step, i++) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), i % 4 == 0 ? major : minor);
    }
    i = 0;
    for (double y = 0; y <= size.height; y += step, i++) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), i % 4 == 0 ? major : minor);
    }
  }

  @override
  bool shouldRepaint(_BlueprintGrid old) => old.line != line;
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
