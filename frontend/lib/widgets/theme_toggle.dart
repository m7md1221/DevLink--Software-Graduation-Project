import 'package:flutter/material.dart';
import '../l10n/language.dart';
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
      return Row(mainAxisSize: MainAxisSize.min, children: [
        const LanguageToggle(),
        IconButton(
          tooltip: isDark ? tr('Switch to light theme') : tr('Switch to dark theme'),
          onPressed: () => themeManager.toggleTheme(),
          icon: AnimatedSwitcher(
            duration: context.motion(DevLinkTokens.motionMedium),
            child: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              key: ValueKey(isDark),
              color: context.cs.onSurfaceVariant,
            ),
          ),
        ),
      ]);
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
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                color: context.cs.primary,
                size: 20,
              ),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Text(
                isDark ? tr('Light Mode') : tr('Dark Mode'),
                style: TextStyle(
                  fontSize: DevLinkTokens.fontCaption,
                  fontWeight: FontWeight.w700,
                  color: context.cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Switches between English and Arabic. The label is always written in the language it switches to.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final arabic = languageManager.isArabic;
    return TextButton(
      onPressed: languageManager.toggle,
      style: TextButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: context.cs.onSurfaceVariant),
      child: Text(
        arabic ? 'English' : 'العربية',
        semanticsLabel: arabic ? 'Switch to English' : 'التبديل إلى العربية',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
