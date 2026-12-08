# Proposal coverage

How each promise in the DevLink project proposal is met: where it is built, how to show it in the demo, and what is still missing. Status on 2026-12-08.

**Source.** The abstract exactly as submitted is in [PROPOSAL_ABSTRACT.md](PROPOSAL_ABSTRACT.md). Section 1 takes it phrase by phrase. Sections A and B below it give the detail per feature and per phase (P12–P17), with the tests.

Paths are relative to the repository root. "Server" is `backend/`, "App" is `frontend/lib/`, and tests are in `tests/DevLink.Api.Tests/` (server) and `frontend/test/` (app). Demo steps refer to the chapters of [DEMO_GUIDE.md](DEMO_GUIDE.md).

## 1. The abstract, phrase by phrase

| Phrase in the abstract | Where it is built | How to show it in the demo | Gap |
|---|---|---|---|
| "integrated, multi-role digital platform" | Roles Customer, Programmer and Admin with their own policies (`Services/Security`); one API and one app with a home page per role | 0:00 Welcome; the four windows (customer, two programmers, admin) | None |
| "lack of quality control" | Numbered acceptance criteria and the readiness check (`ProjectService`); admin approval of every post (`PostsController` approve); programmer verification (`VerificationService`); review requirement by requirement with two revision rounds (`EngagementService`); double-blind reviews (`ReviewService`) | 0:30 A clear project (readiness check), 3:00 Moderation, 6:00 Reviewing a delivery | None |
| "connecting clients with specialized developers across mobile, web, and embedded domains" | Project domain on every project and specialties on every programmer (`Services/ProjectDomains.cs`, P12); domain filter and search; "Suggested people" | 3:30 Applying (the **Web** chip and the badges) | None |
| "transparent, real-time communication channels" | Engagement thread with read state, the timeline of every event, notifications; all pushed live over SignalR (P14); support requests and replies also live (added 2026-12-08) | 7:30 Scope change, optional step 5 (message appears at once); 9:20 step 5 (live support) | None |
| "centralized admin dashboard" | `AdminController` (admin-only policy) and the admin dashboard page | 9:20 For the DevLink team | None |
| "comprehensive system monitoring" | **Added 2026-12-08.** `GET api/Admin/health` (`Services/SystemHealthService.cs`): API uptime, database reachability and time, live connections, active sessions (web and app), email queue, AI on or off, the last 24 hours of the security log (failed sign-ins, lockouts, token reuse, rate limits, CSRF), locked and suspended accounts. Counts only, no personal data. Shown as **System health** on the Statistics page, with **Check again**. Before this, monitoring was user and post counts only | 9:20 step 1, scroll past **Agreed amounts** to **System health** | Bigger gap 4: a snapshot, no history or alerts |
| "project moderation" | Approve or reject every new post (`PostsController`, admin only); suspend and unsuspend users (`AdminController`) | 3:00 Moderation | None |
| "financial management" | Reporting on agreed amounts: by status, domain and month, averages, PDF export (`FinanceService`, P16); each member sees their own totals | 9:20 step 1, **Agreed amounts** | Bigger gap 1: no payments or escrow |
| "dispute resolution" | Engagements that need help; private notes, a message to both parties and recorded decisions (`DisputeService`, P15); the AI mediation brief advises only | 9:20 steps 2–4 | None |
| "clients can seamlessly publish project requests" | New-project wizard with templates, the Scope Coach and the readiness check (`ProjectsController`) | 0:30 A clear project | None |
| "evaluate competitive bids" | Applications that answer each requirement with an amount, duration and approach; the compare view with sortable columns, level and track record; DevLink never ranks | 5:00 Choosing | None |
| "track workflow milestones" | Each acceptance criterion is a milestone: delivered with evidence, accepted or sent back; revision rounds; scope changes; the engagement timeline (`EngagementService`, `ScopeChangeService`) | 6:00 Reviewing a delivery; 7:30 Scope change | Bigger gap 5: no dated milestone schedule |
| "programmers can showcase their expertise" | Profile with specialties and skills; verified portfolio of completed DevLink work (`PortfolioService`); track record (`TrackRecordService`) | 8:30 Reputation | None |
| "manage their curricula vitae" | Upload, replace and delete the CV and a certificate (`ProgrammerProfileController` `cv` routes); private single-use links (`FilesController`); verified by an admin | Optional Android step 2 (**View** on the CV); on the web, Profile → **Documents** | None |
| "build credibility through an automated progressive point system" | `PointsService` (P13): rule-based points from completed work, levels New, Rising, Trusted and Expert, computed on the server only | 5:00 Choosing (**Level** column); 8:30 Reputation (**How points work**) | None |
| "high-performance and reliable user experience" | Paged and indexed reads; live updates instead of reloads with polling as a fallback; rotating sessions that survive a restart; 842 server tests and 186 app tests; health check above | Shown indirectly (the app answers at once during the demo) | Bigger gap 3: no load test |
| "ASP.NET Core and Microsoft SQL Server backend" | ASP.NET Core 9 with EF Core and SQL Server, migrations in `backend/Migrations` | Mention while the admin window is open | None |
| "SignalR for instant, real-time messaging across all stakeholders" | Hub `/hubs/devlink` for every member and admin. Customer and programmer: engagement messages, unread counts, notifications (P14). Member and admin: support requests reach admins live and replies reach the asker live (**added 2026-12-08**, `RealtimeSaveInterceptor`, T_RT_11). Events go to user ids only | 7:30 step 5; 9:20 step 5 | Bigger gap 2: admin lists other than support still refresh on open |
| "Flutter for a fluid, cross-platform frontend interface" | One Flutter code base for the web and Android (P17); Arabic and English, light and dark | 9:00 Arabic and dark mode; optional Android step | iOS is not built (no Mac); see NEEDS_YOU #11 for the store release |
| "secure, trusted ecosystem" | Deny-by-default policies, ownership checks, rate limits, CSRF checks, rotating sessions with reuse detection, lockout, private file links; no emails shown to non-admins; verification and the points system for trust | 9:20 (health card counts the security log) | None |
| "successful digital project delivery within the community" | The whole flow from clear requirements to accepted work, reviews and portfolio | The whole demo | None |

