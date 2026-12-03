# Autopilot log

Instructions: [AUTOPILOT.md](AUTOPILOT.md). Decisions for the owner: [NEEDS_YOU.md](NEEDS_YOU.md).

Branch `feature/clear-scope`; start commit `37343d0` (2026-12-03). Baselines: Flutter analyzer 34 issues, 93 Flutter tests.

## Phases

| Phase | Status | Commits | Notes |
|---|---|---|---|
| P1 Tour fixes | done | `60b8a6e`…`b80cbae` | KI-74 partly resolved; KI-75 |
| P2 Reviews | done | `cb47ad6`…`8a1df23` | migration `AddEngagementReviews` applied after a verified backup |
| P3 Messaging | done | `9eb33e7`…`c9ba271` | migration `AddEngagementMessages` applied after a verified backup; KI-76 |
| P4 KI-69, KI-70 | todo | | |
| P5 M2.13, M2.14 | todo | | |
| P6 Standout research | todo | | |
| P7 Standout features | todo | | |
| P8 Arabic | todo | | |
| P9 Demo data | todo | | |
| P10 Final pass | todo | | |

## Entries

### P1 Tour fixes — done (2026-12-03)

- Built: admin Sign out button; programmer "My profile" redesign; admin verification accents; welcome footer spacing at 360; weather/clock/GPS and "Pro tip" cards removed from both homes, fake Communities card removed from the profile page.
- Tests: backend 762/762; Flutter 93/93; analyzer 24 issues (baseline 34, 0 errors); web build OK.
- Runtime: homes, profiles, admin dashboard and verifications at 360 and 1280, light and dark (29 captures in `.local/captures/p1/`, 8 JPEGs in `design/after/p1/`). Sign out for all three roles lands on the welcome page (admin: staff sign-in); the latest session row of each is `Revoked`/`Logout`; Back showed no private page.
- Commits: `60b8a6e`, `0d0f1f5`, `d13127c`, `7bda3bc`, `1119728`, `b80cbae`; pushed. Scans clean.
- Open: KI-75 (unused weather/location services kept to avoid lockfile changes). The customer home FAB overlaps the last card at 360 (pre-existing, cosmetic).

### P2 Reviews — done (2026-12-04)

- Built: `EngagementReviews` table and migration; `POST /api/Engagements/{id}/reviews` (parties of a completed engagement, once each, rating 1–5 plus a 10–1000 character plain-text comment, `ReviewWrite` limit); double-blind reveal when both are in or 14 days after completion; review block on the engagement page; profiles show the average or "New on DevLink", each review with "criteria met n/m"; applicant comparison uses the visible average; Active work shows "Leave a review".
- Tests: backend 778/778; Flutter 96/96; analyzer 24; web build OK.
- DB: verified backup (`devlink-db-2026-12-03`), throwaway migration test, CHECKDB clean, row counts unchanged.
- Runtime: customer, then programmer reviewed the completed falafel engagement in the browser; hidden, then revealed; profile updated. 6 JPEGs in `design/after/p2/`.
- Open: none new. Pre-existing: the old `GET Posts/{id}/applications` list still returns applicant emails to the post owner (KI-53); handled in P5.

### P3 Messaging — done (2026-12-04)

- Resumed after a crash of the previous session; its uncommitted P3 code was reviewed and kept. Two fixes on top: the thread no longer starts overlapping polls and keeps messages in id order; the send button now has readable contrast in both themes.
- Built: `EngagementMessages` and `EngagementMessageReads` tables and migration; `GET/POST /api/Engagements/{id}/messages`, `POST …/messages/read`, `GET /api/Engagements/messages/unread` (parties only, plain text 1–2000 characters, markup refused, `MessageWrite`/`MessageRead` limits); thread on the engagement page (5 s polling), unread badge on the Active work icon in both homes (30 s), "n new messages" chip in Active work. Cancelled engagements keep history but take no new messages.
- Tests: backend 790/790; Flutter 99/99 (engagement goldens updated for the new section); analyzer 24; web build OK.
- DB: verified backup (`devlink-db-2026-12-04`, SHA-256 matches inside and outside the container), throwaway up/down/up/idempotent test, CHECKDB clean before and after, row counts unchanged.
- Runtime: customer (light) sent a message on the carpentry engagement, HTML was refused with a clear error; programmer (dark) saw "1 unread message" on the home badge and "1 new message" in Active work, read it, replied, and the badge cleared; the customer's open page showed the reply through polling. 5 JPEGs in `design/after/p3/`.
- Environment: Flutter must run from `C:/flutter-3.47.9`; the 3.38.7 on PATH re-resolves and rewrites `pubspec.lock` and the plugin registrants. That happened once in this session and was restored; the lockfile is unchanged. The old `.local/captures/STOP` (2026-12-03, before P1) was renamed to `STOP.resolved-2026-12-04`, since P1 and P2 signed in fine afterwards.
- Open: KI-76 (polling, no edit/delete). Seeded engagement 5 shows dental-clinic requirements on a carpentry project (P9 rebuilds the seed).
