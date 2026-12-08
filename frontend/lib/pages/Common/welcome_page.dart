import '../../l10n/language.dart';
import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_brand.dart';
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
      barrierColor: context.cs.shadow.withValues(alpha: 0.7),
      builder: (dialogContext) => _LoadingOverlay(userType: userType),
    );

    await Future.delayed(const Duration(milliseconds: 1600));

    if (mounted) {
      Navigator.of(context).pop();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LoginPage(userType: userType)),
      );
    }
  }

  void openSignUp(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SignUpPage()),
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
            DLBand(child: _howItWorks(context)),
            _trustStrip(context),
            _footer(context),
          ]),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: context.cs.surfaceContainerLowest,
          border: Border(bottom: BorderSide(color: context.cs.outlineVariant)),
        ),
        child: DLBand(
          top: DevLinkTokens.spaceSm,
          bottom: DevLinkTokens.spaceSm,
          child: Row(children: [
            const DLWordmark(),
            const Spacer(),
            TextButton(onPressed: () => openLoginWithLoading(context, _role), child: Text(tr('Sign in'))),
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
      const Positioned.fill(child: DLBlueprintGrid()),
      DLBand(
        top: wide ? DevLinkTokens.space3xl + DevLinkTokens.spaceXl : DevLinkTokens.space2xl,
        bottom: wide ? DevLinkTokens.space3xl + DevLinkTokens.spaceXl : DevLinkTokens.space3xl,
        child: wide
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
          Text(tr('For customers and programmers'), style: context.tt.labelLarge?.copyWith(color: context.cs.onPrimaryContainer)),
        ]),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      Semantics(
        header: true,
        child: Text(tr('Projects with clear scope, delivered requirement by requirement.'),
            style: (wide ? context.tt.displayMedium : context.tt.displaySmall)?.copyWith(height: 1.15)),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Text(
          tr('Describe what you need as numbered requirements, compare programmers side by side, '
          'and accept the work one requirement at a time.'),
          style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant, fontSize: DevLinkTokens.fontTitle, height: 1.5),
        ),
      ),
      const SizedBox(height: DevLinkTokens.spaceXl),
      Text(tr('I am a'), style: context.tt.labelLarge),
      const SizedBox(height: DevLinkTokens.spaceSm),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'Customer', label: Text(tr('Customer')), icon: const Icon(Icons.person_outline_rounded)),
          ButtonSegment(value: 'Programmer', label: Text(tr('Programmer')), icon: const Icon(Icons.code_rounded)),
        ],
        selected: {_role},
        showSelectedIcon: false,
        onSelectionChanged: (s) => setState(() => _role = s.first),
      ),
      const SizedBox(height: DevLinkTokens.spaceLg),
      Wrap(spacing: DevLinkTokens.spaceMd, runSpacing: DevLinkTokens.spaceSm, children: [
        FilledButton(onPressed: () => openSignUp(context), child: DLButtonLabel(tr('Get started'), icon: Icons.arrow_forward_rounded)),
        OutlinedButton(onPressed: () => openLoginWithLoading(context, _role), child: Text(tr('Sign in as ${_role.toLowerCase()}'))),
      ]),
    ]);
  }

  Widget _howItWorks(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final steps = [
      (
        Icons.edit_note_rounded,
        tr('Describe your project'),
        tr('Write what you need as numbered requirements that anyone can check. DevLink helps you make them clear before you post.')
      ),
      (
        Icons.compare_arrows_rounded,
        tr('Compare applicants'),
        tr('Each programmer answers every requirement. Sort and compare them side by side; DevLink never ranks them.')
      ),
      (Icons.fact_check_outlined, tr('Review the delivery'), tr('Accept the work requirement by requirement, or ask for a revision with a note.')),
    ];
    final cards = [
      for (var i = 0; i < steps.length; i++) DLStepTile(label: trf('Step {n}', {'n': i + 1}), icon: steps[i].$1, title: steps[i].$2, body: steps[i].$3),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(header: true, child: Text(tr('How it works'), style: context.tt.headlineSmall)),
      const SizedBox(height: DevLinkTokens.spaceXs),
      Text(tr('Three steps from an idea to accepted work.'), style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant)),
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
    final items = [
      (Icons.handshake_outlined, tr('You agree the amount and pay each other directly')),
      (Icons.format_list_numbered_rounded, tr('Every requirement is checked one by one')),
      (Icons.balance_rounded, tr('Applicants are compared side by side, never ranked')),
    ];
    return Container(
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerHigh,
        border: Border.symmetric(horizontal: BorderSide(color: context.cs.outlineVariant)),
      ),
      child: DLBand(
        top: DevLinkTokens.spaceXl,
        bottom: DevLinkTokens.spaceXl,
        child: Wrap(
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

  Widget _footer(BuildContext context) => DLSiteFooter(links: [
        DLFooterLink(tr('Create an account'), () => openSignUp(context)),
        DLFooterLink(tr('Sign in'), () => openLoginWithLoading(context, _role)),
        // Discreet on purpose: staff accounts are created by other admins, never from this page.
        DLFooterLink(tr('Staff sign in'), () => openLoginWithLoading(context, 'Admin'), subtle: true),
      ]);
}

/// The hero visual: an example project card, built from the app's own components.
class _ProjectPreview extends StatelessWidget {
  const _ProjectPreview();

  @override
  Widget build(BuildContext context) {
    final reqs = [
      (tr('A patient can book a visit from a phone in under two minutes.'), true),
      (tr('The clinic gets a reminder list every evening at 6 pm.'), true),
      (tr('Two patients cannot book the same slot at once.'), true),
      (tr('Patients get an SMS reminder the day before their visit.'), false),
    ];
    final card = DLDepthCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(tr('Booking app for a dental clinic'), style: context.tt.titleMedium)),
          const SizedBox(width: DevLinkTokens.spaceSm),
          DLStatusChip(label: tr('In progress'), icon: Icons.schedule_rounded, kind: DLChipKind.info),
        ]),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text('${formatBudget(600, 900)} · ${formatDeadline(21)} · ${requirementsLabel(reqs.length)}',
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
                  ? Icon(Icons.check_circle_rounded, size: DevLinkTokens.iconMd, color: context.dl.success, semanticLabel: tr('Accepted'))
                  : Icon(Icons.radio_button_unchecked_rounded, size: DevLinkTokens.iconMd, color: context.cs.outline, semanticLabel: tr('Pending')),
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
              Text(tr('Hala Codes'), style: context.tt.labelLarge),
              Text(tr('Accepted applicant'), style: context.tt.bodySmall),
            ]),
          ),
          Text(formatBudget(750, 750), style: context.tt.titleMedium),
        ]),
      ]),
    );
    return Semantics(label: tr('Example project: 3 of 4 requirements accepted'), excludeSemantics: true, child: card);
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
                trf('Opening {role} sign-in', {'role': tr(userType)}),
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
