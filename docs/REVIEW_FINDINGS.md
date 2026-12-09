# Review findings (review video)

From the personal review recording `.local/videos/review-ar.mp4` (16:21). Times point to that video. The status of each finding is in [Status](#status) at the end.

**23 findings:** 3 Major, 15 Minor, 5 Cosmetic.

- **Major**: blocks or misleads a user in a main flow.
- **Minor**: works, but is wrong, untranslated, slow or confusing.
- **Cosmetic**: looks off; no effect on the flow.

Screens that are slow were cut from the video. The "Slow" entries give the real wait time.

## Major (3)

| Time | Screen | Finding |
|---|---|---|
| 6:05 | Submit delivery (AI pre-check) | Gemini answered 503 (overloaded) and the panel shows "AI suggestion unavailable" with a "Check again" button. 3 of the first 6 AI calls in this session failed this way (pre-check, scope change draft, mediation brief); the app does not retry a 503 by itself, so each failure costs the user a manual retry. The message does not say the problem is temporary. |
| 6:59 | Propose a change | AI scope change draft answered "AI suggestion unavailable" (Gemini 503) in the first take; the form stayed empty and Send proposal only showed a validation error, so a non-technical customer is stuck. Re-recorded in the next chapter after a retry. |
| 11:10 | Engagements that need help | AI mediation brief ("Prepare a brief"): "AI suggestion unavailable" (upstream 503 or timeout); the panel offers "Check again" |

## Minor (15)

| Time | Screen | Finding |
|---|---|---|
| 0:37 | Sign up | Slow: 34.8 s until the screen was ready (cut from the video) |
| 4:01 | Programmer home (domain chips) | The domain filter chips are announced as checkboxes ("Web" checkbox). If they are meant as one choice at a time (All domains or one domain), a radio group would describe them better; to check. |
| 6:43 | Review delivery | Slow: 9.4 s until the screen was ready (cut from the video) |
| 7:11 | Propose a change | Slow: 8.2 s until the screen was ready (cut from the video) |
| 10:07 | Contact support | The send button shows a hard-coded "SENDING..." (not translated, all caps) while sending (contact_support_page.dart:505). |
| 10:12 | Contact support | The link to the member's own messages is labelled "Received messages" but opens a page titled "My messages"; the two names for one thing are confusing. |
| 10:12 | My messages (member, 1440) | At laptop width the list is a single narrow row in the top half of an empty page; no detail pane, so the admin reply needs another tap to read. |
| 10:50 | Verification details (admin) | The back arrow in the app bar has no accessible name (screen readers announce just "button"), unlike the other pages where it is "Back". Browser Back also did not return to the dashboard. |
| 11:10 | Engagements that need help | Slow: 7.3 s until the screen was ready (cut from the video) |
| 12:27 | Home (Arabic) | The notifications bell is announced as "Notifications, 1 unread" in English while the app is in Arabic (screen-reader label not translated). |
| 12:35 | Engagement (Arabic) | Untranslated UI strings in Arabic: "requirements" after "قُبل 5 من 5", and the review headings "Your review" and "From the programmer". Cause: review_widgets.dart:253-257 passes the review headings without tr(). |
| 12:35 | Engagement (Arabic) | Timeline events are stored as English sentences ("Delivery 1 submitted: 4 of 4 requirements marked met", "Scope version 2 agreed by both parties ...", "Engagement completed: criteria met 4/5"), so they stay English in Arabic mode. |
| 13:20 | Project details (390, Arabic) | Section headings "The problem" and "Who will use it" stay English in Arabic: project_details_page.dart:195-196 passes the literal text without tr() (the Arabic strings already exist in ar.dart). |
| 13:57 | Compare applicants (390, Arabic) | At 390 px the compare table shows only applicant, sent date and part of the requirements column; level and points are off screen with no visible hint that the table scrolls sideways. |
| 14:09 | Admin dashboard (390, Arabic, dark) | After an admin sign-in the dashboard opened in English and light mode although Arabic and dark were saved on this browser (the same steps kept the saved choice for a customer); switched on camera instead. |

## Cosmetic (5)

| Time | Screen | Finding |
|---|---|---|
| 9:10 | Programmer home feed | Seed data includes "A very long project title that keeps going ..." (a wrapping test post) in the live feed; it looks like test data in a demo. |
| 10:07 | Contact support | "Your Account Info" shows the member's own name and email above the form; fine for privacy (own data) but it repeats what the member already knows and pushes the form down. |
| 11:01 | Support messages (admin) | Each row shows the sender's email next to the name; needed for admins, but the whole row reads as one block. A separate email line would be easier to scan. |
| 12:27 | Home (Arabic) | Post times show "2:04 PM" with a Latin AM/PM marker in Arabic mode; dates elsewhere use 24-hour time. |
| 12:35 | Engagement (Arabic) | English user text inside RTL layout puts the final period at the start of the line (".The system automatically sends ...", ".You · 08/12/2026"); the text needs its own LTR direction. |

## Checked and fine

- Live updates without a reload: customer to programmer messages, programmer to customer messages, the admin reply on the member's support page, and a new support request on the admin page.
- Emails are never visible on screen. They are blurred on sign up, verification, users, contact support and admin support.
- Phone width (390 px) and Android: no overflow or clipped layouts were seen apart from the compare table above.
- Dark mode (laptop, phone web) and Arabic RTL work on all main screens shown.

## Status

Fixed on `feature/clear-scope`. Each row names the commit with the fix.

### Major

| Finding | Status |
|---|---|
| AI pre-check, scope change draft and mediation brief fail on a Gemini 503 | Fixed in 66ff055. A busy answer (408, 429, 500, 502, 503, 504, a dropped connection or a timeout) is retried up to twice, after 0.3 s and 0.8 s, inside the 10 s budget of one action. The last try uses `AI:FallbackModel` when it is set. The action counts once against the hourly limit. If every try fails, the panel says "The AI assistant is busy right now. Try again in a moment." with a **Try again** button. Tests: `AiRetryTests` (fake client: busy, timeout, fallback, quota, budget). |
| Scope change draft fails and the form stays empty | Fixed in 66ff055 and d4100b4. The form stays usable: the customer's idea is copied into the change text so nothing is lost, and the busy message offers **Try again**. |
| Mediation brief fails | Fixed with the retry above (66ff055). |

### Minor

| Finding | Status |
|---|---|
| Sign up: 34.8 s | Fixed in 51ff683 and 43321e0. Two causes: the web app loaded its renderer (CanvasKit) from www.gstatic.com before showing anything, and the first API request after a start paid for EF Core model building and the first database connection (5.7 s on "Send verification code"). The renderer now loads from the app itself, and the API warms up in the background at start. Measured after the fix: app shell 2.3 s on a cold browser; opening the sign-up form 0.8 s; send code 1.6 s for the first request after a start and 0.03-0.05 s after that; verify code 0.4 s; create account 1.0 s. Email was already sent through the background queue, so it never blocked the request. |
| Review delivery 9.4 s, propose a change 8.2 s, engagements that need help 7.3 s | Fixed by the same two changes (51ff683, 43321e0); see "Slow screens" below. |
| Domain chips announced as checkboxes | Fixed in d4100b4. They are one choice at a time, so they are now announced as radio buttons ("Web, radio, not checked"). Checked in the browser. |
| "SENDING..." hard-coded | Fixed in d4100b4: "Sending…" through `tr()`. |
| "Received messages" opens "My messages" | Fixed in d4100b4: the link is now "My messages". |
| My messages at 1440: narrow, reply needs another tap | Fixed in d4100b4: a centred 820 px reading column; the newest request opens expanded, so its reply shows at once (and counts as read). |
| Admin back arrow has no accessible name | Fixed in d4100b4: all icon-only back, sign-out, send and delete buttons have a name ("Back"; in Arabic "رجوع"). New test `icon_labels_test.dart` fails on any icon-only button without one. Browser Back is not wired to in-app pages (the app has no URL routes); left as is. |
| Notifications bell label in English | Fixed in d4100b4: "الإشعارات، 1 غير مقروءة". |
| Untranslated engagement strings and review headings | Fixed in d4100b4. |
| Timeline in English | Fixed in f24f1d5 and 70695ae. Timeline events, notifications and server messages are stored in English and shown in the reader's language when they are read (`Accept-Language`), so existing rows and the demo data are covered without a migration. People's own words (titles, reasons) are kept as written. |
| Project details headings | Fixed in d4100b4. |
| Compare at 390 px | Fixed in d4100b4: below 600 px each applicant is a card with level and points next to the name, then amount, duration, requirements, rating and date; a "Sort by" list replaces the column headers. The laptop table is unchanged. |
| Admin sign-in ignored the saved language and theme | Could not be reproduced: signing in as admin with Arabic and dark saved opens the dashboard in Arabic and dark (checked at 390 px). The recording's sign-in helper cleared the browser storage before every sign-in, which removed the saved choice; the app code is the same for every role. |

### Cosmetic

| Finding | Status |
|---|---|
| Long test-like seed title | Fixed in 632336b: now "Season price list and wholesale requests for an olive oil cooperative in the hills near Nablus" (still long, so wrapping stays covered); the seed renames existing rows. |
| "Your Account Info" | Fixed in d4100b4: replaced by one line, "The reply from the support team appears in My messages." |
| Admin support rows: name and email in one block | Fixed in d4100b4: name and email on separate lines. |
| "2:04 PM" in Arabic | Fixed in d4100b4: 24-hour time like every other date. |
| Final period at the start of English text in Arabic | Fixed in f24f1d5 (server text: people's words are isolated) and 3a66c60 (problem, users, requirements, messages, notes and dispute text take their own direction). Post cards, project titles in lists, comments, proposals, support messages, review comments and delivery answers were missed and are fixed in bb1c60e, with a test that fails if a field people wrote is shown without its direction. |

### Slow screens

Measured in the browser after the fixes (release web build, laptop, warm API):

| Screen | Ready | Slowest API call |
|---|---|---|
| Sign up form | 0.8 s | send code 1.6 s right after an API start, 0.05 s after that |
| Engagement (three tried) | under 1.9 s | 0.15 s |
| Propose a change (dialog) | opens at once | its only request (AI status) 0.07 s |
| Engagements that need help (admin) | not timed | its list request 0.06 s |

No request blocks on email: codes and notices go through the background email queue. The AI buttons answer within the 10 s budget per action (see the Major rows).

### Android

The release APK on the emulator (API 36), in Arabic: dark mode switches on and off from the header, and the choice survives closing the app (checked on the welcome screen). One fix (e5c81fc): the status bar icons now follow the app's theme, so they stay readable on dark pages that draw their own header.

### Also done

- Every server answer message has an Arabic text (about 200), and a source-scanning test fails when a new message has none (70695ae).
- A test fails on English text put straight into a widget, label, toast or validator without `tr()`, and on fallback messages with no Arabic entry (d4100b4).
- `tools/reset-demo.ps1` now ends every session left from before the reset (632336b).
- System health: "Live connections" is now "Open live pages", and "Active sessions" is now "Sessions not expired" (d4100b4).
- Not changed: the admin statistics PDF export stays in English. It is an admin-only file, and an Arabic PDF needs the Arabic font embedded and right-to-left table layout in the PDF code; logged in `docs/NEEDS_YOU.md`.
