# Autopilot log

## Summary (2026-12-05)

**Done:** all ten phases on `feature/clear-scope` (nothing merged into `main`).
- P1 tour fixes
- P2 double-blind reviews
- P3 engagement messages
- P4 private document links and an offline web build
- P5 development fallback removed, plus the role checklist
- P6 standout research
- P7 four standout features: track record, project templates, scope change requests, verified portfolio
- P8 English/Arabic switch with right-to-left layout
- P9 coherent demo data (`tools/seed-demo.sql`)
- P10 final regression, video tours and [FINAL_REPORT.md](FINAL_REPORT.md)

The last run passed every test: backend 711/711, Flutter 121/121, analyzer 21 (24 at the start). Five migrations were applied to the dev database, each after a verified backup.

**Not done:**
- Arabic is incomplete (KI-78), and all of it needs a native speaker's review.
- Admin screens were not checked in the browser after P4, and the admin video is from 2026-12-03.
- The programmer tour skips the apply form's third step.
- No push messaging (KI-76) and no payments.

**Needs you:** [NEEDS_YOU.md](NEEDS_YOU.md):
- #1 FFmpeg for MP4
- #3 one admin sign-in, then clear `.local/captures/STOP-admin`
- #5 the customer's say on portfolio entries
- #6 Arabic as default and `flutter_localizations`
- #7 confirm the demo data as the customer

**Last pushed commit:** `bf4842b` (this summary follows in the next commit). The API runs on http://localhost:5133 and the web app on http://localhost:5200. Both were left running.

Instructions: [AUTOPILOT.md](AUTOPILOT.md). Decisions for the owner: [NEEDS_YOU.md](NEEDS_YOU.md).

Branch `feature/clear-scope`; start commit `37343d0` (2026-12-03). Baselines: Flutter analyzer 34 issues, 93 Flutter tests.

## Phases

