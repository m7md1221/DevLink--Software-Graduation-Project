# Colour and value mapping (KI-71)

**For:** whoever touches a screen's styling, and the partner reviewing the design pass.
**Rule:** screens use theme tokens only (`docs/DESIGN_SYSTEM.md` §2–§4). This table records how each hard-coded value in the older screens was replaced, so a reviewer can check a mapping instead of re-deriving it.

Access in code: `context.cs` is the `ColorScheme`, `context.dl` is `DevLinkColors`, `context.tt` is the `TextTheme` (`lib/theme/dl_context.dart`). Sizes come from `DevLinkTokens`.

## 1. Colour pairs written as `isDark ? dark : light`

Most older screens built a local palette (`bgColor`, `cardColor`, `textPrimary`…) from a pair. The pair decides the meaning, so the whole ternary becomes one token that already has both themes.

| Local name (typical) | Dark | Light | Token |
|---|---|---|---|
| `bgColor` | `#0F172A` | `#F1F5F9`, `#F8FAFC`, `#F5F3FF`, `#F0F9FF` | `cs.surface` |
| `cardColor` | `#1E293B` | `Colors.white` | `cs.surfaceContainerLowest` |
| `textPrimary` | `#F1F5F9` | `#0F172A` | `cs.onSurface` |
| `textSecondary` | `#94A3B8` | `#64748B` | `cs.onSurfaceVariant` |
| `textMuted` | `#64748B` | `#94A3B8` | `cs.onSurfaceVariant` |
| `borderColor` | `#334155` | `#E2E8F0` | `cs.outlineVariant` |
| `iconColor` | `#CBD5E1` | `#334155`, `#1E293B` | `cs.onSurface` |
| link / accent text | `#60A5FA`, `#93C5FD` | `#1D4ED8`, `#3B82F6` | `cs.primary` |
| tinted fill | `#3B82F6` at 15% | `#E0EAFF` | `cs.primaryContainer` |
| raised fill | `#334155` at 50% | `#F1F5F9` | `cs.surfaceContainerHigh` |
| divider | `Colors.white12` | `Colors.grey.shade200` | `cs.outlineVariant` |
| shadow colour | black at 20–30% | slate at 3–5% | removed with the shadow (cards are flat) |

## 2. Single colours

A single colour can mean text or a fill. The transformer looked at where it sits: inside `TextStyle`, `Icon`, `foregroundColor`… it is **text (fg)**; inside `BoxDecoration`, `Container`, `Card`, `backgroundColor`, `BorderSide`… it is **fill or line (bg)**.

| Hard-coded | Meaning in the old design | As text / icon | As fill / line |
|---|---|---|---|
| `Colors.white` | text on a coloured header; card fill | `cs.onPrimary` | `cs.surfaceContainerLowest` |
| `Colors.white70/60/54` | dimmed text on colour | `cs.onPrimary` | `cs.surfaceContainerLowest` |
| `#0F172A`, `#111C30`, `#0B1120` | ink; dark page | `cs.onSurface` | `cs.inverseSurface` / `cs.surface` |
| `#1E293B`, `#17233B` | ink; dark card | `cs.onSurface` | `cs.surfaceContainerLowest` |
| `#334155`, `#3C4043` | dark text; dark border | `cs.onSurface` | `cs.outlineVariant` / `cs.outline` |
| `#64748B`, `#94A3B8` | secondary text; control border | `cs.onSurfaceVariant` | `cs.outline` |
| `#E2E8F0`, `#CBD5E1`, `#E5EAF3`, `#E8EDF5`, `#DADCE0` | hairline | `cs.onSurfaceVariant` | `cs.outlineVariant` |
| `#F1F5F9` | light text on dark; raised fill | `cs.onSurface` | `cs.surfaceContainerHigh` |
| `#F8FAFC`, `#F5F3FF`, `#F0F9FF`, `#F5F7FB`, `#F4F7FC` | page background | `cs.onSurface` | `cs.surface` |
| Violet `#8B5CF6`, `#6D28D9`, `#7138C9`; indigo `#6366F1`, `#4F46E5`; blue `#3B82F6`, `#2563EB`, `#1D4ED8`, `#1E40AF`, `#60A5FA`, `#93C5FD`; cyan `#06B6D4`, `#0EA5E9`, `#7DD3FC`; `Colors.blue` | the old role colours and brand | `cs.primary` | `cs.primary` |
| Deep violet/navy `#4C1D95`, `#2E1065`, `#1E1B4B`, `#1E3A8A` | text on a tint | `cs.onPrimaryContainer` | `cs.primary` |
| `#DBEAFE`, `#E0EAFF`, `#EDE9FE`, `#E0E7FF`, `#EFF6FF`, `#EEF2FF`, violet/blue at 13–20% | tinted badge | `cs.onPrimaryContainer` | `cs.primaryContainer` |
| Green `#10B981`, `#059669`, `#047857`, `Colors.green` | success | `dl.success` | `dl.success` |
| `#D1FAE5`, `#ECFDF5` / `#064E3B` | success chip fill / text | `dl.onSuccessC` | `dl.successC` |
| Red `#EF4444`, `#DC2626`, `Colors.red` | error, destructive | `cs.error` | `cs.error` |
| `Colors.red.shade50` | error fill | `cs.onErrorContainer` | `cs.errorContainer` |
| Amber `#F59E0B`, `#D97706`, `#FBBF24`, `Colors.orange` | warning, rating star | `dl.warning` | `dl.warning` |
| `#FEF3C7`, `#FFFBEB` / `#78350F` | warning chip fill / text | `dl.onWarningC` | `dl.warningC` |
| Pink `#EC4899` | a single highlight | `cs.tertiary` | `cs.tertiary` |
| `Colors.black`, `black54/87/26` | text; scrim | `cs.onSurface` | `cs.shadow` / `cs.scrim` |
| `Colors.grey.*`, `Colors.blueGrey.*` | secondary text; border | `cs.onSurfaceVariant` | `cs.outline` |
| `Colors.transparent` | no colour | kept | kept |

