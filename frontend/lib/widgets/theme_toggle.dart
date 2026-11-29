import 'package:flutter/material.dart';
import '../theme/theme_manager.dart';
import '../theme/dl_context.dart';
import '../theme/devlink_tokens.dart';

class ThemeToggle extends StatelessWidget {
  final ThemeManager themeManager;
  final bool compact;

  const ThemeToggle({
    super.key,
    required this.themeManager,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = themeManager.isDark;

    if (compact) {
      // A standard 48 dp icon button, labelled for screen readers and on hover.
      return IconButton(
        tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
        onPressed: () => themeManager.toggleTheme(),
        icon: AnimatedSwitcher(
          duration: context.motion(DevLinkTokens.motionMedium),
          child: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            key: ValueKey(isDark),
            color: context.cs.onSurfaceVariant,
          ),
        ),
      );
    }

    // نسخة كبيرة مع text
    return Material(
      color: context.cs.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      elevation: DevLinkTokens.elevationMenu,
      child: InkWell(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        onTap: () => themeManager.toggleTheme(),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DevLinkTokens.spaceLg,
            vertical: DevLinkTokens.spaceMd,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(
              color: context.cs.outlineVariant,
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                color: isDark
                    ? context.dl.warning
                    : context.cs.primary,
                size: 20,
              ),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Text(
                isDark ? 'Light Mode' : 'Dark Mode',
                style: TextStyle(
                  fontSize: DevLinkTokens.fontCaption,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? context.cs.onSurface
                      : context.cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}