### Gaps fixed on 2026-12-08

- **System monitoring.** Was user and post counts only. Now the health check above, admin only, with tests `SystemHealthTests` (T_SH_01–02), the admin route list in `AdminRouteAuthorizationTests` and `frontend/test/pages/system_health_test.dart`.
- **Real-time across all stakeholders.** Support (the admin and member channel) used to need a reload. Now a new request reaches every admin live, a reply reaches the asker live, and the support pages reload quietly on the event. Tested by `RealtimeHubTests` T_RT_11 (no payload, nothing to an outsider) and `system_health_test.dart`.

### Bigger gaps, not fixed

1. **Payments and escrow.** DevLink reports agreed amounts but moves no money; the parties pay each other directly, as every figure says. Real payments need a payment provider, escrow rules, refunds and legal terms.
2. **Live admin lists.** Support is live; the posts awaiting approval, verifications and engagements that need help load when the page opens. The same push pattern would cover them.
3. **Performance under load.** No load test was run. Reads are paged and the demo data is small.
4. **Monitoring history and alerts.** The health card is a snapshot on request. There is no history, chart over time or alert to an admin.
5. **Dated milestones.** Milestones are the acceptance criteria and the agreed duration; there are no separate due dates per milestone or partial payments.

## A. Core platform

| Promise | Server | App | Tests |
|---|---|---|---|
| Connect small local businesses (customers) with programmers, mostly students | Roles Customer, Programmer and Admin, each with its own policies (`Services/Security`) | Welcome page, sign-up per role, a home page per role | `AuthFlowTests`, `MemberRouteAuthorizationTests` |
| Customers post projects with clear, checkable requirements | `ProjectsController`, `ProjectService` (numbered acceptance criteria, readiness rules) | New-project wizard with a readiness check and templates | `ProjectsTests`, `frontend/test/pages/project_templates_test.dart` |
| Programmers apply with a plan, answering each requirement | `ProjectsController`, `ProjectService` | "Apply with your plan" | `ProjectApplicationsTests` |
| Customers compare applicants fairly; DevLink never ranks them | Application and track-record reads | Compare view with sortable columns | `ProjectApplicationsTests`, `TrackRecordTests` |
| Work is delivered and accepted requirement by requirement, with revision rounds | `EngagementsController`, `EngagementService` | Engagement page: delivery with evidence, review per requirement | `EngagementTests` |
| Scope changes only by agreement | `ScopeChangeService` | "Propose a change", accept or decline | `ScopeChangeTests` |
| Reviews and reputation built from real work | `ReviewService` (double-blind), `TrackRecordService`, `PortfolioService` | Reviews, track record and verified portfolio on profiles | `ReviewTests`, `TrackRecordTests`, `PortfolioTests` |
| Programmer verification by an admin | `VerificationService`, `FilesController` (single-use private links) | CV and certificate upload; admin verification page | `FileAccessTests`, `AdminRouteAuthorizationTests` (verify and unverify are admin-only) |
| Admin moderation and support | `AdminController`, `AdminService`, `SupportController` | Admin dashboard, posts management, users, support centre | `AdminRouteAuthorizationTests`, `AdminAccountActionsTests` |
| Messages and notifications | `MessageService`, `NotificationsController` | Engagement thread, bell, unread badge | `MessageTests`, `NotificationTests` |
| AI help that only advises (Scope Coach, delivery check, change drafts, mediation briefs) | `AiController`, `Services/Ai` | "AI suggestion" boxes | `AiTests`, `AiDeliveryTests`, `AiChangeTests` |
| Arabic and English, light and dark | n/a | `l10n/`, right-to-left layout, theme tokens | `frontend/test/golden` (both themes, 360 and 1280 px) |
| Secure by design | Deny-by-default policies, ownership checks, rate limits, rotating sessions, lockout | No emails shown to non-admins | `ReadRouteAuthorizationTests`, `WriteRouteAuthorizationTests`, `RateLimitAndFallbackTests`, `RefreshSessionTests`, `LoginLockoutTests` |

