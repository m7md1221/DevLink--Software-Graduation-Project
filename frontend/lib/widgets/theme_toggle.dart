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

/// Language and theme in one place on the member's own profile. Both choices are remembered on this device.
class DLSettingsCard extends StatelessWidget {
  final ThemeManager themeManager;

  const DLSettingsCard({super.key, required this.themeManager});

  @override
  Widget build(BuildContext context) {
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    Widget row(String label, Widget control) => Wrap(
          spacing: DevLinkTokens.spaceMd,
          runSpacing: DevLinkTokens.spaceSm,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [Text(label, style: context.tt.bodyLarge), control],
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(tr('Settings'), style: context.tt.titleMedium)),
            const SizedBox(height: DevLinkTokens.spaceXs),
            Text(tr('Saved on this device.'), style: muted),
            const SizedBox(height: DevLinkTokens.spaceMd),
            row(
              tr('Language'),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  // Each name is written in its own language so it can be found from either.
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'ar', label: Text('العربية')),
                ],
                selected: {languageManager.code},
                onSelectionChanged: (s) => languageManager.setLanguage(s.first),
              ),
            ),
            const SizedBox(height: DevLinkTokens.spaceMd),
            row(
              tr('Theme'),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: ThemeMode.light, label: Text(tr('Light')), icon: const Icon(Icons.light_mode_outlined)),
                  ButtonSegment(value: ThemeMode.dark, label: Text(tr('Dark')), icon: const Icon(Icons.dark_mode_outlined)),
                ],
                selected: {themeManager.isDark ? ThemeMode.dark : ThemeMode.light},
                onSelectionChanged: (s) => themeManager.setThemeMode(s.first),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
