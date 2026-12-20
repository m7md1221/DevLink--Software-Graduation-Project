# DevLink demo guide

How to run the live demo: reset the data, check the setup, give the 10-minute or the 2-minute
version, and what to do if the internet or the AI fails.

## Accounts

Use these roles. Each person is shown by their profile name, never by email.

| Role | Shown as | Used for |
|---|---|---|
| Customer | Salon Owner | posting a project, comparing applicants, reviewing a delivery, a scope change |
| Programmer | Hala Codes | applying to a project |
| Programmer | Yousef Dev | profile, track record and verified portfolio |
| Admin | (staff sign-in at `/#/admin`) | approving projects, verifications, engagements that need help |

The sign-in details are in the team's private `.local/dev-accounts.json`. That file is never
committed and is never shown on screen.

**Sign in to every window before you share your screen.** Use three browser windows, each
already signed in:

1. a normal window as the Customer;
2. a private window as Programmer Hala;
3. a second browser (for example Edge) as the Admin.

## Reset the demo data

Run this before every rehearsal and before the real demo, and again afterwards:

```powershell
powershell -File tools\reset-demo.ps1
```

The script:

1. takes a verified backup of the current database into `%USERPROFILE%\DevLink-backups\devlink-db-<time>\`
   (with checksum, VERIFYONLY, CHECKDB and SHA-256);
2. restores the clean demo snapshot `%USERPROFILE%\DevLink-backups\demo-clean\devlink-demo-clean.bak`,
   after checking its SHA-256;
3. runs `tools/seed-demo.sql`, which only adds missing rows;
4. prints the counts.

Running it twice gives the same result. A clean reset prints:

| Item | Count |
|---|---|
| Customers | 8 |
| Programmers | 5 |
| Projects (posts) | 23 |
| Web projects | 11 |
| Mobile projects | 3 |
| Embedded projects | 2 |
| Applications | 22 |
| Engagements active | 3 |
| Engagements delivered | 1 |
| Engagements completed | 2 |
| Engagements needing help | 1 |
| Reviews | 4 |
| Messages | 4 |
| Scope changes | 1 |

The snapshot is made once with `tools\reset-demo.ps1 -SaveClean`. Only run that on a database you
have checked is in its clean demo state. After a migration, save it again: the current snapshot
includes the admin record table (P15). Earlier snapshots are kept in `demo-clean\archive-before-p15\`
and `demo-clean\archive-before-p12\`.

## Checklist for the day

Check each item about 30 minutes before you start.

- [ ] **Internet:** it works, and a phone hotspot is ready as a backup.
- [ ] **Everything running:** `powershell -File tools\start-demo.ps1` starts the database, the email inbox, the
      API and the web app, each in its own window, and opens the welcome page. It uses the build in
      `frontend/build/web`; make a fresh one with `flutter build web --release --no-web-resources-cdn`.
- [ ] **Email:** open http://localhost:8025 to see emails. Every email the app sends arrives in this local inbox
      (Mailpit), so sign-up works without the internet. **System health** shows **Email: Working**.
- [ ] **AI status:** sign in as the Customer and open **New project**.
  - [ ] The **Scope Coach** box is shown. If it is missing, there is no AI key.
  - [ ] Try one idea and check that suggestions come back.
  - [ ] Each person has 10 AI calls per hour, and the count resets when the API restarts. Restart
        the API after rehearsing.
- [ ] **Reset done:** `tools\reset-demo.ps1` printed the counts above.
- [ ] **Browser:**
  - [ ] Zoom is 100% (Ctrl+0), the window is maximized, and the bookmarks bar is hidden.
  - [ ] Notifications and pop-ups from other apps are muted.
- [ ] **Light theme:** the moon icon is visible in the top bar. If you see a sun, click it.
- [ ] **Language:** the app is in English, so the button in the top bar reads "العربية".
- [ ] **Three windows** are signed in (see Accounts) and closed on the home page.
- [ ] **Android (optional):** the phone or emulator has the APK from `docs/MOBILE_SETUP.md`, built
      with the right `API_BASE_URL`, and is signed in as Programmer Yousef, on the home tab.
- [ ] **Fallback video:** `devlink-demo.mp4` and `devlink-highlights.mp4` are copied to the desktop
      and open in the video player.

## The 10-minute demo

Times are cumulative. **Bold** words are the exact buttons and labels to click.

### 0:00 Welcome (30 s), any window, signed out or in a fresh private window

- On the welcome page, show the three promises: numbered requirements, side-by-side comparison
  and acceptance requirement by requirement.
- Say: "DevLink helps small businesses hire freelance programmers with requirements anyone can check."

### 0:30 A clear project (2 min 30 s), Customer window

1. Click **New project**.
2. In **Your idea**, type: *I want customers to book a haircut online instead of calling me all day,
   and to stop double bookings.*
3. Click **Suggest requirements**. The answer is labelled **AI suggestion**.
4. Show the testable requirements, the unclear word, the questions and the budget estimate. Untick
   one suggestion, then click **Use selected in my draft**.
5. Under **Start from a template (optional)**, click **Clinic or salon booking**. The template fills
   only the empty fields.
6. Change **Project title** to *Online booking for a barber shop in Nablus*, then click **Next**.
7. Show the **Problem and users** step and click **Next**.
8. On **Acceptance criteria**, show that each requirement is one sentence. Click **Next**.
9. On **Budget and review**, the **Readiness check** shows **Ready to submit**.
10. Click **Submit for review**.

### 3:00 Moderation (30 s), Admin window

1. Open **Posts management**. The new project is at the top.
2. Click **Approve**, then **Approve** again in the dialog.

### 3:30 Applying (1 min 30 s), Programmer Hala window

1. On the home feed, click the **Web** chip: the feed shows only Web projects, and every card has its
   domain badge. Click the barber shop project, then **Apply with your plan**.
2. Answer each requirement: **Will meet** for most. Choose **Needs clarification** on one and type
   a question.
3. Click **Next**. Fill in **Your amount** (360), **Duration** (14) and **Your approach** (at least
   100 characters), then click **Next**.
4. Click **Send application**.

### 5:00 Choosing (1 min), Customer window

1. Open the project and click **Compare applicants**.
2. Show that the table can be sorted and that DevLink never ranks applicants. The **Level** column
   shows each programmer's points; sort by it to show the highest first.
3. Click **Hala Codes**, show the answers and the **Track record**, then click **Accept this
   application** and **Accept**.

### 6:00 Reviewing a delivery (1 min 30 s), Customer window

1. Click **Active work** and open **Menu and ordering page for a juice bar** (delivered by Hala).
2. Click **Review delivery**, then **Summarise this delivery**. The AI explains each requirement and
   how to check it, marked advisory.
3. Mark the first requirements **Accept**. Mark one **Needs revision** and fill in **What needs to
   change**.
4. Click **Send review**. One revision round is now used, out of two.

### 7:30 Scope change (1 min), Customer window

1. Open **Website for a carpentry workshop in Jenin** from **Active work**.
2. Click **Propose a change**. In **Describe the change in your own words**, type *add a page with
   photos of finished kitchens*.
3. Click **Draft with AI**. Check the wording, the extra days and the new amount, then click
   **Send proposal**.
4. Say: "Nothing changes until the programmer accepts."
5. Optional, with the Programmer Yousef window side by side: type a message in the thread on one side.
   It appears on the other side at once, with no refresh.

### 8:30 Reputation (30 s), Customer window

- Open Yousef Dev's profile, for example from an application or the **Suggested people** list.
- Show the **Track record**, which counts only completed DevLink work, and the **Verified portfolio**.
- Show the **Level** card with its points, then click **How points work**: the rules come from the
  server, and nobody can set points by hand.

### 9:00 Arabic and dark mode (20 s), any window

1. Click **العربية**. The whole app switches to right-to-left.
2. Click the moon icon for dark mode.
3. Switch both back: **English**, then the sun icon.

### 9:20 For the DevLink team (40 s), Admin window

1. On the dashboard, show **Verifications** and **Statistics**. On Statistics, scroll to **Agreed amounts**:
   active and completed value, averages, value by start month and by domain. Say: "DevLink does not
   handle money; these are the amounts the parties agreed and pay each other directly." Below it,
   **System health** shows the API, the database, live connections, sessions and the last 24 hours of
   the security log, as counts only. Click **Check again**.
2. Open **Engagements that need help**, then **Price list page for a car wash**. Both revision
   rounds are used.
3. Click **Prepare a brief**. The AI lists each side's view, the real gap and fair options. It
   decides nothing.
4. If there is time (20 s): scroll to **Resolve**. Click **Record a decision**, keep **Agreed wording**, choose requirement 2
   and type what both sides agreed, for example "Every price from the customer's list, large cars
   included." Click **Record decision**. It appears under **Admin record** with who and when, and in
   the timeline, and both parties get a notification. Say: "Notes stay private; messages and
   decisions reach both parties; every action is recorded."
5. Optional (20 s), with a member window side by side: open **Support center** in the admin window, then
   send a request from the member's **Contact support**. It appears in the admin list at once. Reply,
   and the reply shows under the member's **My messages** without a refresh.

### Optional: sign up with a real code (45 s), a private window

1. On the welcome page choose **Customer**, click **Get started** and enter any address, for example
   `demo@example.test`.
2. Open http://localhost:8025 and show the verification email: the logo, the code and when it expires.
3. Type the code and finish the sign-up. In Arabic, the email arrives in Arabic.

### Optional: the Android app (30 s), phone or emulator

Only if time allows; it fits after the Arabic step.

1. Show the home tab on the phone, signed in as Yousef: the same projects and layout as on the web.
2. Open **Profile**, scroll to **Documents** and tap **View** on the CV. Android's **Save** dialog
   opens with the file name.
3. Say: "The same Flutter code builds the Android app. The phone keeps its session in Android's
   encrypted storage, and private files still need a single-use link and the same session."

### 10:00 Close

- Say: "Clear requirements, fair applications, and work you can check."
- Afterwards, run `tools\reset-demo.ps1`.

## The 2-minute version

Use one Customer window and one Admin window, both signed in.

1. **0:00 Welcome (10 s):** the three promises.
2. **0:10 Scope Coach (40 s):** click **New project**, type the barber shop idea, click **Suggest
   requirements**, then **Use selected in my draft**. Show the **Readiness check** on the last step,
   but do not submit.
3. **0:50 Compare (20 s):** click **Active work**, open a project with applicants, then **Compare
   applicants**.
4. **1:10 Review with AI (30 s):** open the juice bar engagement, click **Review delivery**, then
   **Summarise this delivery**.
5. **1:40 Arabic (10 s):** click **العربية**, then switch back.
6. **1:50 Mediation (10 s):** in the Admin window, open **Engagements that need help**, the car wash
   project, then **Prepare a brief**.

## If something fails

| Problem | What to do |
|---|---|
| The internet is down | Play `devlink-demo.mp4` (the full story, with voice-over), or `devlink-highlights.mp4` (90 seconds) if time is short. Every feature works without the internet except the AI. |
| The AI fails or is slow (no **Scope Coach** box, or **AI suggestion unavailable**) | Say "the AI only advises; everything works without it". Continue by hand: use the template instead of the Scope Coach, and review the delivery without the summary. For the AI features, play the matching chapter of the video. |
| You hit the AI quota (10 calls per person per hour) | Restart the API, which resets the count, or play the video chapter. |
| The app says "Email sending is not available right now" | Run `powershell -File tools\start-demo.ps1` again: it starts the email inbox if it stopped. |
| The API or the database stops | Run `powershell -File tools\start-demo.ps1` again. If it does not recover within a minute, play the video. |
| You are signed out | Sign in again *off screen*. Never type a password while sharing your screen. |
| Messages or the bell do not update at once | The live connection is down (for example a proxy that blocks WebSockets). The app falls back to checking every few seconds, so wait a moment or continue. |
| The data looks wrong after a rehearsal | Run `powershell -File tools\reset-demo.ps1`. It takes about a minute. |

The videos are made with the story recorder after a reset, with the AI key on. They are kept in
`.local/videos/`, which is not committed, so copy them to the demo laptop.

**Recorded 2026-12-08** on the finished product: `devlink-demo.mp4` (7 min, narrated, with captions
and chapter cards) and `devlink-highlights.mp4` (90 s). The story also shows the project domain,
levels and points, live messages, the agreed amounts and the admin's Resolve section. The Android
app has its own short phone clip, `.local/captures/p17/p17-phone-flow.mp4`. No email appears in
either video.