## B. Promises built in P12–P17

### P12. Project domains

| Promise | Where | Tests |
|---|---|---|
| Each project has a domain: Web, Mobile, Embedded or Other | `Services/ProjectDomains.cs`, migration `AddProjectDomains` | `DomainTests` |
| Programmers have specialties (several allowed) | Programmer profile setup and the profile page | `DomainTests`, `frontend/test/pages/domains_test.dart` |
| Filter and search by domain; a badge on every card | Domain chips on both home feeds and in search; the badge on cards and the project page | `DomainTests`, `domains_test.dart` |
| Templates and the Scope Coach suggest a domain | Templates (`data/project_templates.dart`); the Scope Coach's reply | `AiTests`, `domains_test.dart` |
| Demo data covers all three domains | `tools/seed-demo.sql` (11 Web, 3 Mobile, 2 Embedded after a reset) | `tools/reset-demo.ps1` counts |

### P13. Progressive points for programmers

| Promise | Where | Tests |
|---|---|---|
| Automatic, rule-based points: accepted criteria, first-round acceptance, on-time completion, good reviews, a penalty for cancellations the programmer asked for | `PointsService` (computed when read from completed and cancelled engagements; nothing stored) | `PointsTests` (each rule) |
| Levels New, Rising, Trusted and Expert with clear thresholds (0, 100, 300, 700) | `PointsService`, `GET api/Points/rules` | `PointsTests`, `PointsRouteTests` |
| Shown on the profile, applications and the compare view, with a "How points work" page | Level card on the dashboard and public profile; Level column in the compare view; rules page | `frontend/test/pages/points_test.dart` |
| Computed on the server only, and recomputable | No stored points; no route can set them | `PointsRouteTests` |

### P14. Real-time messaging

| Promise | Where | Tests |
|---|---|---|
| Live engagement messages, unread badges and notifications | SignalR hub `/hubs/devlink` (`Services/Realtime`); app `Realtime` service | `RealtimeHubTests` T_RT_01–10 |
| Only the engagement's parties, with the same rate and length limits | Hub filter checks the session and participants before every call | `RealtimeHubTests` |
| Access token only in the hub's `access_token` query, never in logs | Token removed from the request after authentication; URL-logging categories held back | `RealtimeHubTests` (no token in logs) |
| Polling continues as a fallback | App: normal polling while disconnected, catch-up after reconnecting | `frontend/test/pages/realtime_test.dart` |

### P15. Dispute resolution for admins

| Promise | Where | Tests |
|---|---|---|
| Private admin notes, a message to both parties, a recorded decision (agreed wording, waiver, scope change, cancellation) | `AdminEngagementsController`, `DisputeService`; "Resolve" section on the engagement page | `DisputeTests` T_DS_01–06 |
| The decision appears in the timeline and notifies both parties | Timeline event with a gavel icon; notifications to both | `DisputeTests`, `frontend/test/pages/dispute_test.dart` |
| Every admin action is recorded (who, when, what) | Table `EngagementAdminEntries`, rows only ever added | `DisputeTests` |

### P16. Financial overview (reporting only)

| Promise | Where | Tests |
|---|---|---|
| Agreed amounts, value of active and completed engagements, averages, by domain and by month | `FinanceService`, `GET api/Admin/finance`; statistics page with a chart and tables; PDF export | `FinanceTests` T_FN_01–03 |
| Customers and programmers see their own totals on their profile | `GET api/Engagements/totals`; "Your agreed amounts" card | `FinanceTests`, `frontend/test/pages/finance_test.dart` |
| Clear that payments are agreed directly between the parties | The note beside every figure, in the PDF and in `README.md` | `finance_test.dart` |

### P17. Android app from the same code

| Promise | Where | Tests |
|---|---|---|
| Mobile session: refresh token in the body only for `X-DevLink-Client: mobile`, kept in secure storage; rotation and reuse detection kept; web unchanged | Server session guard; app `services/auth_http.dart`, `services/http/token_store_io.dart`; threat model in `decision-log.md` | `RefreshSessionTests`, `frontend/test/pages/mobile_session_test.dart` |
| API address set at build time; plain http only in the demo build | `api_config.dart` (`API_BASE_URL`); `DEVLINK_CLEARTEXT` in `android/app/build.gradle.kts` | Checked in the built APK's manifest |
| File picking and private links work on Android | `services/file_pick.dart`, `services/private_document.dart`; mobile branch in `FilesController` | `FileAccessTests` T_DL_12_a, `mobile_session_test.dart` |
| Google sign-in on Android if feasible, otherwise hidden and logged | Hidden (`googleSignInAvailable`); logged in `NEEDS_YOU.md` #11 | `mobile_session_test.dart` |
| Main screens checked at phone size; release APK; short phone video | Emulator check at 1080×2400; screenshots in `design/after/p17-android/` | Manual check (`AUTOPILOT_LOG.md`, P17) |
| Setup guide | [MOBILE_SETUP.md](MOBILE_SETUP.md) | n/a |
