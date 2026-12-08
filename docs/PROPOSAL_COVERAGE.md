# Proposal coverage

How each promise in the DevLink project proposal is met, and where to find it in the code and the tests. Status on 2026-12-08, `main` at `1e0893b`.

**Source of the list.** The abstract's text is not in the repository. Section A lists the core promises as the product delivers them (`FINAL_REPORT.md` §1). Section B lists the six promises the owner reported as still missing on 2026-12-05, which became phases P12–P17. A line-by-line check against the abstract's own wording is open in `NEEDS_YOU.md` #12.

Paths are relative to the repository root. "Server" is `backend/`, "App" is `frontend/lib/`, and tests are in `tests/DevLink.Api.Tests/` (server) and `frontend/test/` (app).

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
