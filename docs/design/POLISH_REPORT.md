# Design polish report

**For:** the project owner and partner, reviewing the visual pass on `feature/clear-scope`.
**Scope:** visual only. Behaviour, API calls and the partner's features are unchanged: the backend suite passes 762/762 and the Flutter suite 65/65 after the pass.
**Reference:** [DESIGN_SYSTEM.md](../DESIGN_SYSTEM.md), [colour-mapping.md](colour-mapping.md).
**Screenshots:** `docs/design/after/polish/before/` and `after/`, named `<screen>-<360|1280>-<light|dark>.png`.

## 1. Summary

| | Before | After |
|---|---|---|
| Hard-coded colours in screens and widgets | 1,509 | 0 (plus 8 in Google's sign-in button, kept for Google's brand rules) |
| Hard-coded font sizes | 341 | 0 |
| Hard-coded radii | 397 | 0 |
| Hard-coded paddings (`EdgeInsets` numbers) | 395 | 0 |
| Hard-coded gaps (`SizedBox` 1–48) | 490 | 0 |
| Letter-spacing other than 0 | 76 | 0 |
| Physical left/right (breaks RTL) | 178 | 0 |
| Weights 800/900/bold (not bundled) | 237 | 0 |
| Gradients | 58 | 0 |
| Box shadows on cards | 77 | 0 |
| Icon buttons without a label | 27 | 0 |
| Analyzer issues (errors) | 444 (0) | 292 (0) |

## 2. Foundation (phase 1)

- **Tokens.** `DevLinkTokens` gained the type scale (`fontMicro` … `fontDisplayLarge`), icon sizes, `radiusFull`, elevation levels, motion durations and `space2xs`. `context.cs`, `context.dl`, `context.tt`, `context.gutter` and `context.motion()` (`lib/theme/dl_context.dart`) give short access, and `motion()` returns zero under reduced motion.
- **Mapping.** Every replacement follows the reviewed table in [colour-mapping.md](colour-mapping.md). Local palettes built from `isDark ? a : b` pairs became one token each. The old per-role colours (violet programmer, green customer, blue admin) became the one primary colour.
- **Theme.** Choice chips: a selected chip now has a tinted fill, a 2 dp primary border and a check, instead of a faint grey. Visible keyboard focus, hover and pressed colours. Bottom-bar, switch and progress-track styling. One fade page transition.
- **Shared components** (`lib/widgets/dl/`): button styles for destructive actions and a loading label that keeps its width; section header; avatar with an initials fallback (never a broken image); empty, error and skeleton-loading states (the skeleton stops pulsing under reduced motion); confirmation dialog; snackbar; the signed-in top bar with labelled actions; the wordmark.

## 3. Per screen (phase 2)

| Screen | What changed |
|---|---|
| Welcome | Rebuilt on the surface background: wordmark bar, headline, three facts that are true of DevLink, and role cards as whole-row buttons with hover and focus. Orbs and the gradient were removed. The entrance animation is skipped under reduced motion. |
| Sign in | One card with labels above the fields, autofill hints, a labelled show-password button, LTR email and password, and "Sign in" (was "LOGIN") with a loading label. Two columns from 900 px. |
| Sign up | Same pattern. The account type is a radio-like card pair that stacks below 340 px, so "Programmer" no longer breaks mid-word. |
| Verify, forgot, reset, set password | Tokens and sentence case. Decorative circles and the "Your data is secure and encrypted" footer were removed (it claimed more than the app guarantees). |
| Customer and programmer home | The gradient bar is replaced by the shared surface top bar; actions show labels from 900 px and tooltips below. The bell has a label, an unread count and a directional badge. The mark-only wordmark below 400 px stops the actions from crowding it. Sentence-case side panels. |
| Post card | 8 dp card radius, flat border, and the "Assigned" pill is the standard status chip. Money ranges keep word joiners so "$150–300" never breaks. |
| Project wizard, details | Tokens only. These screens were already on Blueprint. |
| Apply form | Chips use the new selected state. |
| Compare applicants | Skeleton, empty and error states from the shared components. Verified chip only from the server field. |
| Application details | Tokens only. |
| Engagement page | Below 600 px the status chip moves under the title and under each requirement, so text keeps the full width. |
| Delivery form, review screen | Choice chips lost their icons (the check drew over them as a grey disc). The selected answer is now clear. The status chip sits under the requirement text, and the error shows on the requirement it concerns. |
| My applications, Active work | Status and "Your turn" chips sit under the text, so titles no longer squeeze at 360 px. Shared states. |
| Notifications | The menu uses tokens; approvals use a plain check, since the verified icon is reserved for the verified badge. |
| Profile | A quiet surface band instead of the solid colour cover, the shared avatar, a labelled "Verified" badge with its explanation tooltip, and a role chip. |
| Support | The app bar text is readable again (it was white on the new surface bar). Faint scattered icons were removed. The unread badge is directional. |
| Admin | Dark-mode text that had become dark on dark is fixed (multi-line `isDark` ternaries are now one token). The hero is a card, not a pill. Filter pills use the chip radius. User emails truncate on one line. Selection glows were removed. |

