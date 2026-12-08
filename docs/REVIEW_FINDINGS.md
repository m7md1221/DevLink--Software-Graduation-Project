# Review findings (review video)

From the personal review recording `.local/videos/review-ar.mp4` (16:21). Times point to that video. Nothing here has been fixed yet.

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
