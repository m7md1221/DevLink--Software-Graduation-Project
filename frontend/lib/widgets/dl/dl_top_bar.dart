import '../../l10n/language.dart';
import 'package:flutter/material.dart';

import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../../theme/theme_manager.dart';
import '../notification_bell.dart';
import '../theme_toggle.dart';
import 'dl_logo.dart';
import 'message_widgets.dart';

/// One action in the top bar. Wide screens show the label beside the icon; phones show the icon with a tooltip.
class DLTopBarAction {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// Shows the number of unread engagement messages on the icon.
  final bool messageBadge;

  const DLTopBarAction({required this.icon, required this.label, required this.onPressed, this.messageBadge = false});
}

/// The app's top bar for signed-in members (§6 Navigation): surface, a 1 dp line, the wordmark at the start,
/// and actions, notifications, theme and sign-out at the end.
class DLTopBar extends StatelessWidget implements PreferredSizeWidget {
  final int userId;
  final ThemeManager themeManager;
  final List<DLTopBarAction> actions;
  final VoidCallback onSignOut;

  const DLTopBar({
    super.key,
    required this.userId,
    required this.themeManager,
    required this.onSignOut,
    this.actions = const [],
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: context.gutter,
      // Narrow phones keep the mark only, so the actions never crowd the name.
      title: DLWordmark(showName: MediaQuery.sizeOf(context).width >= 400),
      actions: [
        for (final a in actions)
          wide
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceXs),
                  child: TextButton.icon(
                    onPressed: a.onPressed,
                    icon: _badged(a, Icon(a.icon, size: DevLinkTokens.iconMd)),
                    label: Text(a.label),
                    style: TextButton.styleFrom(foregroundColor: context.cs.onSurface),
                  ),
                )
              : IconButton(
                  tooltip: a.label,
                  onPressed: a.onPressed,
                  icon: _badged(a, Icon(a.icon, color: context.cs.onSurfaceVariant)),
                ),
        NotificationBell(userId: userId, isDark: context.isDarkTheme),
        ThemeToggle(themeManager: themeManager, compact: true),
        IconButton(
          tooltip: tr('Sign out'),
          onPressed: onSignOut,
          icon: Icon(Icons.logout_rounded, color: context.cs.onSurfaceVariant),
        ),
        SizedBox(width: context.gutter - DevLinkTokens.spaceSm),
      ],
    );
  }

  static Widget _badged(DLTopBarAction a, Widget icon) => a.messageBadge ? DLUnreadMessagesBadge(child: icon) : icon;
}

/// The DevLink lockup: the mark and the name in IBM Plex Sans SemiBold, used in bars and on the welcome screen.
class DLWordmark extends StatelessWidget {
  final double size;
  final bool showName;

  const DLWordmark({super.key, this.size = 32, this.showName = true});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tr('DevLink'),
      header: true,
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        DLLogo(size: size),
        if (showName) ...[
          const SizedBox(width: DevLinkTokens.spaceSm),
          Text(tr('DevLink'), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ]),
    );
  }
}
