# AI quality: live test with a real Gemini key (2026-12-05)

Model `gemini-3.5-flash-lite`, the app's own settings (10 s timeout, strict JSON schema). Run in the browser on the dev demo data. Nothing was submitted, sent or saved. Recording: `.local/videos/ai-live.webm` (4:29, captions; chapters in `.local/videos/AI-LIVE-CHAPTERS.md`). The raw answers are kept in `.local/videos/ai-live-responses-run*.json`.

**Real API calls: 17 of the 40 allowed.** Run 1: 8 calls. Run 2, after the prompt fixes: 8 calls. Run 3: 1 call for the mediation brief only. All 17 returned valid JSON within the timeout (1.0 to 8.0 s). None was blocked, refused or rejected by the server's checks.

## Verdict

**Good enough to ship as advisory help, after the fixes below.** The answers are specific, testable and on topic, and the budgets are plausible. No personal data was echoed, and after the fixes nothing was invented. The first run had two real problems: the wrong reply language, and mediation options that invented money handling. Both are fixed in the prompts and covered by tests.

## Run 1: problems found

| Problem | Example | Fix |
|---|---|---|
| **Wrong language.** English ideas got Arabic answers in an English UI. The delivery summary and the change draft's reason were also Arabic, and the change draft mixed English and Arabic. | Gym idea (English) gave the title «نظام إدارة الاشتراكات وإرسال التذكيرات للجيم» | The server now picks the reply language and states it in the prompt. For the Scope Coach and change drafts, it uses the script of the person's own words (mostly Arabic letters means Arabic). For the pre-check and summary, it uses the app language. The mediation brief is always in English. Tests: T_AI_03, T_AI_24. |
| **Invented facts in the mediation brief.** The options proposed things DevLink does not have. | "Issue a partial refund…", "…using funds from the engagement escrow", "Allow an external developer…" | The prompt lists the only ways forward DevLink allows. These are an agreed wording and one final fix, a waiver, a scope change both sides accept, or cancellation. It also says DevLink holds no money and has no escrow, and that the model must use only facts in the data. Test: T_AI_21 checks the rule is sent. |
| Missing safety rule in the requirements. | The salon booking criteria did not say that a slot cannot be booked twice. | The prompt asks for the rules that stop things going wrong, with that example. |

## Run 2 and 3: results by feature

| Feature | What was asked | Result | Judgement |
|---|---|---|---|
| **Scope Coach, Arabic dialect** | «بدي موقع للصالون عشان الزباين يحجزوا دور…» | 5 criteria in clear Modern Standard Arabic, including «يستحيل حجز نفس الموعد من قبل زبونين» and the owner's daily list. It flagged «طول اليوم» as vague and asked about the services and the confirmation channel. **$300–700, 10 days.** | Testable and specific. The Arabic is natural and simple, with one slightly stiff phrase («يستحيل حجز»). The budget is reasonable for a booking site with an owner panel. |
| **Scope Coach, English** | Gym memberships and renewal reminders | 5 criteria: add a member, an expired list, send a reminder with a confirmation, no duplicate phone numbers, and members see their own status. It flagged "track" and "reminders" and asked SMS or WhatsApp. **$600–1,200, 10 days.** | Good and testable. The member login criterion goes slightly beyond the idea, but the questions ask about it. The budget is on the high side for the local market but defensible with a member portal. |
| **Scope Coach, vague** | "I want a nice fast website" | It flagged "nice" and "fast" with clear reasons. Its criteria include "main banner loads within two seconds" and "no horizontal scrolling on a phone". It asked which pages and whether a logo and text exist. **$300–800, 7 days.** | It handles the vague idea well. It invents a contact form as an assumption; that is reasonable but should be checked by the customer, who can untick it. |
| **Delivery summary** (juice bar, customer) | Summary of the delivered work | An overall line plus one item per requirement with "how to check". It correctly reported the programmer's caveat that the tablet needs one tap before it can play the order sound. | Accurate and neutral ("the programmer states…"). It does not recommend accepting. |
| **Pre-check** (programmer, not submitted) | Requirement "The menu shows Arabic and English" | "Fixed it." was judged **weak** ("does not explain how the menu displays Arabic and English"). Evidence describing both languages with a link and steps was judged **supported**. | Correct both times. In run 1, evidence that only described Arabic text wrapping was judged weak because it did not show both languages. That was also correct: it caught a real gap. |
| **Change draft** (customer, not sent) | "customers keep asking for prices… a simple price list…" | Add requirement: "Visitors can view a clear price list for the most common furniture items on the website." **+3 days, $520 → $600**, with a polite reason. | Testable wording. The amount and days are modest. The impact line matches the numbers. It is all in English now. |
| **Mediation brief** (admin, car wash) | Both rounds used; requirement 2 disputed | Neutral summary, each side's view. After run 3, the gap says: "The requirement states that the owner can change a price without a developer. The customer's complaint concerns the specific values displayed … which goes beyond the exact wording." The options are a precise wording for requirement 2 with one final fix, a waiver of requirement 2, or cancellation. | The key insight is now there. The options stay within DevLink's rules but are still fairly generic. It is acceptable for an admin, who decides. |

## Checks

- **Testable and specific criteria:** yes in every Scope Coach answer (who does what, and what they see). Vague words were flagged each time.
- **Natural Arabic:** yes, Modern Standard Arabic suitable for a shop owner. In run 1 there were two typos in a reason line («تعريفى», «صفدات»). None appeared in run 2.
- **Reasonable budgets:** $300–1,200 and 7–10 days for small projects, plausible for one freelance programmer in Palestine. Budgets are always shown as a rough estimate.
- **Invented facts:** run 1's mediation options (refund, escrow, external developer) were invented; this is fixed. No invented facts appeared in run 2 or 3. The vague-site answer's contact form is an assumption the customer can untick.
- **Personal data echoed:** none. No names, emails, phone numbers or links appeared in any answer, matching the safety rule.

## Still to watch

- The mediation options are generic. An admin should read the requirement wording and the rounds before acting.
- The model sometimes adds a reasonable extra (a member portal, a contact form). The customer reviews and unticks suggestions before using them.
- One live sample per feature is a small test. Re-check after any model change (`AI:Model`).
- Not AI-related, seen in the recording: right after sign-in, the programmer home card shows the account email as the display name. This is the existing partner item 2 in `PARTNER_SETUP_AFTER_MERGE.md`. The recording stays in `.local/` and is not committed.
