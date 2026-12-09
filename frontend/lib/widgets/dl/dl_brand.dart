import '../../l10n/language.dart';
import 'package:devlink/main.dart' show themeManager;
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter/material.dart';

import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../theme_toggle.dart';
import 'dl_logo.dart';
import 'dl_top_bar.dart';

/// The welcome page's design language as reusable pieces: blueprint grid, depth card, step tile,
/// entrance motion, site footer, brand panel and the auth layout. Tokens only.

/// A faint blueprint grid in the line token. Put it behind content with [DLBlueprintGrid.behind].
class DLBlueprintGrid extends StatelessWidget {
  final Widget? child;

  const DLBlueprintGrid({super.key, this.child});

  static Widget behind(Widget child) => DLBlueprintGrid(child: child);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GridPainter(context.cs.outlineVariant), child: child);
  }
}

class _GridPainter extends CustomPainter {
  final Color line;

  _GridPainter(this.line);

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
  bool shouldRepaint(_GridPainter old) => old.line != line;
}

/// A card that reads as an object: a soft lift and a sheet behind it. Use sparingly, for hero examples.
class DLDepthCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const DLDepthCard({super.key, required this.child, this.padding = const EdgeInsets.all(DevLinkTokens.spaceXl)});

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerLowest,
        border: Border.all(color: context.cs.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusLg),
        boxShadow: [
          BoxShadow(color: context.cs.shadow.withValues(alpha: context.isDarkTheme ? 0.35 : 0.08), blurRadius: 32, offset: const Offset(0, 16)),
        ],
      ),
      child: child,
    );
    return Padding(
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
    );
  }
}

/// A numbered step or feature: icon tile, optional step label, title and body.
class DLStepTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? label;

  const DLStepTile({super.key, required this.icon, required this.title, required this.body, this.label});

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
          DLIconTile(icon),
          const Spacer(),
          if (label != null) Text(label!, style: context.tt.labelLarge?.copyWith(color: context.cs.onSurfaceVariant)),
        ]),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Text(tr(title), style: context.tt.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(body, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
      ]),
    );
  }
}

/// The square tinted icon used by step tiles, role cards and brand points.
class DLIconTile extends StatelessWidget {
  final IconData icon;
  final double size;

  const DLIconTile(this.icon, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.cs.primaryContainer, borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm)),
        child: Icon(icon, size: size * 0.5, color: context.cs.onPrimaryContainer),
      );
}

/// A gentle fade and rise when the widget first appears. None at all under reduced motion.
class DLEntrance extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const DLEntrance({super.key, required this.child, this.delay = Duration.zero});

  @override
  State<DLEntrance> createState() => _DLEntranceState();
}

class _DLEntranceState extends State<DLEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: DevLinkTokens.motionMedium * 2);

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
      return;
    }
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) == true) return widget.child;
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(curve), child: widget.child),
    );
  }
}

/// A centred, width-capped band with the page gutter.
class DLBand extends StatelessWidget {
  final Widget child;
  final double top;
  final double bottom;
  final double maxWidth;

  const DLBand({super.key, required this.child, this.top = DevLinkTokens.space3xl, this.bottom = DevLinkTokens.space3xl, this.maxWidth = 1200});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsetsDirectional.fromSTEB(context.gutter, top, context.gutter, bottom),
        // Fills the width up to maxWidth, so a short header lines up with the content below it.
        child: Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: SizedBox(width: double.infinity, child: child))),
      );
}

/// One link in the site footer.
class DLFooterLink {
  final String label;
  final VoidCallback onPressed;
  final bool subtle;

  const DLFooterLink(this.label, this.onPressed, {this.subtle = false});
}

/// The site footer: wordmark, copyright and links.
class DLSiteFooter extends StatelessWidget {
  final List<DLFooterLink> links;

  const DLSiteFooter({super.key, this.links = const []});