**Review notes**

- The old design gave each role its own colour (violet programmer, green customer, blue admin). Blueprint has one primary, so role colours become `primary`. Where a role tint was the only difference between two states, the per-screen pass adds an icon and a label instead (status is never colour alone).
- Gradients become a flat fill of their first colour; the per-screen pass then removes decorative fills that no longer carry meaning. Box shadows on cards are removed: cards are separated by a 1 dp `outlineVariant` line.
- Google's sign-in button keeps Google's own colours (`widgets/google_sign_in_button*.dart`), as Google's branding rules require. These are the only hex values left in screens.

## 3. Type, spacing, radius, icons and elevation

| Kind | Old values | Token |
|---|---|---|
| Font size | 10–12.5 / 13 / 14 / 15 / 16–17 / 18–19 / 20–22 / 23–26 / 27–30 / 31–38 / 39+ | `fontMicro` 12 / `fontCaption` 13 / `fontLabel` 14 / `fontBodySmall` 15 / `fontBody` 16 / `fontTitle` 18 / `fontTitleLarge` 20 / `fontHeadline` 24 / `fontHeadlineLarge` 28 / `fontDisplay` 32 / `fontDisplayLarge` 44 |
| Font weight | 800, 900, `bold` / 100–300 | 700 / 400 (the bundled weights are 400–700) |
| Letter spacing | any | 0 (Arabic joins break otherwise) |
| Spacing (padding, margins, gaps) | nearest of 2 / 4 / 8 / 12 / 16 / 24 / 32 / 48 | `space2xs` … `space3xl` |
| Physical sides | `EdgeInsets.only(left/right)`, `fromLTRB`, `Alignment.*Left/Right`, `TextAlign.left/right` | `EdgeInsetsDirectional`, `AlignmentDirectional.*Start/End`, `TextAlign.start/end` |
| Radius | ≤4 / 5–7 / 8–10 / 11–29 / 30+ | `radiusXs` 4 / `radiusSm` 6 / `radiusMd` 8 / `radiusLg` 12 / `radiusFull` (avatars and round marks) |
| Icon size | nearest of 16 / 20 / 24 / 32 / 48 | `iconSm` / `iconMd` / `iconLg` / `iconXl` / `iconHero` |
| Elevation | 0 / any other | `elevationNone` / `elevationMenu` (3); dialogs use `elevationDialog` (6) |
| Motion | ad hoc | `motionShort` 150 ms / `motionMedium` 250 ms, zero with reduced motion (`context.motion`) |

Sizes that are not spacing (avatar diameters, image heights, the maximum content width) stay numeric. They are layout dimensions, not tokens, and are listed in the polish report.
