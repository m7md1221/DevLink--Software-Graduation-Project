import 'package:flutter/material.dart';

import 'devlink_tokens.dart';

/// Short access to the theme tokens from any widget: `context.cs.primary`, `context.dl.success`, `context.tt.bodyLarge`.
extension DLContext on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;

  DevLinkColors get dl => Theme.of(this).extension<DevLinkColors>() ?? DevLinkColors.light;

  TextTheme get tt => Theme.of(this).textTheme;

  bool get isDarkTheme => Theme.of(this).brightness == Brightness.dark;

  /// Motion length that respects the platform's reduced-motion setting.
  Duration motion(Duration d) => MediaQuery.maybeDisableAnimationsOf(this) == true ? Duration.zero : d;

  /// Page gutter by width (§4): 16 below 720, 24 below 900, 32 above.
  double get gutter {
    final w = MediaQuery.sizeOf(this).width;
    return w < 720 ? DevLinkTokens.spaceLg : (w < 900 ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl);
  }
}
