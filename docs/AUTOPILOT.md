AUTOPILOT MODE. Goal: finish DevLink as a polished, demo-ready product by working through the phases below in order, without waiting for me. I am away. Do not ask me questions: when something needs my decision, write it in docs/NEEDS_YOU.md, choose the safest option or skip that item, and continue.

STEP 0 — Save this whole prompt to docs/AUTOPILOT.md and create docs/AUTOPILOT_LOG.md. After each phase, append: phase, what was built, test results, commit hashes, open issues. If your context is compacted or the session restarts, re-read both files and resume from the next unfinished phase.

HARD RULES (never break; if a step would need it, log to NEEDS_YOU.md and skip):
- Work only on feature/clear-scope. Never push to or merge into main. Never git reset, rebase, force push, or delete branches, tags, stashes, containers, volumes or backups.
- Database: before any migration on the DevLink dev DB, take a verified backup and run CHECKDB. Migrations must be idempotent, tested on a throwaway DB first, and must never drop tables or columns that hold data.
- No new packages and no lockfile changes. If a feature truly needs one, implement a version without it or skip it and log it.
- Security rules from M2 stay in force: deny-by-default, ownership checks on every new route, rate limits on write routes, no secrets in files or logs, no emails exposed to non-admins. Every new route gets authorization tests.
- Commits: short, plain, human style (e.g. "add scope change requests"), no mention of Claude/AI, no trailers. Run tools/secret-scan.ps1 and the attribution scan before every push.
- Disk: max 8 compressed screenshots per phase in docs, the rest in .local/; clean bin/obj/build after each phase. Stop work only if free space falls below 5 GB (log it).
- Sign-ins in browser automation: one attempt per role, field checks before submit, stop that check on failure (no retries).

QUALITY BAR (every phase): backend build + all tests, Flutter tests + analyzer (no new issues) + web build, runtime check in the browser (light and dark, 360 and 1280), docs updated (task-checklist, known-issues, decision-log). A phase counts as done only when all pass. If a phase still fails after 3 fix attempts, stash its changes with a clear name, log why, and move to the next phase. Push feature/clear-scope after each completed phase.

PHASES (in this order):
P1. Tour fixes: sign-out for customer, programmer and admin (must return to the welcome page, revoke the refresh session server-side, and Back must not show private pages; admin needs a visible Sign out); programmer "My profile" in the new design; admin verifications colours consistent; welcome footer links spacing at 360 px; remove any widget unrelated to the product (e.g. a weather card) after checking it is unused elsewhere.
P2. M3.4 Reviews: after completion, both sides review (double-blind, revealed when both submit or after 14 days), rating plus comment, shown with "criteria met n/m"; profile shows average or "New on DevLink". One review per side per engagement.
P3. M3.4 Messaging: messages inside an engagement only (participants only), polling, unread badges, rate limit, length limit, plain text only (no HTML).
P4. KI-69: CV/certificate buttons everywhere (including the partner's dashboard) use the private-link routes. KI-70: self-host CanvasKit and fonts so the app works fully offline.
P5. M2.13: remove the dev authorization fallback and its switch; all tests must pass in enforced mode. M2.14: write docs/ROLE_CHECKLIST.md (manual checks per role).
P6. Research standout features (max 45 minutes): compare Upwork, Fiverr, Freelancer, Toptal, Mostaql and Khamsat. Write docs/STANDOUT_FEATURES.md with what each lacks and our ideas ranked by user value, uniqueness and effort. Start from these candidates: scope change requests with versioned criteria agreed by both sides; verified portfolio built from accepted criteria; track record (first-round acceptance rate, on-time rate) instead of stars only; project templates for local businesses with ready requirements; public Q&A on each requirement before applying; printable completion certificate and handover summary. Pick the best 4 that fit the remaining time.
P7. Build those 4 features, one per sub-phase, each with full tests, the new design system and the quality bar.
P8. Arabic: full translation of all screens with a language switch (EN/AR), RTL layout verified; use docs/i18n/arabic-pending.md. Bidi rule: numbers, money and dates isolated LTR.
P9. Demo data: rebuild a coherent seed (each project with its own matching requirements; projects at every stage: open, with applicants, in progress, delivered, revision, completed with reviews; Arabic and English content). Only synthetic data, idempotent script, after a backup.
P10. Final pass: full regression, record a WebM tour per role into .local/videos/ with CHAPTERS.md (read-only, no data changes), update docs/TEST_REPORT.md, and write docs/FINAL_REPORT.md: architecture, security design, features, standout features, test results, known limitations, and a 10-minute demo script.

When everything is done (or the remaining phases are all blocked), write a short summary at the top of docs/AUTOPILOT_LOG.md: what is done, what is not, what needs me (link NEEDS_YOU.md), last pushed commit. Leave the app running.
