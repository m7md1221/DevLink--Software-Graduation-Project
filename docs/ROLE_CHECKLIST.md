# Role checklist (M2.14)

Manual checks before a demo or a merge, one pass per role. Each line is an action and what must happen.
Tick it, or write the KI number you opened. Automated coverage is in `tests/` (backend) and `frontend/test/`;
this list is for what only a person in a real browser can see.

**Setup.** API on `http://localhost:5133`, web app on `http://localhost:5200` (always `localhost`, never
`127.0.0.1`). Use the synthetic dev accounts only. Check each role at **1280 and 360 px**, in **light and dark**.
Authorization is always enforced (M2.13): there is no switch to turn it off.

## 1. Signed-out visitor

- [ ] Welcome page loads; "I am a Customer / Programmer" switch changes the sign-in button text.
- [ ] Footer links do not overlap at 360 px.
- [ ] Sign up: email → 6-digit code → password. A wrong code is refused with a clear message; five wrong codes block the code.
- [ ] Forgot password: code → new password → sign in with the new one works, the old one does not.
- [ ] Typing a private page address (e.g. a project or engagement) while signed out shows the welcome or sign-in page, never data.
- [ ] Offline demo build (`flutter build web --no-web-resources-cdn`): with the network unplugged the app still loads and draws text (only "Sign in with Google" needs the internet).

## 2. Customer

- [ ] Sign in → customer home. A wrong password shows a calm error that does not say whether the account exists.
- [ ] Post a project with the wizard: title, budget, deadline, **numbered requirements**. The readiness check blocks a requirement that is too vague.
- [ ] Project details show the requirements in order, with the budget and deadline as entered.
- [ ] Applicants: compare side by side (price, days, review average or "New on DevLink", criteria met n/m). **No applicant email or phone is shown** anywhere.
- [ ] Accept one applicant → an engagement starts; the other applicants are told.
- [ ] Active work lists the engagement with its status chip; "n new messages" appears when the programmer wrote.
- [ ] Engagement page: review a delivery requirement by requirement (accept / needs changes with a note); revisions count down; cancellation can be requested and answered.
- [ ] Messages: send plain text; `<b>hi</b>` is refused; over 2000 characters is refused; the other side's reply appears within a few seconds without reloading.
- [ ] After completion, leave a review (1–5 and a comment). It stays hidden until the programmer reviews too (or 14 days pass).
- [ ] Notifications, search, saved posts and support work and show only this customer's own items.
- [ ] Sign out → welcome page. Back button does not show any private page. The session is revoked (signing in again is required).

## 3. Programmer

- [ ] Sign in → programmer home with "Find projects".
- [ ] Apply to an open project: price, days, a short plan per requirement. Applying twice to the same project is refused.
- [ ] My applications shows the status of each (pending / accepted / declined).
- [ ] Engagement: submit a delivery, marking each requirement met or not with a note or link; resubmit after "needs changes".
- [ ] Messages and the unread badge on the Active work icon work as for the customer; reading clears the badge.
- [ ] Review the customer after completion; the profile shows the average once reviews are visible.
- [ ] My profile: edit details, upload a CV and a certificate (PDF/image only, size limit enforced). **View CV** opens a new tab from `/api/Files/download?t=…` (a single-use link); copying that link into another browser or reusing it fails.
- [ ] A programmer cannot open another programmer's documents, or any customer page, by changing an id in the address.
- [ ] Sign out as for the customer.

## 4. Admin

- [ ] Staff sign-in at `http://localhost:5200/#/admin` → admin dashboard. A customer or programmer account is refused here.
- [ ] Users: list, search, suspend with a reason, unsuspend. A suspended user is signed out on their next action and cannot sign in.
- [ ] Posts: approve / remove; removed posts disappear from the feeds.
- [ ] Verifications: open a programmer, **View CV / View certificate** open through single-use links; verify / unverify updates the badge. Colours are consistent in light and dark.
- [ ] Support inbox: read and answer messages.
- [ ] Statistics: numbers load; the PDF export carries the "CONFIDENTIAL" line.
- [ ] Emails are visible to the admin only, never in customer or programmer screens.
- [ ] Sign out is visible on the dashboard and returns to the staff sign-in page.

## 5. Across roles

- [ ] **Two tabs, same account:** sign out in tab A → tab B is signed out on its next action (no private data after that).
- [ ] **Two tabs, different roles** (customer in one browser profile, programmer in another): messages, delivery and review states update on both sides.
- [ ] A customer cannot call programmer-only actions and the reverse (e.g. apply as a customer, accept as a programmer): the app shows a refusal, never a crash.
- [ ] Rate limits: sending messages very fast eventually shows "too many requests"; normal use never does.
- [ ] Dark mode and 360 px: no clipped text, no overlapping buttons, readable contrast (e.g. the message send button).
- [ ] Browser console shows no red errors other than the expected 401 for the session check before sign-in.
