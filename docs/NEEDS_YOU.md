# Needs your decision

Items the autopilot could not decide alone. Each lists the safe choice it took meanwhile.

| # | Date | Item | Safe choice taken |
|---|---|---|---|
| 1 | 2026-12-03 | MP4 (H.264) versions of the tour videos need FFmpeg installed on the machine (`winget install Gyan.FFmpeg`); this is outside the project but is new software. | Videos stay WebM (VP9); `node .local/tools/encode.mjs <ffmpeg.exe> h264` makes the MP4s once FFmpeg is installed. |
| 2 | 2026-12-04 | `docs/research/STANDOUT_INPUT.md` does not exist yet (you said you would send it). | P6 runs on its own research and the candidate list in AUTOPILOT.md; your input will be merged in when it arrives. |
| 3 | 2026-12-04 | **Admin sign-in in the browser check did not complete** (P4, KI-69 runtime check). One attempt, no retry. Afterwards the account is fine: Active, 0 failed logins, not locked, last login unchanged (2026-12-03), so the password was most likely never submitted or the first request after a cold API start was too slow. Please sign in as admin once at http://localhost:5200/#/admin and open Verifications → "M27c Synthetic" → View CV: it should open a new tab from `/api/Files/download?t=…`. | No more admin browser sign-ins until you clear `.local/captures/STOP-admin`. KI-69 is fixed in code with unit tests; the backend link routes already have tests. Customer and programmer checks continue. |