**Copy:** 65 Title Case labels and 14 all-caps buttons are now sentence case ("Sign in", "Send message", "Suggested people"). Proper nouns keep their capitals.

## 4. Self-review (phase 3)

Each round photographed all 30 screens at 360 and 1280 px in light and dark (120 images) and reviewed them on contact sheets.

- **Round 1** found: dark text on dark in the admin dashboard; white text on the new light app bars; a pill-shaped admin hero; money ranges breaking across lines; squeezed titles in Active work, My applications and the engagement page; a crowded programmer top bar; emails breaking per character in admin users; "Programmer" breaking in sign-up; and Title Case headings. All of these were fixed.
- **Round 2** confirmed those fixes and found: all-caps buttons, two remaining selection shadows, and the choice-chip icon disc. All of these were fixed.
- **Golden tests** (`test/golden/`) cover the engagement page (light and dark), Compare applicants, the review screen, the delivery form, the two forms with a chosen answer, and Active work, each at 360 and 1280. They fail on any overflow, and they caught two real bugs during the pass: a skeleton overflow and invisible chip labels.

## 5. What remains, and why

| Item | Why it is left |
|---|---|
| 163 `withOpacity` tints of tokens | They derive from tokens, so they follow the theme. Converting them to named tokens is a larger API change for little visual gain. |
| 147 layout dimensions (avatar sizes, image heights, max widths) | These are layout sizes, not spacing tokens. The design system keeps them numeric. |
| 30 hand-set animation durations in older screens | They are short and decorative. Only the welcome screen, skeleton and theme toggle honour reduced motion so far. |
| The older screens keep their own structure (sidebars, weather and tip cards) | Restructuring them would change features the partner owns. This pass changed their look, not their content. |
| Admin user rows at 360 px truncate the email hard | Readable with an ellipsis. A stacked row layout is a small follow-up. |
| The forgot-password and verify screens keep their centred icon header | They now use tokens and the same colours. Moving them to the sign-in layout is a small follow-up. |
| RTL is directional in code but not yet exercised | There is no Arabic locale in the app yet, so it could not be screenshotted in RTL. |
| 200% text scale | Checked in the goldens at 1×. Layouts use minimum heights, but no 200% screenshot set was taken. |
| Notifications at 360 px | The screenshot shows the feed: the capture opens the menu at 1280 px, and resizing the window closes it. It is captured at 1280 px. |
| The before set has 117 of 120 images | Project details has only its 1280 light "before"; the other three variants could not be reached in the original build's feed at the time. Eight screens were captured later from a separate build of the pre-pass commit (`7fc4226`). |

## 6. Where to look first

1. **Engagement page** (`17-engagement-customer-*`, `34-engagement-programmer-*`): the core flow, in both roles.
2. **Review delivery** (`18-review-delivery-*`) with a chosen answer (`test/golden/goldens/review-chosen-*`): the selected-chip fix.
3. **Customer home** (`10-customer-home-*`): the new top bar and post card, in dark at 360.
4. **Sign in and sign up** (`02-login-*`, `03-signup-*`): the rebuilt auth pattern.
5. **Admin dashboard** (`40-admin-dashboard-*-dark`): the dark-mode contrast fix.
