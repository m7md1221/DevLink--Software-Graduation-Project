# Arabic strings kept for the translation phase

**For:** whoever adds the Arabic translation and the language switch.
**Why this file:** the UI now shows one language at a time. The small Arabic lines that sat under English text were removed in R1 and are kept here, with their English counterpart, so nothing is lost. A native speaker reviews all Arabic before release (DESIGN_SYSTEM.md §7).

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
