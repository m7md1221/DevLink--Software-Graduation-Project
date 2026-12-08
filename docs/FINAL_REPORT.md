# DevLink: final report

**Status on 2026-12-08:** everything below is merged into `main`, the last part being the Android app (PR #9, `1e0893b`). It covers the autopilot phases P1–P11 and the proposal phases P12–P17. How each phrase of the proposal abstract ([PROPOSAL_ABSTRACT.md](PROPOSAL_ABSTRACT.md)) is met, how to show it and what is still missing: [PROPOSAL_COVERAGE.md](PROPOSAL_COVERAGE.md).
**For:** the project owner, the partner and the examiners. Product decisions are in `decision-log.md`, open problems in `known-issues.md`, open questions in `NEEDS_YOU.md`.

## 1. What DevLink is

DevLink connects small local businesses (customers) with programmers, mostly students. A customer posts a project as a short brief: the problem, who will use it, a budget, a deadline and a list of **requirements that can be checked**. Programmers apply by answering each requirement (will meet, needs clarification, propose a change) and naming a price and a duration. When the customer accepts an application, both sides get an **engagement**: a copy of the agreed terms that is delivered, reviewed and accepted one requirement at a time. Admins verify programmers' documents, moderate posts and answer support requests.

The central idea is **clear scope**: everyone can see what "done" means before work starts, and every later step (delivery, revision, review, track record) refers back to the same requirements.

## 2. Architecture

| Part | Technology | Notes |
|---|---|---|
| API | ASP.NET Core 9, C# | `backend/`: controllers (Auth, Posts, Projects, Engagements, Profiles, Files, Notifications, Support, Admin) with the rules in services (`EngagementService`, `ScopeChangeService`, `PortfolioService`, `TrackRecordService`, `ReviewService`, `MessageService`, …) |
| Data | SQL Server 2022 in Docker, EF Core | Migrations are idempotent (`AddEngagements` table/index/FK helpers), so a partly applied migration can be run again. Each new migration was tested on a throwaway database (up, down, up, run again) before it touched the dev database. |
| Client | Flutter: a web build and an Android APK from the same code ([MOBILE_SETUP.md](MOBILE_SETUP.md)) | `frontend/`: pages per role, shared `DL*` widgets and design tokens (`DESIGN_SYSTEM.md`), light and dark themes, English and Arabic with right-to-left layout |
| Files | Local storage behind the API | CVs and certificates are served only through single-use links; images through signed URLs |
| Mail | Background queue | Verification and reset codes; a full queue reports failure instead of pretending to send |
| Live updates | ASP.NET Core SignalR, one hub at `/hubs/devlink` | Messages, unread badges and notifications are pushed to the right users; the app falls back to polling when the connection drops |

The web build is served offline (`flutter build web --no-web-resources-cdn`, bundled fonts), so the demo does not depend on outside CDNs.

## 3. Security design

- **Deny by default.** Every route needs a policy (`AdminOnly`, `MemberOnly`, `CustomerOnly`, `ProgrammerOnly`, `NonAdmin`); a test fails if a new route has none. The development fallback that once let requests without a token through was removed in P5.
- **Identity comes from the token only.** The caller's id is read from the access token, never from the request. Client-sent ids are ignored (KI-77 tracks the leftover parameters).
- **Ownership on every object.** Engagements, messages, scope changes, reviews and portfolio entries are reachable only by their two parties; admins get read-only access where the design says so and 403 elsewhere.
- **Sessions.** 15-minute JWT access tokens plus a rotating refresh session in an HTTP-only cookie with a CSRF check. Reusing an old refresh token revokes the whole session family and alerts the user. Sign-out revokes the session on the server. The Android app gets its refresh token in the response body instead of a cookie and keeps it in Android's encrypted storage, with the same rotation and reuse detection (threat model in `decision-log.md`, P17). The live-update hub accepts the access token in its query only on the hub path and removes it from the request and the logs.
- **Passwords.** PBKDF2 hashes, a password policy, lockout after repeated failures (also for unknown emails, so attackers can't tell which accounts exist), one-time codes for verification and reset, change-password with session revocation. Admins are created from the command line only.
- **Rate limits** on every write route (for example scope changes 20 per 15 minutes, reviews 10 per 15 minutes, messages 20 per minute).
- **Privacy.** No emails are shown to non-admins; a programmer's email reaches a customer only with explicit consent. Hidden reviews never leave the server until both are in or the window closes. Portfolio entries never carry the customer's identity, the amount or the messages.
- **Plain text only** in messages, reviews, scope-change reasons and notes: markup is refused.
- **Secrets** live in user secrets or environment variables; `tools/secret-scan.ps1` runs before every commit and push.

## 4. Features

**Customers:** sign up and verify by email (or Google), post a project in a four-step wizard with a readiness check that flags vague requirements, start from a template, compare applicants side by side (price, duration, answers per requirement, rating, track record), accept one, follow the engagement, review each delivery requirement by requirement (accept or ask for a revision, two revisions at most), agree to scope changes, message the programmer, leave a review.

**Programmers:** profile with CV and certificate for admin verification, find projects, apply with a plan that answers every requirement, deliver with evidence per requirement, propose scope changes, message the customer, review the customer, show completed work in a verified portfolio, choose specialties by domain, earn points and a level from completed work, and see their own agreed totals.

**Admins:** dashboard, user management (suspend with a reason), post moderation, programmer verification with private document links, support centre, statistics with the financial overview, and dispute tools for engagements that need help.

**Everyone:** notifications and messages that arrive live, search by text or domain, saved posts, support requests, light and dark themes, English and Arabic, on the web or the Android app.

## 5. Standout features (P7–P8)

1. **Track record** (`TrackRecordService`). Counted from completed engagements only and computed when read: completed projects, accepted in the first round, delivered on time, requirements accepted. Shown as plain counts, never as a score, on profiles and in the applicant comparison.
2. **Project templates.** Five bilingual starting briefs for typical local businesses, each with checkable requirements. A template fills only empty fields and never sets the budget or deadline.
3. **Scope change requests.** On an active engagement either side may propose adding, editing or removing one requirement, or changing the amount or deadline. Nothing changes until the other side accepts; each accepted change raises the scope version, and the old wording stays readable.
4. **Verified portfolio.** A programmer may list a completed engagement. The entry shows only requirements the customer accepted on DevLink, so it can't be invented.
5. **Arabic and right-to-left** without new packages. Numbers, money and dates stay left-to-right inside Arabic text.

## 5b. AI features (P11)

Upwork's AI helps with hiring: job posts, interviews and shortlists. None of the big platforms evaluates deliveries. DevLink can, because every project has numbered criteria and every delivery has evidence per criterion. Design and rules: [AI_DESIGN.md](AI_DESIGN.md).

1. **AI Scope Coach** (customer, step 1 of the new-project wizard). The customer writes the idea in English, Arabic or Palestinian dialect. The AI suggests a title, 3–8 testable criteria, the vague words it found, 2–3 clarifying questions and a budget and time range with a reason. The customer edits the suggestion, picks what to use, and then goes through the readiness check as before.

2. **AI delivery pre-check and summary.**
   - **Pre-check (programmer).** Before sending, the programmer asks the AI to read the evidence for each requirement. It marks each one as supported, weak or missing, with what to add.
   - **Summary (customer).** When reviewing, the customer gets a plain-language summary of each requirement and one way to check it themselves.

   Neither submits, accepts nor rejects anything.

3. **AI scope change drafts and mediation briefs.**
   - **Drafts.** Either party describes a change in their own words, and the AI fills in the proposal form: kind, requirement, wording, reason, days and amount, plus the impact. The form is checked against the proposal rules before it is shown.
   - **Mediation briefs.** Once both revision rounds are used, an admin can get a neutral brief: each side's view per disputed requirement, the gap between them, and options to consider. Admins find these engagements under **Engagements that need help** on the dashboard (open engagements with both rounds used or a cancellation request).

All AI output follows these rules:
- It is labelled "AI suggestion".
- It is advisory only and never changes state.
- It is checked against a strict JSON schema on the server.

The AI provider sits behind `IAiClient` (Gemini over REST). With no key, no network, a timeout of 10 s or an invalid reply, the app works as before and shows a calm "unavailable" note.

Only project text, criteria and evidence text are sent, with emails, phone numbers, links with tokens and token-like strings removed first. Each user can make 10 AI calls per hour, and every call is logged without its content.

## 5c. Proposal phases (P12–P17)

The project proposal promised six things that were still missing on 2026-12-05. Each was built as its own phase and merged into `main` with tests:

| Phase | What it adds |
|---|---|
| P12 Project domains | Each project is Web, Mobile, Embedded or Other; programmers pick specialties. Domain filters on the feed and in search, a badge on every card; templates and the Scope Coach suggest a domain. |
| P13 Points and levels | Points from completed engagements only: accepted requirements, first-round acceptance, on-time delivery and good reviews, minus a penalty when the programmer asks to cancel. Levels New, Rising, Trusted and Expert, shown on profiles, applications and the compare view, with a "How points work" page. Computed on the server when read, so nobody can set them. |
| P14 Live messages | SignalR pushes messages, unread badges and notifications; only the engagement's two parties receive its messages, with the same length and rate limits as the REST routes. |
| P15 Dispute tools | On "Engagements that need help", admins keep private notes, message both parties, and record a decision (agreed wording, waiver, scope change or cancellation) that appears in the timeline. Every admin action is recorded with who and when. |
| P16 Financial overview | Agreed amounts only (DevLink handles no money): active and completed value, averages, by domain and by month on the statistics page; each member sees their own totals on their profile. |
| P17 Android app | The same Flutter code as an APK: mobile session mode, the system file picker and "Save" dialog for private documents, API address set at build time. |

The check against the abstract (2026-12-08) added two more: **System health** for admins (API, database, live connections, sessions, email queue, AI and the last 24 hours of the security log, as counts) and **live support**, so requests reach admins and replies reach the asker without a reload. The Android app became `ps.devlink.app` with the DevLink icon and splash.

## 6. Test results (2026-12-08, after the final touches)

| Check | Result |
|---|---|
| Backend tests (xUnit, real SQL Server, one throwaway database per class) | **842 passed, 0 failed** (7 m 44 s) |
| Flutter tests (widgets, services, goldens in both themes at 360 and 1280) | **186 passed, 0 failed** |
| Flutter analyzer | 21 infos/warnings, 0 errors (24 when the autopilot started) |
| Web build | OK |
| Android | release APK `ps.devlink.app` built; icon, splash and sign-in checked on 2026-12-08; main screens, file upload, private document download and sign-out checked on an emulator at 1080×2400 |
| Secret scan and attribution scan | clean on every pushed commit |

Details per test file are in `TEST_REPORT.md`; manual checks per role are in `ROLE_CHECKLIST.md`.

## 7. Known limitations

- **Arabic is not complete** (KI-78): about 45 interpolated strings, the API's messages, Material's built-in labels and a few sidebar labels stay English. All Arabic text was machine-written and needs a native speaker's review.
- **No payments or escrow.** Amounts are agreed and recorded, not paid through DevLink; the financial overview reports them only.
- **Google sign-in** is hidden on the web and on Android: neither has an OAuth client configured (NEEDS_YOU #11). Email sign-in works everywhere.
- **The Android build is a demo build:** signed with the debug key and allowed to use plain `http://` for the local API. A store release needs its own key and an HTTPS API (`MOBILE_SETUP.md`).
- Messages cannot be edited or deleted and have no attachments (KI-76).
- The weather and location services are unused but kept, since removing their packages would change the lockfile (KI-75).
- The demo data is synthetic and built on the dev accounts (`tools/seed-demo.sql`).

## 8. Ten-minute demo script

This is the original script. The current step-by-step version, including the proposal features (domains, points, live messages, dispute tools, agreed amounts, the Android app), is in [DEMO_GUIDE.md](DEMO_GUIDE.md).

Before you start, the API runs on port 5133, the web build on port 5200, and the database holds the demo data (`toolseset-demo.ps1`). Sign in with the dev accounts, which are kept outside the repository.

| Time | Who | What to show | What to say |
|---|---|---|---|
| 0:00 | Signed out | Welcome page; theme toggle; **العربية** and back | "DevLink is for small local businesses and student programmers. The core idea is a clear scope." |
| 0:45 | Customer | Sign in. Home: projects in English and Arabic, with budget and requirement counts | "Every project is a short brief with checkable requirements." |
| 1:15 | Customer | **New project** → **Scope Coach**: type "بدي موقع للصالون عشان الزباين يحجزوا دور بدل ما يتصلوا طول اليوم" → **Suggest requirements** → untick one, edit one → **Use selected in my draft** → walk to the readiness check; don't submit. (Without an AI key the card is hidden: pick the *Clinic or salon booking* template instead.) | "The customer writes the idea in their own words, even in dialect. The AI suggests testable requirements, points out vague words and asks what's missing, but it's only a suggestion: the customer edits it, and the readiness check still decides." |
| 2:30 | Customer | Open *Booking app for a dental clinic* → **Compare applicants** → open one application | "Each applicant answers every requirement. The track record counts only completed DevLink work." |
| 3:30 | Customer | Open *تطبيق حجز مواعيد لصالون حلاقة في الخليل* | "Arabic projects work the same way; one applicant asked for a clarification." |
| 4:00 | Customer | **Active work** → *Menu and ordering page for a juice bar* → **Review delivery** → **Summarise this delivery**; show the "AI suggestion" box under each requirement; don't decide | "The customer reviews requirement by requirement, with up to two revision rounds. The AI explains each one in plain words and says how to check it, but the decision stays with the customer." |
| 5:00 | Customer | *Menu and table QR codes for a small cafe* | "A revision round: two requirements accepted and one sent back, discussed in the engagement's messages." |
| 5:45 | Customer | *Website for a carpentry workshop in Jenin* → requirements (version 2) and the scope changes | "A requirement was added after the start, and only because both sides agreed." |
| 6:30 | Customer | *Online ordering for a falafel shop* and *صفحة قائمة طعام لمخبز مناقيش* | "Completed work: criteria met 4/4, a timeline and double-blind reviews, shown once both reviewed." |
| 7:15 | Programmer | Sign in. Home → open *Stock tracker for a family pharmacy* → **Apply with your plan**; answer the requirements; don't send | "Programmers commit to each requirement before they name a price." |
| 8:15 | Programmer | Active work → carpentry → **Propose a change** → type "customers also need the stock list on a tablet" → **Draft with AI** (show the filled form and the impact line, then cancel). Then *Menu and table QR codes* → **Submit revised delivery** → type "Fixed it." as evidence → **Check my evidence** (don't send) | "Delivery is evidence per requirement, and changes are proposals, not edits. Before sending, the AI flags weak or missing evidence. No big platform checks deliveries like this." |
| 9:00 | Programmer | Profile: track record, verified portfolio, reviews | "The portfolio shows only what a customer accepted on DevLink, without the customer's name." |
| 9:40 | Either | Switch to Arabic on the profile | "The whole app turns right-to-left; money and dates stay readable." |

If a step fails during the demo, the recorded tours in `.local/videos/` (see `CHAPTERS.md`) show every step above.
