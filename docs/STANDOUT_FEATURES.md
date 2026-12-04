# Standout features (P6 research, 2026-12-04)

DevLink's thesis is **clear scope**: a project is a numbered list of requirements, and work is delivered and
accepted requirement by requirement. This note compares six platforms against that thesis, ranks the
candidate features and picks four for P7. The research was time-boxed to 45 minutes and used public help
pages, comparison sites and user reviews. Forum posts and review sites are anecdotal and are marked as such.
`docs/research/STANDOUT_INPUT.md` (the owner's input) had not arrived yet. It will be merged in when it does
(NEEDS_YOU #2).

## 1. What the platforms do, and what they lack

| Platform | How work is agreed and accepted | Reputation signal | Gap DevLink can fill |
|---|---|---|---|
| **Upwork** | Fixed-price milestones; disputes are judged only against the written contract terms. Upwork advises agreeing on scope *before* the contract to avoid scope creep. Milestones can be added or changed, but there is no requirement-level acceptance. | Job Success Score: an opaque mix of feedback and contract outcomes over 6/12/24 months, shown only after 2+ clients; users report sudden drops after one review. | Scope written as checkable requirements, changes agreed and versioned, and a reputation built from facts. |
| **Fiverr** | Gig packages with a number of revisions. Fiverr itself separates a "revision" from a "change of concept", which is the classic scope-creep argument. Sellers report cancellations and harmful reviews despite meeting the brief (anecdotal). | Success Score (on-time delivery and conflict-free orders, among other things). | Revisions tied to specific requirements, and a written record of what was agreed. |
| **Freelancer.com** | Milestone payments held until the client approves; arbitration costs a fee. No standard acceptance criteria: comparison guides tell clients to write their own. | Ratings and stars; no published benchmark. | Built-in acceptance criteria per requirement. |
| **Toptal** | Pre-vetted talent (multi-week screening, about 3% accepted); hourly/weekly billing, no escrow milestones. | The vetting itself. | Out of reach for small local businesses; DevLink targets them. |
| **Mostaql** (Arabic) | Project bids and proposals, commission reported at 10–15% (sources disagree). We found little public detail on its acceptance process. | Ratings and reviews. | Arabic-first, structured requirements. |
| **Khamsat** (Arabic) | Small fixed services. Reviews mention weak buyer protection, negative reviews on orders the buyer cancelled, and no professional display of a seller's previous work (anecdotal). | Ratings and reviews. | Verified track record and a portfolio that proves itself. |

**Common gaps:**

1. Scope changes happen in chat and are argued about later.
2. Portfolios can't be verified: Upwork does not check portfolio items, and stolen portfolios are a known scam pattern.
3. Reputation is stars or an opaque score rather than facts a client can check.
4. Small clients struggle to write a good brief in the first place.

## 2. Candidates, ranked

Scores 1–5; effort is for this codebase as it stands (requirements, engagements, deliveries, reviews and messages exist).

| # | Feature | User value | Uniqueness | Effort | Why |
|---|---|---|---|---|---|
| 1 | **Scope change requests** with versioned requirements agreed by both sides | 5 | 5 | M–L (table + migration, engagement UI) | Hits the biggest dispute source on every platform above; nobody versions acceptance criteria. Extends our core thesis instead of adding a side feature. |
| 2 | **Track record**: first-round acceptance rate, on-time rate, requirements accepted | 5 | 4 | S (computed from existing deliveries and deadlines) | Replaces an opaque score with checkable facts; fair to newcomers ("New on DevLink"). |
| 3 | **Verified portfolio** built from accepted requirements of completed engagements | 4 | 5 | M (opt-in per engagement, small migration) | A portfolio entry exists only because a real customer accepted those requirements on DevLink, so it can't be stolen or invented. Directly answers the Khamsat complaint and the portfolio-fraud pattern. |
| 4 | **Project templates** for local businesses (clinic booking, restaurant menu/QR, shop catalogue…) with ready requirements | 4 | 3 | S (static, bilingual data in the wizard) | Gets small clients past the blank page; feeds the readiness check; strong for the Arabic market and the demo. |
| 5 | Printable completion certificate and handover summary | 3 | 3 | S–M (the `pdf` package is already used) | Good for the demo and for clients' records; overlaps with the verified portfolio. |
| 6 | Public Q&A on each requirement before applying | 3 | 3 | M (moderation, notifications) | Useful, but post comments already cover part of it, and it adds a moderation load. |

## 3. Picked for P7 (in this order)

1. **P7.1 Track record**: smallest, no migration; makes profiles and applicant comparison more convincing at once.
2. **P7.2 Project templates**: no migration; improves the very first step of every customer.
3. **P7.3 Scope change requests**: the headline feature; one migration (after a verified backup).
4. **P7.4 Verified portfolio**: builds on completed engagements and track record; programmer opts in per engagement, customer names are never shown.

Deferred: the completion certificate (#5) and requirement Q&A (#6), to be revisited after P10 if time remains.

### Guard rails for all four

- Deny by default, ownership checks and authorization tests on every new route; rate limits on writes.
- No emails or phone numbers in any new response; portfolio entries show the project title and accepted
  requirements only, never the customer's identity.
- Plain text only, length limits as for messages and reviews.
- No new packages; one migration at most per feature, idempotent, tested on a throwaway DB, after a verified backup.

## Sources

- [Upwork dispute process](https://www.upwork.com/resources/upwork-dispute-process)
- [Upwork: understanding milestones on fixed-price contracts](https://support.upwork.com/hc/en-us/articles/44564821903763-Understanding-milestones-on-fixed-price-contracts)
- [Upwork: freelancer payment protection](https://www.upwork.com/resources/understanding-freelancer-payment-protection)
- [Upwork: how Job Success Score is calculated](https://support.upwork.com/hc/en-us/articles/38437458199059-How-is-my-Job-Success-Score-calculated)
- [Upwork community: how JSS is calculated](https://community.upwork.com/t5/Announcements/How-Job-Success-Score-is-Calculated/m-p/906255)
- [Upwork community: portfolios are not verified](https://community.upwork.com/t5/New-to-Upwork/Upwork-Profiles-Past-projects-work/m-p/606106)
- [Upwork: background checks](https://www.upwork.com/resources/does-upwork-do-background-checks)
- [Fiverr: revisions done right](https://www.fiverr.com/cp/communications-best-practices-hub-articles-revisions-done-right)
- [Fiverr community: scope creep](https://community.fiverr.com/public/blogs/scope-creep-got-you-stressed-heres-how-to-take-back-control-2025-11-05)
- [Fiverr community: revisions and Success Score](https://community.fiverr.com/en/public/blogs/navigating-client-revisions-while-protecting-your-success-score-metrics-2026-04-09)
- [Fiverr community: unjust cancellation (anecdotal)](https://community.fiverr.com/public/forum/boards/freelancer-lounge-sry/posts/342444-warning-to-sellers-unjust-order-cancellation-and-harmful-review-allowed)
- [Freelancer.com vs Toptal (Flexiple)](https://flexiple.com/compare/freelancer-vs-toptal)
- [Fiverr vs Toptal vs Freelancer, 2026](https://bestjobsearchapps.com/articles/en/fiverr-vs-toptal-vs-freelancer-2026-platform-comparison)
- [Toptal FAQ](https://www.toptal.com/faq)
- [Upwork vs Toptal](https://www.upwork.com/resources/upwork-vs-toptal)
- [Khamsat on Trustpilot (anecdotal)](https://www.trustpilot.com/review/khamsat.com)
- [Arabic freelance platforms and commissions (Jobbers)](https://www.jobbers.io/?p=73432)
- [Signs of fabricated freelancer portfolios](https://forums.vrsimulations.com/wiki/index.php/Top_Signs_Of_Fabricated_Freelancer_Portfolios)
- [Freelancer scams (Lemon.io)](https://lemon.io/2020/01/16/freelancer-scam-how-to-spot-freelance-scams)