  @override
  Widget build(BuildContext context) {
    return DLBand(
      top: DevLinkTokens.spaceXl,
      bottom: DevLinkTokens.spaceXl,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: DevLinkTokens.spaceLg,
        runSpacing: DevLinkTokens.spaceSm,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            const DLWordmark(size: 24),
            const SizedBox(width: DevLinkTokens.spaceMd),
            Text('© ${DateTime.now().year} DevLink', style: context.tt.bodySmall),
          ]),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: DevLinkTokens.spaceSm, runSpacing: DevLinkTokens.spaceXs, children: [
            for (final l in links)
              TextButton(
                onPressed: l.onPressed,
                style: l.subtle ? TextButton.styleFrom(foregroundColor: context.cs.onSurfaceVariant) : null,
                child: Text(l.label),
              ),
          ]),
        ],
      ),
    );
  }
}

/// The brand side of the auth screens: logo, value statement and three short points, on the blueprint grid.
class DLBrandPanel extends StatelessWidget {
  final bool compact;

  const DLBrandPanel({super.key, this.compact = false});

  // A getter, so the points follow a language switch.
  static List<(IconData, String)> get points => [
    (Icons.format_list_numbered_rounded, tr('Every project lists numbered requirements anyone can check.')),
    (Icons.compare_arrows_rounded, tr('Customers compare applicants side by side; DevLink never ranks them.')),
    (Icons.fact_check_outlined, tr('Work is accepted requirement by requirement.')),
  ];

  @override
  Widget build(BuildContext context) {
    final body = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (!compact) ...[
        const DLLogo(size: 48),
        const SizedBox(height: DevLinkTokens.spaceXl),
        Text(tr('Projects with clear scope, delivered requirement by requirement.'), style: context.tt.headlineSmall),
        const SizedBox(height: DevLinkTokens.spaceXl),
      ],
      for (var i = 0; i < points.length; i++) ...[
        if (i > 0) const SizedBox(height: DevLinkTokens.spaceMd),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DLIconTile(points[i].$1, size: 32),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
              child: Padding(padding: const EdgeInsets.only(top: DevLinkTokens.spaceXs), child: Text(points[i].$2, style: context.tt.bodyMedium))),
        ]),
      ],
    ]);
    return Container(
      decoration: BoxDecoration(
        color: context.cs.surface,
        border: Border.all(color: context.cs.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusLg),
      ),
      clipBehavior: Clip.antiAlias,
      child: DLBlueprintGrid(child: Padding(padding: EdgeInsets.all(compact ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl), child: body)),
    );
  }
}

/// The layout every sign-in, sign-up and password screen shares. The form side holds the page's own fields,
/// unchanged; from 1024 px the brand panel sits beside it, below that it follows the form in a compact form.
class DLAuthScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? badge;
  final Widget form;
  final Widget? below;
  final VoidCallback? onBack;

  const DLAuthScaffold({super.key, required this.title, this.subtitle, this.badge, required this.form, this.below, this.onBack});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    final formSide = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Semantics(header: true, child: Text(tr(title), style: wide ? context.tt.displaySmall : context.tt.headlineSmall)),
      if (subtitle != null) ...[
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(tr(subtitle!), style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant)),
      ],
      if (badge != null) ...[const SizedBox(height: DevLinkTokens.spaceMd), Align(alignment: AlignmentDirectional.centerStart, child: badge!)],
      const SizedBox(height: DevLinkTokens.spaceXl),
      Container(
        padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
        decoration: BoxDecoration(
          color: context.cs.surfaceContainerLowest,
          border: Border.all(color: context.cs.outlineVariant),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
        child: form,
      ),
      if (below != null) ...[const SizedBox(height: DevLinkTokens.spaceLg), below!],
    ]);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: tr('Back'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: onBack ?? () => Navigator.maybePop(context),
        ),
        title: const DLWordmark(size: 28),
        actions: [
          ThemeToggle(themeManager: themeManager, compact: true),
          SizedBox(width: context.gutter - DevLinkTokens.spaceSm),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: DLBand(
            top: wide ? DevLinkTokens.space3xl : DevLinkTokens.spaceXl,
            bottom: DevLinkTokens.space2xl,
            maxWidth: 1120,
            child: DLEntrance(
              child: wide
                  // Top-aligned columns: the form may hold layout builders, which cannot report an intrinsic height.
                  ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Expanded(child: DLBrandPanel()),
                      const SizedBox(width: DevLinkTokens.space3xl),
                      SizedBox(width: 460, child: formSide),
                    ])
                  // Stacked on phones and tablets, at a readable form width rather than the full screen.
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          formSide,
                          const SizedBox(height: DevLinkTokens.spaceXl),
                          const DLBrandPanel(compact: true),
                        ]),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A one-line badge such as "Code valid for 10 minutes".
