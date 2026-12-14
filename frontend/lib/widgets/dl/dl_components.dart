import '../../l10n/language.dart';
import 'package:flutter/material.dart';

import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../../theme/motion.dart';
import '../motion/dl_motion.dart';

/// Shared Blueprint components (DESIGN_SYSTEM.md §6): states, avatar, section header, dialogs, snackbars and button styles.

/// Button styles that the theme does not cover: destructive actions.
class DLButtonStyles {
  DLButtonStyles._();

  /// Outlined danger: a destructive action on a normal screen.
  static ButtonStyle dangerOutlined(BuildContext context) => OutlinedButton.styleFrom(
        foregroundColor: context.cs.error,
        side: BorderSide(color: context.cs.error),
      );

  /// Filled danger: only inside a confirmation dialog.
  static ButtonStyle dangerFilled(BuildContext context) => FilledButton.styleFrom(
        backgroundColor: context.cs.error,
        foregroundColor: context.cs.onError,
      );
}

/// A button label that keeps its width while a spinner replaces it.
class DLButtonLabel extends StatelessWidget {
  final String text;
  final bool loading;
  final IconData? icon;

  const DLButtonLabel(this.text, {super.key, this.loading = false, this.icon});

  @override
  Widget build(BuildContext context) {
    final label = Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[Icon(icon, size: DevLinkTokens.iconMd), const SizedBox(width: DevLinkTokens.spaceSm)],
      Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
    ]);
    if (!loading) return label;
    return Stack(alignment: Alignment.center, children: [
      Opacity(opacity: 0, child: label),
      SizedBox.square(
        dimension: DevLinkTokens.iconMd,
        child: CircularProgressIndicator(strokeWidth: 2, color: DefaultTextStyle.of(context).style.color),
      ),
    ]);
  }
}

/// A title for a block of content, announced as a heading.
class DLSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const DLSectionHeader(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DevLinkTokens.spaceMd),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(header: true, child: Text(tr(title), style: context.tt.titleMedium)),
            if (subtitle != null) ...[
              const SizedBox(height: DevLinkTokens.spaceXs),
              Text(tr(subtitle!), style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
            ],
          ]),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// A round avatar: the image when there is one, otherwise initials on a tint. Never a broken image.
class DLAvatar extends StatelessWidget {
  final String? name;
  final String? imageUrl;
  final double size;
  final IconData fallbackIcon;

  const DLAvatar({super.key, this.name, this.imageUrl, this.size = 40, this.fallbackIcon = Icons.person_outline_rounded});

  String get _initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty && !p.contains('@')).toList();
    if (parts.isEmpty) return '';
    final first = parts.first.characters.first;
    final second = parts.length > 1 ? parts[1].characters.first : '';
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = _initials;
    final placeholder = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: context.cs.primaryContainer, shape: BoxShape.circle),
      child: initials.isEmpty
          ? Icon(fallbackIcon, size: size * 0.5, color: context.cs.onPrimaryContainer)
          : Text(initials,
              style: context.tt.labelLarge?.copyWith(
                color: context.cs.onPrimaryContainer,
                fontWeight: FontWeight.w600,
                fontSize: size * 0.38,
                height: 1,
              )),
    );
    final url = imageUrl;
    return Semantics(
      label: name == null ? null : trf('Avatar of {name}', {'name': name}),
      image: true,
      excludeSemantics: true,
      child: url == null || url.isEmpty
          ? placeholder
          : ClipOval(
              child: Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => placeholder,
                loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
              ),
            ),
    );
  }
}

/// Empty state: what is absent, what appears here and how, and one action. Dashed-line feel through a hairline border.
class DLEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const DLEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    // Arrives with a short fade and rise, so an empty list reads as an answer, not a blank.
    return dlEnter(context, Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerLowest,
        border: Border.all(color: context.cs.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Column(children: [
        Icon(icon, size: DevLinkTokens.iconXl, color: context.cs.onSurfaceVariant),
        const SizedBox(height: DevLinkTokens.spaceMd),
        Semantics(header: true, child: Text(tr(title), textAlign: TextAlign.center, style: context.tt.titleMedium)),
        if (message != null) ...[
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(message!, textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
        ],
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: DevLinkTokens.spaceLg),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ]),
    ));
  }
}

/// Error state: what happened, what to do, and Retry. Never raw exception text.
class DLErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const DLErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: dlEnter(context, Container(
        width: double.infinity,
        padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
        decoration: BoxDecoration(
          color: context.cs.surfaceContainerLowest,
          border: Border.all(color: context.cs.outlineVariant),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
        child: Column(children: [
          Icon(Icons.cloud_off_rounded, size: DevLinkTokens.iconXl, color: context.cs.error),
          const SizedBox(height: DevLinkTokens.spaceMd),
          Text(message, textAlign: TextAlign.center, style: context.tt.bodyLarge),
          const SizedBox(height: DevLinkTokens.spaceLg),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: Text(tr('Try again'))),
        ]),
      )),
    );
  }
}

/// Skeleton rows the shape of a list, for loading. Static (no pulse) when reduced motion is on.
class DLSkeletonList extends StatefulWidget {
  final int rows;
  final double rowHeight;

  const DLSkeletonList({super.key, this.rows = 4, this.rowHeight = 72});

  @override
  State<DLSkeletonList> createState() => _DLSkeletonListState();
}

class _DLSkeletonListState extends State<DLSkeletonList> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The pulse runs only when motion is allowed; otherwise no ticker is left running.
    if (DLMotion.reduced(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = DLMotion.reduced(context);
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: widthFactor,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: context.cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusXs),
            ),
          ),
        );
    final rows = Column(children: [
      for (var i = 0; i < widget.rows; i++)
        Container(
          constraints: BoxConstraints(minHeight: widget.rowHeight),
          margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
          padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
          decoration: BoxDecoration(
            color: context.cs.surfaceContainerLowest,
            border: Border.all(color: context.cs.outlineVariant),
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                bar(0.6, 12),
                const SizedBox(height: DevLinkTokens.spaceSm),
                bar(0.35, 10),
              ]),
        ),
    ]);
    return Semantics(
      label: tr('Loading'),
      liveRegion: true,
      child: still ? rows : FadeTransition(opacity: Tween(begin: 0.55, end: 1.0).animate(_pulse), child: rows),
    );
  }
}

/// A whole page while it loads: skeleton rows at reading width instead of a spinner, so the page's shape
/// shows at once and nothing jumps when the content arrives.
class DLSkeletonPage extends StatelessWidget {
  final int rows;
  const DLSkeletonPage({super.key, this.rows = 4});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Padding(
            padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
            child: DLSkeletonList(rows: rows),
          ),
        ),
      );
}

/// A confirmation dialog: the title is the question, the body gives the consequence, buttons use verbs.
Future<bool> showDLConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: Text(message)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr(cancelLabel))),
        FilledButton(
          style: destructive ? DLButtonStyles.dangerFilled(context) : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

/// A toast that confirms something finished. Errors stay on screen instead.
void showDLSnack(BuildContext context, String message, {IconData icon = Icons.check_circle_outline_rounded}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      Icon(icon, size: DevLinkTokens.iconMd, color: context.cs.onInverseSurface),
      const SizedBox(width: DevLinkTokens.spaceSm),
      Expanded(child: Text(message)),
    ]),
  ));
}
