# Landing page (D3)

The welcome page was rebuilt as a full landing page. The code is in `frontend/lib/pages/Common/welcome_page.dart` and `frontend/lib/pages/Common/landing/`. Patterns come from `RESEARCH.md` and motion rules from `MOTION_SYSTEM.md`.

## Sections, top to bottom

| Section | What moves, and why |
|---|---|
| Sticky header | Transparent at the top. After 8 px of scroll it gets a surface colour, a border and a background blur, so the links stay readable over content. |
| Hero | The copy fades in, then the visual settles (scale 0.97 to 1). The example project card runs a 9 s loop: an applicant slides in, three requirements tick one by one, and the bar fills to "3/4 accepted". This shows the product working without a sign-in. A role switch (customer or programmer) changes the sign-in button. |
| Stats | Live counts from `GET /api/Public/stats`, cached for 5 minutes. They count up once when 40% visible. With `DEMO_CONTENT` on, a fixed demo boost is added (see `DEMO_CONTENT.md`). If the request fails, the section is hidden. |
| Domains | A slow marquee of project types. It pauses on hover and off screen, runs the other way in Arabic, and becomes a still list under reduced motion. |
| How it works | Four illustrated steps that reveal with a 50 ms stagger. |
| Scope Coach teaser | Type an idea and get example requirements. These are labelled examples, not the AI: visitors are not signed in (`NEEDS_YOU.md` #17). Under them, "Sign up to try the real AI coach" leads to sign-up, where the real coach runs. |
| Why DevLink | "Usually" against "On DevLink", row by row. |
| Reputation | Levels and points from `PointsService` (New 0, Rising 100, Trusted 300, Expert 700) and a verified-portfolio card. |
| Stories | Fictional testimonials with initials avatars, shown only when `DEMO_CONTENT` is on. They auto-advance every 8 s and pause on hover or focus, with arrows and dots. |
| Trust | Five plain rules and a trust photo slot. |
| Final call to action and footer | Two paths (post a project or find projects), footer links, the language and theme switches, and staff sign-in. |

Every card has a hover lift and a keyboard focus ring. Six photos from Pixabay are bundled (131 KB, credits in `IMAGE_CREDITS.md`, and "Photos from Pixabay" in the footer): five around the hero card and one in the trust section. Each slot has a fixed size and shows a tint while its photo decodes, so nothing shifts.

## Measurements

These were taken on this laptop (Intel Iris Xe), headless Chromium using the GPU (Direct3D), on release web builds of `main` (before) and this branch (after), both served locally.

| | Before (main) | After |
|---|---|---|
| First Flutter frame, median of 5 loads (software-rendered Chromium) | 599 ms | 638 ms (ranges overlap: 542–1040 against 503–767) |
| Scrolling at 1280 px, after one warm-up pass | 60 fps | 60 fps, 0–4 frames over 25 ms |
| Scrolling at 390 px, after one warm-up pass | 60 fps | 59–60 fps |
| Idle on the hero while the card loop runs | 60 fps | 60 fps |
| `main.dart.js` | 4.9 MB | 5.0 MB |

The first scroll after a fresh load shows a few slow frames while the browser compiles its shaders. Flutter web cannot warm these up in advance.

Three fixes brought scrolling from 46–48 fps up to 60:

- Each section sits behind its own repaint boundary.
- The hero card waits on a timer between its moves, instead of rebuilding every frame.
- A finished reveal drops its visibility detector.

The 60 fps check in profile mode on a phone was not done, because building the APK is deferred (`NEEDS_YOU.md` #16). The 390 px numbers above come from the browser.

## Screenshots

These are in `screens/` (WebP). A video at both widths, in English and Arabic, light and dark, is kept locally in `.local/videos/landing-d3b.mp4` (with the photos; the first take without them is `landing-d3.mp4`) and is not committed.

1. `1-hero-en-light-1280.webp`
2. `2-hero-ar-dark-1280.webp`
3. `3-hero-en-dark-390.webp`
4. `4-hero-ar-light-390.webp`
5. `5-steps-en-light-1280.webp`
6. `6-coach-why-en-light-1280.webp`
7. `7-reputation-en-light-1280.webp`
8. `8-stories-trust-ar-dark-1280.webp`
