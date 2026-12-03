# Files your partner wrote that the R1 analyzer cleanup changed

**For:** Eyas, so you know what changed in your screens without reading every diff.
**What the cleanup did:** behaviour is unchanged. It removed unused code (imports, local variables, fields, and helper methods that drew the old background circles), replaced deprecated colour calls (`withOpacity(x)` → `withValues(alpha: x)`, which looks the same), and applied the analyzer's safe fixes (`const`, braces). The analyzer went from 288 issues to 34, with 0 errors.
**Where:** commit `0fed21c` ("chore: remove unused code and deprecated colour calls"). The auth screens were cleaned in `a657b9c`, as part of their new layout. Files are listed by their original author in git (`git log --diff-filter=A`). Your files only; files Mohammad wrote are not listed.

## Commit `0fed21c`

| File | What changed |
|---|---|
| `pages/Customer/apply_to_post_page.dart` | Unused `isDark` locals removed; deprecated colour calls replaced; `const` where possible. |
| `pages/Customer/contact_support_page.dart` | Unused `_glowCircle` helper and `isDark` local removed; deprecated colour calls replaced. |
| `pages/Customer/create_post_page.dart` | Unused `isDark` local removed; deprecated colour calls replaced. |
| `pages/Customer/customer_profile_setup_page.dart` | Unused `_glowCircle` helper, `isDark` and `isTablet` locals removed; deprecated colour calls replaced. |
| `pages/Customer/dashboard_placeholder_page.dart` | Unused `_glowCircle` helper, `isTablet` local and `theme_manager` import removed; deprecated colour calls replaced. |
| `pages/Customer/post_applications_page.dart` | Deprecated colour calls replaced; `const` where possible. |
| `pages/Customer/widgets/comments_sheet.dart` | Deprecated colour calls replaced; `const` where possible. |
| `pages/Customer/widgets/post_card.dart` | Unused `isDark` local removed; deprecated colour calls replaced; `const` where possible. |
| `pages/Programmer/programmer_dashboard_page.dart` | Unused `isDark` local and `main.dart` import removed; deprecated colour calls replaced. |
| `pages/Programmer/programmer_home_page.dart` | Unused imports (`foundation`, `theme_toggle`, `notification_bell`, `theme_manager`) and `isDark` local removed; deprecated colour calls replaced. |
| `pages/Programmer/programmer_profile_setup_page.dart` | Unused `_glowCircle` helper and `isDark` local removed; deprecated colour calls replaced. |
| `pages/admin/admin_add_admin_page.dart` | Unused `_glow` helper, `isDark` local and `theme_manager` import removed; deprecated colour calls replaced. |
| `pages/admin/admin_dashboard_page.dart` | Unused `_orb` helper and `theme_manager` import removed; deprecated colour calls replaced. |
| `pages/admin/admin_posts_page.dart` | Deprecated colour calls replaced; `const` where possible. |
| `pages/admin/admin_statistics_page.dart` | Deprecated colour calls replaced; braces added to one-line `if`s. The PDF export is untouched. |
| `pages/admin/admin_support_page.dart` | One unused `isDark` local removed (the one used in `build` stays); deprecated colour calls replaced. |
| `pages/admin/admin_user_form_page.dart` | Unused `theme_manager` import removed; deprecated colour calls replaced. |
| `pages/admin/admin_users_page.dart` | Unused `isDark` local removed; deprecated colour calls replaced. |
| `pages/admin/admin_verification_details_page.dart` | Unused `_glow` helper, `isTablet` local and `theme_manager` import removed; deprecated colour calls replaced. |
| `pages/admin/admin_verifications_page.dart` | Unused `_glow` helper and `theme_manager` import removed; deprecated colour calls replaced. An unused `userId` local was removed (a plain read of `p['userId']`). |
| `widgets/custom_toast.dart` | Unused `isDark` local removed; deprecated colour calls replaced. |
| `widgets/notification_bell.dart` | Unused `isDark` local removed; deprecated colour calls replaced. |
| `widgets/theme_toggle.dart` | Deprecated colour call replaced. |

## Cleaned as part of R1 (layout commits)

| File | What changed |
|---|---|
| `pages/Common/login_page.dart` | Unused animation fields, `maxWidth`, locals and imports removed after the layout moved to `DLAuthScaffold` (`a657b9c`). |
| `pages/Common/signup_page.dart` | Same as sign in. |
| `pages/Common/verify_code_page.dart`, `forgot_password_page.dart`, `reset_verify_page.dart`, `reset_password_page.dart`, `set_password_page.dart` | Unused animation fields, `maxWidth`, `isDark` locals and decorative helpers removed with the new layout. Handlers and validators are unchanged. |
| `pages/Common/welcome_page.dart` | Its own grid painter, step card and footer replaced by the shared ones (`1d06e9a`). |
| `pages/Customer/customer_home_page.dart` | The stale `hide PostService` removed; empty feed uses `DLEmptyState` (`f8b4002`). |
| `pages/Customer/user_profile_page.dart`, `search_users_page.dart`, `customer_support_messages_page.dart`, `pages/Programmer/programmer_saved_posts_page.dart` | Empty states moved onto `DLEmptyState`, same wording (`f8b4002`). |