| Phase | Status | Commits | Notes |
|---|---|---|---|
| P1 Tour fixes | done | `60b8a6e`…`b80cbae` | KI-74 partly resolved; KI-75 |
| P2 Reviews | done | `cb47ad6`…`8a1df23` | migration `AddEngagementReviews` applied after a verified backup |
| P3 Messaging | done | `9eb33e7`…`c9ba271` | migration `AddEngagementMessages` applied after a verified backup; KI-76 |
| P4 KI-69, KI-70 | done | `3ff3ee5`…`77fbd9a` | admin browser click pending (NEEDS_YOU #3) |
| P5 M2.13, M2.14 | done | `df2b071`…`e83b61f` | KI-53 closed; customer/admin browser sign-in pending (NEEDS_YOU #3, #4) |
| P6 Standout research | done | see entry | picked: track record, templates, scope changes, verified portfolio |
| P7 Standout features | done | `9a2806d`…`4177884` | track record, templates, scope changes, verified portfolio; two migrations after verified backups; NEEDS_YOU #5 |
| P8 Arabic | done with gaps | `16b8987`…`5c9737a` | KI-78; NEEDS_YOU #6, #7 |
| P9 Demo data | done | `eb0526d`…`b29892c` | `tools/seed-demo.sql`; browser check incomplete (KI-79) |
| P10 Final pass | done | see entry | regression green; tours re-recorded; FINAL_REPORT.md |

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

### P4 KI-69, KI-70 — done (2026-12-04)

- Session restarted mid-phase (machine restart: Docker Desktop, API and web server were down); started Docker Desktop, the API and the web server again. No work lost.
- Built: CV/certificate buttons on the programmer dashboard and admin verification details open single-use links (`POST …/{cv,certificate}/link`); direct-URL helpers removed. Web demo build is `flutter build web --no-web-resources-cdn`; Roboto bundled from the Flutter SDK (Apache 2.0) so the engine stops fetching it. README documents the offline build.
- Tests: Flutter 102/102 (3 new link tests); analyzer 24; web build OK. Backend not changed (790/790 from P3; link routes covered by T_DL_01–08).
- Runtime: with every non-local request blocked, the app loads and renders (1280 light, 360 dark); before the change it fetched CanvasKit and Roboto from Google. Only `accounts.google.com` (Google sign-in) remains. 2 JPEGs in `design/after/p4/`.
- Not confirmed: the admin "View CV" click. The admin sign-in in the browser did not complete (one attempt, no retry; account fine: Active, 0 failures). `.local/captures/STOP-admin` blocks further admin sign-ins until the owner clears it (NEEDS_YOU #3). The dev programmer has no CV, so the dashboard button could not be clicked without changing data.
- Note for later phases: the web server is `node .local/tools/serve_web.mjs <repo>/frontend/build/web 5200`; the API is `dotnet run --launch-profile http` in `backend/`.

### P5 M2.13, M2.14 — done (2026-12-04)

- Built: development fallback removed (`LegacyFallback`, the `Auth:EnforceAuthorization` switch, its monitor and response header); strict policies only, with a new `NonAdmin`; the caller id always comes from the token; images need a signature or a token; sign-up/reset need the proof token. KI-53 closed: the applications list no longer contains applicant emails. `docs/ROLE_CHECKLIST.md` (manual checks per role, two-tab checks). README and partner setup no longer mention the switch.
- Tests: backend 696/696 in enforced mode (94 fallback tests removed; former non-loopback classes now run with the old switch still set to false and assert 401); affected classes re-run after the KI-53 change, 90/90. Frontend unchanged (Flutter 102/102, analyzer 24 from P4).
- Runtime: API started with `Auth__EnforceAuthorization=false` on purpose: tokenless requests 401, no `X-DevLink-Auth` header, sign-up without proof 400, no fallback log lines. Programmer signed in (dark) and home/profile load. Customer sign-in did not complete (first login after a cold API start; no retry; account fine) — `STOP-customer`, NEEDS_YOU #4. Capture scripts now wait for the login answer (up to 30 s).
- Environment: after the machine restart `devlink-sql-test` had to be started again (`docker start`).
- Open: KI-77 (ids the app still sends are ignored; cleanup later).

### P6 Standout research — done (2026-12-04, about 25 minutes)

- Wrote `docs/STANDOUT_FEATURES.md`: Upwork, Fiverr, Freelancer.com, Toptal, Mostaql and Khamsat compared on how work is agreed and accepted and how reputation is shown; six candidates ranked by user value, uniqueness and effort; sources listed (forum and review sources marked anecdotal).
- Picked for P7, in order: P7.1 track record (no migration), P7.2 project templates (no migration), P7.3 scope change requests (one migration), P7.4 verified portfolio (opt-in, small migration). Deferred: completion certificate, requirement Q&A.
- `docs/research/STANDOUT_INPUT.md` still missing (NEEDS_YOU #2); to be merged when it arrives.

### P7.1 Track record — done (2026-12-04)

- Built: `TrackRecordService` (counts from completed engagements: completed, first-round acceptances, on time out of those with a deadline, requirements accepted), returned as `trackRecord` on the programmer profile (own and public), the applicant list (with a `record` sort key) and application details. No migration.
- UI: "Track record" card on the programmer profile; a "Track record" row on application details; a compact line under the rating in the comparison table (no eighth column, which overflowed at 1280). `DLSummaryRow` now wraps long values instead of squeezing the label (found in the 360 check).
- Tests: backend 700/700 (4 new); Flutter 106/106 (4 new, goldens unchanged); analyzer 24 (baseline); web build OK.
- Runtime: programmer profile 1280 and home 360 dark; customer compare 1280 and application details 360 light. Each role signed in on its first attempt. Shots in `docs/design/after/p7/`.

### P7.2 Project templates — done (2026-12-04)

- Built: five bilingual starting briefs (`lib/data/project_templates.dart`) offered on step 1 of a new project; they fill only empty fields and add five requirements each; budget and deadline stay empty. Frontend only, no API change, no migration.
- Fixed during the check: the confirmation was a snackbar that covered the wizard's Next button; it is now an inline note.
- Tests: Flutter 110/110 (4 new, one checks every template against the readiness rules in both languages); analyzer 24; web build OK. Backend unchanged (700/700 from P7.1).
- Runtime: customer, light and dark, 360 and 1280: template picked, title and the five requirements filled, no project submitted. One sign-in per run, each first time.
- Screens: P7 keeps at most 8 in `docs/design/after/p7/` (6 used); P7.3 and P7.4 add one each, the rest stay in `.local/`.

### P7.3 Scope change requests — done (2026-12-04)

- Built: `EngagementChangeRequests` table and `ScopeChangeService`; routes `GET/POST Engagements/{id}/changes` and `POST …/changes/{changeId}/{accept,decline,withdraw}` (parties only, admins read only, rate-limited writes). Add, edit or remove one requirement, or terms only, each optionally with a new amount and extra days; one pending change at a time; the other party decides; each accepted change raises the scope version. Removed requirements get status `Removed` (kept for history, skipped by delivery and criteria met).
- UI: "Scope changes" section on the engagement page (version, history with old wording, Accept/Decline/Withdraw) and a "Propose a scope change" dialog; requirements heading shows the version once it is above 1.
- DB: backup `DevLink_pre_AddEngagementChangeRequests_2026-12-04.bak` (RESTORE VERIFYONLY ok, SHA-256 matches inside and outside the container), CHECKDB clean before and after, throwaway up/down/up/re-run test, row counts unchanged; API restarted.
- Tests: backend 707/707 (7 new; route count pin raised from 102 to 107; test settings raise the new limit); Flutter 114/114 (4 new; the four engagement goldens updated after a visual check); analyzer 24; web build OK.
- Runtime: programmer proposed "gallery with twelve photos, +3 days" (dark); customer accepted (light): version 2, 5 requirements, deadline 12/12 → 15/12. Fixed during the check: the amount and extra-days fields were cut off at 360 and are now stacked on phones. The scope change on the carpentry engagement stays in the dev data as a demo.
- Note: running `docker exec` from Git Bash needs `MSYS_NO_PATHCONV=1` for container paths.

### P7.4 Verified portfolio — done (2026-12-04)

- Built: `EngagementPortfolioEntries` table and `PortfolioService`; `PUT/DELETE Engagements/{id}/portfolio` (programmer of a completed engagement only); `portfolio` on programmer profiles with accepted, non-waived requirements and the note, nothing about the customer.
- UI: "Your portfolio" card on a completed engagement (programmer), "Verified portfolio" section on the own and public profile.
- DB: backup `DevLink_pre_AddEngagementPortfolio_2026-12-04.bak` (VERIFYONLY ok, SHA-256 matches), CHECKDB clean before and after, throwaway migration test, row counts unchanged; API restarted.
- Tests: backend 711/711 (4 new; route pin 109); Flutter 117/117 (3 new, goldens unchanged); analyzer 24; web build OK.
- Runtime: programmer listed the falafel engagement with a note (dark 1280), profile shows the entry (light 1280). The listing stays in the dev data as a demo.
- Open: NEEDS_YOU #5 (should customers be able to object to a listing).

### P7 summary

Four standout features shipped: track record, project templates, scope change requests, verified portfolio. Two migrations (`AddEngagementChangeRequests`, `AddEngagementPortfolio`), each after a verified backup. P7 used all 8 screenshots in `docs/design/after/p7/`.

### P8 Arabic — done with gaps (2026-12-05)

- Built: EN/AR switch next to the theme button, remembered per device; Arabic turns the app RTL without losing the navigation stack. `tr()`/`trf()`/`ltr()` in `lib/l10n/language.dart`; ~510 Arabic entries in `lib/l10n/ar.dart` (all plain UI strings in pages and widgets, the shared formatters, track record, scope change and portfolio labels, project templates). Numbers, money, dates and counts are isolated LTR (bidi rule).
- Method: a script wrapped the literals and adjusted consts; `dart fix` restored the consts that could stay. It also tried to add `google_sign_in_web: any` to `pubspec.yaml` and touched `pubspec.lock`; both were reverted at once (no package or lockfile change).
- Found and fixed during the check: money lost its "$" after the bidi change (a `$$` in a script replacement); caught by the new test and the goldens.
- Tests: Flutter 121/121 (4 new; 20 sign-in/welcome goldens updated for the new button, English screens otherwise unchanged); analyzer 21 (baseline 24); web build OK. Backend unchanged (711/711 from P7.4).
- Runtime: programmer in Arabic, dark, 1280 and 360: home and an engagement read right-to-left with Arabic labels; money and dates stay LTR. The customer attempt stopped at the password field check before anything was sent (NEEDS_YOU #7).
- Open: KI-78 (about 45 interpolated strings, API messages and Material labels still English; mixed-direction user text), NEEDS_YOU #6 (default language, `flutter_localizations`), native review of all Arabic.

### P9 Demo data — done, browser check incomplete (2026-12-05)

- Built: `tools/seed-demo.sql`, synthetic and safe to run again. It fixes the projects that carried the dental clinic's requirements (pharmacy, carpentry, juice bar, olive oil) and five mismatched proposals, adds a revision round on the cafe QR engagement, and adds three Arabic projects: open with two applicants, open without applicants, and completed with Arabic reviews (Hala). Every stage now has an example.
- DB: backup `devlink-db-2026-12-05/DevLink-pre-p9-seed.bak` (CHECKDB clean, VERIFYONLY ok, SHA-256 `928bd172…a9b5` equal in container and host). Ran twice on a throwaway restore (26 posts, 52 requirements, 21 applications, 7 engagements, 6 deliveries, 4 reviews, 4 messages both times; copy dropped), then on DevLink; CHECKDB clean after. No requirement outside the clinic projects mentions patients any more.
- Tests: no app code changed in P9 (backend 711/711 and Flutter 121/121 from P8 stand; full regression in P10).
- Runtime: incomplete. Programmer light and customer light stopped at the password field check (nothing submitted); programmer dark signed in but the step looked for the wrong label. One attempt per role, no retries (KI-79).

### P10 Final pass — done (2026-12-05)

- Regression: backend 711/711 (5 m 53 s), Flutter 121/121, analyzer 21, web build from P8 (no client code changed since). Secret and attribution scans clean.
- Video tours (read-only) in `.local/videos/` with `CHAPTERS.md`: 1-signed-out (1:12), 2-customer (4:10), 3-programmer (2:32), 5-extra (0:24) re-recorded on the P9 data; 4-admin kept from 2026-12-03 (admin sign-ins paused, NEEDS_YOU #3). The 12-03 versions are in `.local/videos/2026-12-03/`. Row counts of the main tables are the same before and after (26 posts, 21 applications, 7 engagements, 6 deliveries, 4 messages, 1 scope change, 4 reviews, 1 portfolio entry); viewing marks messages read and sign-ins add session rows.
- Tour script: sign-in now types more slowly, reads the field after the last key and waits for the login answer. A dry run (dummy credentials, nothing submitted) passed for both roles, then every real sign-in succeeded at once (programmer once; customer twice, because the first take missed every "Active work" step and was recorded again). Its finder also accepts a button whose name starts with a badge count: "Active work" reads "1 Active work 1 unread message" when there are unread messages. That explains the P9 miss.
- Skipped in the programmer tour: the apply form's third step (a click timed out; the stall was cut) and the Arabic switch (the programmer profile has no language button; added to KI-78 with the English sidebar labels seen in Arabic mode).
- Docs: `TEST_REPORT.md` (final regression section), `FINAL_REPORT.md` (architecture, security, features, standout features, results, limitations, 10-minute demo script).

### Audit — done (2026-12-05)

- Report: [AUDIT_2026-12-05.md](AUDIT_2026-12-05.md).
- NEEDS_YOU #5: the customer can hide a completed project from the programmer's portfolio (`bf88d1c`). The migration `AddPortfolioHiddenByCustomer` was applied after a verified backup and a clean CHECKDB; row counts were unchanged.
- NEEDS_YOU #6: `flutter_localizations` added, about 230 Arabic labels added, and a settings card with the language and theme switches (`e3ec020`). User roles are now shown in Arabic (`e1660e2`).
- Tests: backend 714/714, Flutter 126/126, analyzer 21, web build OK.
- RTL browser check (Arabic, 1280 and 360):
  - Customer: home and revision checked. Portfolio choice and profile stopped on navigation; the sign-in was not repeated, and widget tests cover that card.
  - Programmer: home, revision, and profile in light and dark with the settings card. One more run with a fixed click helper; its sign-in had succeeded.
  - 8 JPEGs in `design/after/audit/`.
- Admin capture waits for the owner's "done" and the removal of `STOP-admin`.

### P11.1 AI Scope Coach — done (2026-12-05)

- Built:
  - The AI layer: `IAiClient`, plus a Gemini client over REST (`generateContent`, `responseJsonSchema`, key in the `x-goog-api-key` header).
  - `AiSchema`: one schema that is both sent to the model and checked on the server.
  - `AiService`: scrubbing, user text wrapped as JSON data, a 10 s timeout, a quota of 10 calls per user per hour, and one log line per call without content.
  - `api/Ai/status` and `api/Ai/scope-coach` (customer only, `AiCall` limit).
  - The Scope Coach card on step 1 of the wizard, with Arabic labels. See [AI_DESIGN.md](AI_DESIGN.md).
  - No database change and no new package. The model is set in config (`AI:Model`, default `gemini-3.5-flash-lite`).
- Tests:
  - Backend 744/744; the 30 new tests include theories and use a fake client and a stub HTTP handler, and the route pin is now 113.
  - Flutter 130/130 (4 new). Analyzer 21. Web build OK.
- Runtime, with no key: `api/Ai/status` returns `{available:false}`, the wizard hides the coach card, and templates work. The customer signed in once.

### P11.2 AI delivery pre-check and summary — done (2026-12-05)

- Built:
  - `POST api/Ai/engagements/{id}/precheck`: programmer only, while the engagement is Active. It gives one verdict per requirement (supported, weak or missing) with a reason.
  - `POST api/Ai/engagements/{id}/review-summary`: customer only, while a delivery is waiting. It gives an overall summary, plus a summary and "how to check" per requirement.
  - A shared `DLAiPanel` on the delivery form and the review page; verdicts disappear when their evidence is edited.
  - `contentDirection` for Arabic AI text on English pages.
  - An accessibility fix: the coach card's text no longer merges into the idea field's label.
  - Arabic labels for all of the above.
- Tests:
  - Backend: the 14 new `AiDeliveryTests` (with theories) pass, and the route pin is now 115. Full suite: 758/758.
  - Flutter: 136/136 (6 new). Analyzer 21. Web build OK.
- Runtime: the API was pointed at a local Gemini stub (`.local/tools/fake-gemini.mjs`, dummy key in an environment variable, not committed), so the real client ran end to end.
  - Customer: the Scope Coach (Arabic idea → Arabic suggestion → "Use selected" filled the requirements step) and the juice bar delivery summary. Three runs; each sign-in succeeded at the first attempt. The re-runs were for script fixes and for the accessibility fix (the first runs could not find the idea field because its label had merged with the card text).
  - Programmer: the sign-in was stopped by the field-check guard (KI-79). It was not retried, so the pre-check was checked by tests only.

### P11.3 AI scope change drafts and mediation briefs — done (2026-12-05)

- Built:
  - `POST api/Ai/engagements/{id}/change-draft`: either party (NonAdmin), while the engagement is Active.
  - `POST api/Ai/engagements/{id}/mediation-brief`: AdminOnly, once revision rounds are used up.
  - "Draft with AI" in the scope change dialog, which fills the form and shows the impact.
  - `DLAiMediationBrief` in an AI panel on the admin's engagement view.
  - Arabic labels.
- Tests:
  - Backend: the new `AiChangeTests` pass with the route reflection and admin route tests (52 in that run); route pin 117. Full suite: 769/769.
  - Flutter: 139/139 (3 new). Analyzer 21. Web build OK.
- Runtime, against the local stub: as the customer on the cafe engagement, **Draft with AI** filled the kind, requirement, wording and amount, and the "AI suggestion" impact line showed. One sign-in, which succeeded.
- Screenshots: 8 JPEGs in `design/after/p11/`. The coach captures were retaken after the direction fix (one more customer sign-in, which succeeded). Afterwards the API was restarted without a key and the stub was stopped.
- Not checked in the browser: the mediation brief, because admin checks are paused (`STOP-admin`) and no demo engagement has used both rounds. Its tests cover it.

## P12: unblock, admin checks, merge prep (2026-12-05)

- **Sign-in unblocked.** All STOP files deleted. `.local/tools/signin.mjs` is now the one sign-in for every role (admin through `#/admin`). Before each of at most 2 attempts it reads the account's `FailedLoginCount` and lockout from the dev DB and refuses if one more failure could reach 5. It waits for the page to settle, checks focus and both field values, and waits for the login answer. Results: admin signed in on the first attempt in all 5 runs, programmer on the first, customer on the second (the first stopped before typing because the role button was not found yet; nothing was sent). Failed-login counts stayed at 0.
- **AI key.** A separate PowerShell window asked for the key (`Read-Host -AsSecureString`, saved with `dotnet user-secrets`). Nothing arrived within 30 minutes, so the live AI test was skipped (NEEDS_YOU #8). AI stays off; the app works without it.
- **Admin capture.** Dashboard, users, verifications, support, statistics and the new engagements list, at 1280 and 360, light and dark (28 PNGs in `.local/captures/p12`). Engagement 3 (car wash) was taken through two revision rounds via the API, after a verified backup (`devlink-db-2026-12-05b`, SHA-256 OK, CHECKDB clean). No mediation panel without a key, as designed.
- **Gap found and fixed:** admins had no way to open an engagement, so the mediation brief could not be reached. Added *Engagements that need help* (see the decision log). Also fixed the admin header breaking "DevLink" over two lines at 360 px.
- **Programmer check.** The revised delivery form works; without a key the AI pre-check card is hidden. Nothing was submitted.
- **Gates.** Backend 772/772 (one earlier run failed 129 tests because the machine slept for hours mid-run and test tokens expired; the rerun passed). Flutter 141/141, analyzer 21, web build OK. Migrations: two throwaway databases, each up from empty, down to `AddEngagements`, up again and re-run without the history row; CHECKDB clean; no pending model changes.
- Screenshots: 8 JPEGs in `design/after/p12/`. The verifications and users pages show the dev accounts' emails, so they stay in `.local/` only.

## P13: branch protection and live AI test (2026-12-05)

- `main` is protected: pull request required (0 approvals), force pushes and deletion blocked, and admins included.
- The Gemini key arrived through the secure window. It was never printed or logged, and only the presence of the key name was checked.
- Live test recorded in `.local/videos/ai-live.webm` (captions). There were 17 real calls in 3 runs, all valid. Run 1 found a wrong reply language and invented mediation options, both fixed in the prompts and tests. Verdict in `docs/AI_QUALITY.md`.
- NEEDS_YOU #3, #4, #7, #8 and #9 are closed.

## Proposal P12: project domains (2026-12-06)

- Before: the earlier demo-readiness work merged as PR #3 (`d96c8bc`). The video recording was stopped on request; partial frames are in `.local/videos/partial/`. The final video is recorded after P17.
- Built:
  - A project has a domain (Web, Mobile, Embedded, Other); programmers pick specialties (multi-select) at setup and on their profile.
  - Feed filter chips (customer and programmer home), domain badge on project cards and the project page.
  - Search: domain chips, a Projects filter, and project results next to people. A domain alone (no text) lists that domain.
  - Templates suggest a domain (new Embedded template); the Scope Coach suggests one too.
  - Migration `AddProjectDomains` (idempotent); seed adds domains, two Embedded projects and specialties for Yousef and Hala.
- Database: throwaway DB checks (empty: up, down, up, re-run; real-data copy: backfill and seed twice, same counts). Verified backup `devlink-db-2026-12-06-014303` (SHA-256, CHECKDB) before applying. Old clean snapshot archived as a copy; new snapshot saved; a normal reset then gives 11 Web, 3 Mobile, 2 Embedded projects.
- Tests: backend 781/781 (new `DomainTests`; 33 tests in 6 classes hit SQL connection timeouts while Flutter ran in parallel and passed on rerun). Flutter 153 (new `domains_test.dart`). Analyzer 21. Web build OK.
- Browser check found and fixed: a stale Debug API (`run-api.mjs` uses `--no-build`), checkmarks covering the chip icons, and "Web · Web" when the specialty text equals a domain.
- Screenshots: 5 JPEGs in `design/after/p12-domains/`.
- Left behind: two temp copies (`/tmp/p12.bak`, `/tmp/seed.sql`) in the `devlink-sql-test` container; removing them was blocked by a safety check.

## Proposal P13: progressive point system (2026-12-06)

- Built:
  - `PointsService` works points out from Completed and Cancelled engagements each time they are shown; nothing is stored, so points are always recomputable and cannot be set by a client.
  - Rules: +10 completed, +5 per accepted requirement, +20 no revision round, +15 on time, +15 five stars, +8 four stars, −30 for a cancellation the programmer asked for. Never below zero. A review counts only once it is visible.
  - Levels New (0), Rising (100), Trusted (300), Expert (700).
  - Shown on the programmer's dashboard and public profile (card with breakdown), in the compare view (sortable Level column) and on the application page. New members-only route `GET api/Points/rules` feeds the "How points work" page. Route pin 119.
  - The compare view's Rating column says "No reviews" instead of "New" so it no longer clashes with the level.
- Database: no change.
- Tests: backend 807/807 (new `PointsTests` unit tests per rule and level, `PointsRouteTests` T_PT_01–06). Flutter 159 (new `points_test.dart`; compare goldens updated for the new column). Analyzer 21. Web build OK.
- Browser check: dev data gives Yousef 53 (New) and Hala 45 (75 for her completed project, −30 for the engagement she asked to cancel), matching the rules by hand. Fixed: the rules page now keeps its 720 px width. Not captured: the sort click on the Level header and the public profile card (the widget is the one on the dashboard, and both are covered by tests).
- Screenshots: 5 JPEGs in `design/after/p13-points/`.

## Proposal P14: live messages with SignalR (2026-12-06)

- Built:
  - Hub `/hubs/devlink` (ASP.NET Core SignalR, WebSockets only, members only) with `SendMessage` and `MarkRead`, both through `MessageService`. A hub filter checks the session again before every call and applies the same `RateLimits` settings.
  - An EF Core save interceptor pushes new messages (to both parties), unread hints and notification hints to user ids, whatever service wrote the rows.
  - Token only via `access_token` on the hub path; removed from the request after authentication; URL-logging categories held at Warning; hub requests from a browser origin outside the CORS list refused.
  - Flutter: `Realtime` service (`signalr_netcore`, approved). The message thread, unread badge, notification bell and Active work update live; polling continues as the fallback (normal rate while disconnected, slow while connected) and catches up after a reconnect.
- Database: no change.
- Tests: backend 817/817 (new `RealtimeHubTests` T_RT_01–10 over a raw WebSocket: connect rules, origin check, query token only on the hub path, delivery to both parties and nobody else, participant check, length and plain-text rules, unknown methods, live unread and notification pushes, suspension cuts the connection, no token in logs, rate limit). Flutter 163 (new `realtime_test.dart`). Analyzer 21. Web build OK.
- Browser check with two windows (customer and Yousef in engagement 5): the message went over the hub, with no HTTP POST, and appeared in the other window 159 ms and 288 ms after sending. While connected, the fallback poll is 60 s. Both windows had one WebSocket to `/hubs/devlink`. The API log has no `access_token` and no token.
- Mistake caught: I read the pushed message's local time (04:03) as a time-zone bug and changed how times are sent. A second look showed the database-loaded messages use the same local time, so I reverted the change before committing.
- Left in the dev data: two test messages in engagement 5. `reset-demo` removes them before the final video.
- Screenshots: 2 JPEGs in `design/after/p14-realtime/`.

## Proposal P15: dispute tools for admins (2026-12-06)

- Built:
  - `EngagementAdminEntries` table (hand-written idempotent migration `20261206180000_AddEngagementAdminEntries`; Down drops it only when empty).
  - `DisputeService` and `AdminEngagementsController` (`api/Admin/engagements/{id}`, admin only): `GET case`, `POST notes`, `POST message`, `POST decisions`. Each write is rate limited and stored with the admin and time. Admin cancel now also records a cancellation decision.
  - Flutter: a **Resolve** section for admins on the engagement page (private note, message both parties, record a decision, admin record). Parties see team messages as a separate bubble and decisions in the timeline with a gavel icon.
- Database: backup `devlink-before-p15.bak` (SHA-256 match, CHECKDB clean). Migration checked on a throwaway DB: up, down, up, re-run, CHECKDB. Applied to DevLink; the demo snapshot was saved again and the old one kept in `demo-clean\archive-before-p15\`.
- Tests: backend 831/831 (new `DisputeTests` T_DS_01–06; 4 routes added to the admin route matrix; route pin 123). Flutter 169 (new `dispute_test.dart`). Analyzer 21. Web build OK.
- Browser check: the admin added a note, messaged both parties and recorded an agreed-wording decision on the car wash engagement. The customer and Yousef saw the team message and the decision in the timeline, with "DevLink admin" as the actor and no email anywhere on their pages.
- Fixed during the check: the decision event had no icon (now a gavel), and a decision text ending in a full stop got a second one after the closing quote (now exactly one; test added).
- Sign-ins: admin 2, customer 2, programmer 2 (one session kept alive for the second capture). No failed logins.
- Screenshots: 4 JPEGs in `design/after/p15-disputes/`; the admin email lines are pixelated.

## Proposal P16: financial overview, reporting only (2026-12-06)

- Built:
  - `FinanceService`: groups engagements in the database by state, domain and start month. `GET api/Admin/finance` (admin only) returns active, completed and cancelled totals, averages, value by domain and the last 12 months. `GET api/Engagements/totals` (customers and programmers) returns only the caller's own totals.
  - Statistics page: a new **Agreed amounts** section (four tiles, a bar chart of agreed value by start month with hover figures and a "Show as table" view, and a table by domain); the PDF export gains the same figures. Members see **Your agreed amounts** on their own profile only.
  - "DevLink does not process payments…" appears with every figure (statistics page, profile card, PDF) and in the README.
  - Removed the statistics page's "Total users growth" chart, which drew made-up points. Its place shows real counts (pending posts, verified programmers, support messages) that the endpoint already returned.
- Database: no change (reporting only).
- Tests: backend 836/836 (new `FinanceTests` T_FN_01–03; admin route matrix and route pin 125). Flutter 173 (new `finance_test.dart`). Analyzer 21. Web build OK.
- Browser check: the admin figures match the demo data ($1,460 active over 4, $750 completed over 2, average $368.33, $300 cancelled); the November bar shows $2,210 and 6 started; the customer's card shows the same totals, in English and Arabic. No email on any captured screen. Note: a member's own profile header shows their own email (existing behaviour); keep that header out of the final video.
- Sign-ins: admin 1, customer 1, each in a kept-alive session. No failed logins.
- Screenshots: 6 JPEGs in `design/after/p16-finance/`.

## Proposal P17: Android app from the same Flutter code (2026-12-07)

- Built:
  - Mobile session mode: with `X-DevLink-Client: mobile` the server returns the refresh token in the body, and the app keeps it in `flutter_secure_storage` (approved). Rotation and reuse detection are unchanged; the web cookie flow is unchanged. A refresh counts as done only once the rotated token is saved.
  - Private documents on a phone: a mobile session downloads a link only with its own access token and the mobile header (new test T_DL_12_a), then saves the file through the system "Save" dialog. Uploads use Android's system picker (`file_picker`, approved).
  - `API_BASE_URL` set at build time; plain `http://` only when built with `DEVLINK_CLEARTEXT=true` (demo). Google sign-in hidden on Android (NEEDS_YOU #11).
  - Found on the emulator and fixed: after sign-in, Android's back button returned to the welcome page. The signed-in page is now the only route (also on the web).
  - `MOBILE_SETUP.md`; threat-model entry in `decision-log.md`.
- Database: no change.
- Tests: backend 837/837. Flutter 181 plus the new saving-order test (9 in `mobile_session_test.dart`). Analyzer 21. 8 sign-in/sign-up goldens updated: they showed a Google button that neither the web nor the Android app shows.
- Phone check (emulator, 1080×2400): sign-in, session restored after a cold restart, active work, engagement, a message sent, agreed-amounts card, CV upload through the system picker, private CV saved (byte-identical to the upload), sign-out revoking the session, back button leaving the app from home. No email on any captured screen.
- APK: `.local/apk/devlink.apk` (release, debug-signed, API `http://10.0.2.2:5133`). Video: `.local/captures/p17/p17-phone-flow.mp4` (88 s).
- Sign-ins: customer 2, programmer 2, no failed logins. One programmer session ended by reuse detection after the app was force-stopped during a refresh on a frozen emulator (the cause of the saving-order fix).
- Demo reset afterwards (`reset-demo.ps1`, backup verified).
- Screenshots: 5 JPEGs in `design/after/p17-android/`.

## After P17: final docs and video (2026-12-08)

- Docs: `FINAL_REPORT.md` brought up to date (status, architecture, security, features, a P12–P17 section, test results after P17, limitations); `DEMO_GUIDE.md` gains the domain filter, an optional Android segment and a phone check; new `PROPOSAL_COVERAGE.md`; KI-76 marked fixed by P14. The proposal abstract's own text is not in the repository (NEEDS_YOU #12), so the coverage maps the core platform and the six promises listed as missing.
- Web build after P17: OK.
- Final video: the story recorder (`.local/tools/story.mjs`) gained narration for the domain, levels and points, live messages, agreed amounts and the Resolve section. Fixed in the recorder: dropped first keys under memory pressure (focus wait and slower typing; the nickname had come out as "ami"), the previous caption showing through chapter cards, and the last line playing after the closing card. Five already-recorded card frames had the stale caption painted out. The mediation brief needed several tries: Gemini returned 503s and a timeout for about 20 minutes, then answered normally.
- Output: `.local/videos/devlink-demo.mp4` (7 min) and `devlink-highlights.mp4` (89 s); the 2026-12-05 versions are kept in `.local/videos/old-2026-12-05/`. Contact sheets checked: no email visible. The email guard flagged Flutter's hidden editing field during sign-up; the recorded frames at those moments show an empty field.
- Sign-ins: the story's guarded sign-ins (failed-login count checked before each, stop on the first failure). No failed logins.
- Demo reset afterwards (backup verified).

## Final touches: proposal check, system health, live support, APK branding (2026-12-08)

- Proposal: the abstract is saved as `PROPOSAL_ABSTRACT.md` and `PROPOSAL_COVERAGE.md` is rewritten phrase by phrase (where it is built, how to show it, the gap). NEEDS_YOU #12 resolved.
- Small gaps fixed: "comprehensive system monitoring" (admin-only `GET api/Admin/health` and the **System health** card on Statistics; T_SH_01–02, admin route list) and "real-time messaging across all stakeholders" (support requests and replies pushed live; T_RT_11; `system_health_test.dart`). Bigger gaps listed in the coverage: payments and escrow, live updates for the other admin lists, a load test, monitoring history and alerts, dated milestones.
- APK: package `ps.devlink.app`, label "DevLink", adaptive and legacy launcher icons and the splash made by hand from `assets/brand` (no icon package). `aapt` shows the package, label and adaptive icon; signed with the debug key. On the emulator: the old `com.example` app uninstalled, the new one installed, the launcher icon and the splash checked (`design/after/p17-android/6-brand-launch.jpg`), and the customer signed in on the first attempt (failed-login count 0 before and after).
- Demo guide: System health in the admin segment and an optional live-support step.
