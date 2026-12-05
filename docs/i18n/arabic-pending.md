# Arabic strings kept for the translation phase

**For:** whoever adds the Arabic translation and the language switch.
**Why this file:** the UI now shows one language at a time. The small Arabic lines that sat under English text were removed in R1 and are kept here, with their English counterpart, so nothing is lost. A native speaker reviews all Arabic before release (DESIGN_SYSTEM.md §7).

## Status after the audit (2026-12-05)

The P8 to-do list below is mostly done. Every literal `tr()`/`trf()` key now has an Arabic entry, and a test enforces this. About 720 entries in total.

Also done:
- The interpolated strings use `trf()`.
- Material's own labels come from `flutter_localizations`.
- The home sidebar, statistics, roles and validators are translated.
- The programmer profile and the customer's own profile have a settings card with the language and theme switches.

Still English:
- Server messages: timeline, notifications and errors.
- User content.
- AM/PM in post times.

All of the Arabic still needs a native speaker's review.

## Status after P8 (2026-12-05)

**Built:** an English/Arabic switch (a button labelled "العربية" / "English" next to the theme button on the welcome, sign-in, profile and admin screens), remembered on the device. Arabic turns the whole app right-to-left. Text goes through `tr()` with the dictionary in `frontend/lib/l10n/ar.dart` (about 510 entries: every plain UI string in `lib/pages` and `lib/widgets`, the shared formatters, the project templates). Missing entries fall back to English.

**Bidi rule:** `trf()` and `ltr()` wrap numbers, money, dates and counts in a left-to-right isolate (U+2066 … U+2069), so "$300–500", "15/12/2026" and "2/5" never reorder inside Arabic sentences. A test checks this.

**Still English in Arabic mode (to do):**
- About 45 strings built with interpolation (counts in headers, some status lines) in 31 files, and a few `a ? 'x' : 'y'` choices. Find them with `grep -rnE "(Text\(|label: |title: |message: )'[^']*\\$" frontend/lib`.
- Messages written by the API (errors, timeline entries, notifications).
- Material's built-in labels (date picker, "Paste", back-button tooltips): Arabic for those needs `flutter_localizations`, a new dependency that changes the lockfile, so it was not added (NEEDS_YOU #6).
- Content people write (project titles, messages) keeps its own language; English text inside the RTL layout can show its final full stop on the left (KI-78).

**Review:** all Arabic in `ar.dart` was written by the autopilot and needs a native speaker's pass before release.

## Removed from screens (R1)

| Where it was | English shown now | Arabic (removed) | Note |
|---|---|---|---|
| Welcome, under the hero | Projects with clear scope, delivered requirement by requirement. | منصتك الأولى للربط بين المبرمجين وأصحاب المشاريع | Old tagline, not a translation of the new headline. Translate the new headline instead. |
| Sign in, admin subtitle | Review projects, accounts and support requests. | دخول لوحة التحكم وإدارة النظام | Old wording; translate the new subtitle. |
| Sign in, customer subtitle | Post projects with clear requirements and compare applicants. | تسجيل الدخول لاستعراض الخدمات وإنشاء الطلبات | Old "services & orders" wording; do not reuse. |
| Sign in, programmer subtitle | Find projects, apply with your plan and deliver against each requirement. | تسجيل الدخول لإدارة المهام وتسليم المشاريع | Old wording; translate the new subtitle. |
| Sign in, fallback subtitle | Sign in to continue to DevLink. | تسجيل الدخول للمتابعة | |

## Error messages replaced with English in R2 (KI-72)

| Where | Arabic (removed) | English shown now |
|---|---|---|
| Sign in, empty fields | الرجاء إدخال البريد وكلمة المرور | Enter your email and password. |
| Sign in, server unreachable | تعذّر الاتصال بالخادم | We couldn't reach DevLink. Check your connection and try again. |
| Profile setup, photo picker error | تعذّر اختيار الصورة: $e | We couldn't open that photo. Try another file. (the raw exception text is no longer shown) |
| Programmer setup, CV picker error | تعذّر اختيار الـ CV: $e | We couldn't open that CV. Try another file. |
| Programmer setup, certificate picker error | تعذّر اختيار الشهادة: $e | We couldn't open that certificate. Try another file. |

## Project templates (P7.2)

The Arabic text of all five templates is already written in `frontend/lib/data/project_templates.dart`
(`ProjectTemplate.ar`). The wizard calls `template.text('en')` for now; P8 passes the app language instead.
The UI strings around the picker ("Start from a template (optional)", the hint and "Template added…") still need Arabic.

## Scope changes (P7.3)

All strings in `frontend/lib/widgets/dl/scope_change_widgets.dart` (section, statuses, dialog) and the server's timeline and notification texts for scope changes ("Scope version N agreed by both parties: …") still need Arabic. Amounts and day counts follow the bidi rule (isolated LTR).

## Verified portfolio (P7.4)

Strings in `frontend/lib/widgets/dl/portfolio_widgets.dart` ("Verified portfolio", "Verified on DevLink", the privacy note, buttons) still need Arabic. Dates follow the bidi rule.