class DLInfoBadge extends StatelessWidget {
  final IconData icon;
  final String text;

  const DLInfoBadge({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceXs),
        decoration: BoxDecoration(color: context.cs.primaryContainer, borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: DevLinkTokens.iconSm, color: context.cs.onPrimaryContainer),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Flexible(child: Text(text, style: context.tt.labelLarge?.copyWith(color: context.cs.onPrimaryContainer))),
        ]),
      );
}

/// Six one-digit fields for an emailed code. The page keeps its own controllers, focus and change handler.
class DLCodeInputRow extends StatelessWidget {
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final void Function(int index, String value) onChanged;

  const DLCodeInputRow({super.key, required this.controllers, required this.focusNodes, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = ((box.maxWidth - DevLinkTokens.spaceSm * 5) / 6).clamp(36.0, 56.0);
      return Directionality(
        // Codes are typed and read left to right in every language (§7).
        textDirection: TextDirection.ltr,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 0; i < controllers.length; i++)
            SizedBox(
              width: w,
              height: w * 1.15,
              child: TextField(
                controller: controllers[i],
                focusNode: focusNodes[i],
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                maxLength: 1,
                style: context.tt.headlineSmall,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                  semanticCounterText: '',
                  hintText: '·',
                  hintStyle: context.tt.headlineSmall?.copyWith(color: context.cs.outline),
                ),
                onChanged: (v) => onChanged(i, v),
              ),
            ),
        ]),
      );
    });
  }
}

/// The header of a signed-in list page: title and one line of context on the subtle grid, with a line below.
/// The grid stays in the header so it never sits behind list text.
class DLPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const DLPageHeader({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cs.surface,
        border: Border(bottom: BorderSide(color: context.cs.outlineVariant)),
      ),
      child: DLBlueprintGrid(
        child: DLBand(
          top: DevLinkTokens.spaceXl,
          bottom: DevLinkTokens.spaceXl,
          maxWidth: 900,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(header: true, child: Text(tr(title), style: context.tt.headlineSmall)),
            if (subtitle != null) ...[
              const SizedBox(height: DevLinkTokens.spaceXs),
              Text(tr(subtitle!), style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// The blueprint grid at the top of a page, fading out downwards so it never sits behind body text.
class DLGridFade extends StatelessWidget {
  final double height;

  const DLGridFade({super.key, this.height = 220});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [context.cs.surface, context.cs.surface.withValues(alpha: 0)],
        ).createShader(rect),
        child: const DLBlueprintGrid(child: SizedBox.expand()),
      ),
    );
  }
}

/// Page content with the fading grid behind its top and the shared entrance motion.
class DLPageFrame extends StatelessWidget {
  final Widget child;

  const DLPageFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      const Positioned(top: 0, left: 0, right: 0, child: ExcludeSemantics(child: DLGridFade())),
      DLEntrance(child: child),
    ]);
  }
}

/// The fading grid behind a page that already has its own scrolling and motion.
class DLGridBackdrop extends StatelessWidget {
  final Widget child;
  const DLGridBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      const Positioned(top: 0, left: 0, right: 0, child: IgnorePointer(child: ExcludeSemantics(child: DLGridFade()))),
      child,
    ]);
  }
}
