# Landing and motion research (D1)

Date: 2026-12-13. Time spent: about 1 hour.

## How it was done

- **Pages opened.** A headless browser opened each homepage at 1280 px and recorded:
  - the heading outline and the visible calls to action;
  - running animations;
  - hover transition times;
  - elements hidden until scrolled to (scroll reveals);
  - image lazy-loading;
  - `prefers-reduced-motion` rules;
  - whether the header is sticky or blurred.
- **Screenshots.** They are in `.local/design-refs/` and are never committed.
- **Blocked sites.** Upwork, Fiverr and Mostaql blocked automated visits (Cloudflare page or 403). Toptal was blocked in the browser but read as text. For Upwork the notes below come from the brief, and Fiverr and Mostaql are not used as evidence.

## What each site does

| Site | Hero | Section order | Motion and interaction (measured) |
|---|---|---|---|
| GoFundMe | Eyebrow chip ("#1 crowdfunding platform"), very large two-line headline, two-line reassurance ("You don't have to figure it out alone. Start one step at a time."), one dark pill button. A wide arc of candid photos rises from below the fold. | Big money stat line → 3 steps (create, share, receive) → discover → featured topics → how it works → trust leader → footer | Sticky header. Hover transitions 0.2–0.5 s. 33 reduced-motion rules. A step number animates while loading. Almost no scroll reveals: calm, photo-led. |
| Stripe | Long headline with a product sentence. Live animated gradient. "Get started" next to "Sign up with Google". | Product grid (6 cards with live mini-demos) → "backbone of global commerce" stats (135+ currencies, $1.9T, 99.999%) → customer stories with one big photo and 3 numbers each → integration paths → final CTA | 96 elements reveal on scroll. 91 running animations. Hover 0.3 s on 147 elements. 47 of 48 images lazy. Every product card shows the product working, not a picture of it. |
| Linear | Short headline, two buttons ("Get started", "Request a demo"), a small "New" pill on the right. A full product screenshot under the hero settles in. | Product UI hero → 4 workflow steps (Intake, Plan, Build, Review) → AI section → review section → automation → platform → final CTA → footer | Blurred header. Hover 0.1–0.16 s (fast and crisp). 84 reduced-motion rules. Hero frame "settles" (slight scale and fade) once; a caret blinks in the composer. |
| Airbnb | Search first: the hero is the tool (where, when, who). | Category tabs → listing grid → inspiration → footer | Hover 0.2–0.3 s. Tabs animate their underline. Photos on cards with a heart button. Reduced-motion rules present. |
| Toptal (text) | "Hire the Top 3% …" with expert profile cards (name, title) next to it. One CTA. | Services → client logos → 7 talent category cards → ranking/trust → 3-step "Hiring made easy" → partner content → final CTA → blog | Not measured (text only). |
| Upwork (brief) | Talent cards with stats. The main CTA is a free AI project-scoping quiz. | Illustrated how-it-works cards → testimonials with headshots | Not measured. |

**Common to the best of them:**
- one primary action;
- the product itself shown in the hero (Stripe, Linear);
- a stat line;
- three or four steps;
- trust with a real photo (GoFundMe, Stripe stories);
- fast hover (100–300 ms);
- a reveal-on-scroll that happens once;
- reduced-motion support.

**DevLink's difference:** the numbered requirements a customer writes are the same list the delivery is checked against. No other site shows that loop, so the hero must show it working.

## 15 patterns to adopt

| # | Pattern | Seen at | DevLink screen | Purpose of the motion |
|---|---|---|---|---|
| 1 | Eyebrow chip + strong two-line headline + one-line reassurance | GoFundMe, Linear | Welcome hero | None; hierarchy only |
| 2 | One primary CTA, with the role choice right next to it | GoFundMe, Toptal | Welcome hero | Button lift on hover = "this is clickable" |
| 3 | Show the product working in the hero, not a picture of it | Stripe, Linear | Welcome hero preview card: requirements tick one by one, "3/4 accepted" fills, an applicant slides in | Explains the core loop without reading |
| 4 | Candid photo collage beside the product | GoFundMe | Welcome hero (rounded and circular photos of a clinic, café, workshop, developers) | Static. Photos fade in once on load. |
| 5 | Free AI scoping as an entry point | Upwork (brief) | Welcome "Try the AI Scope Coach" teaser → new project | Suggested requirements appear one after another, showing they were generated |
| 6 | Big stat line from real numbers | GoFundMe, Stripe | Welcome stats (projects, requirements accepted, programmers, completed engagements) | Counters count up once when scrolled into view |
| 7 | 3–4 numbered steps with an illustration each | GoFundMe, Linear, Toptal | Welcome how it works | Staggered reveal = reading order |
| 8 | Comparison of the common problem against our way | Stripe product sections | Welcome "Why DevLink" | Reveal only |
| 9 | Category strip | Airbnb tabs, Toptal categories | Welcome domain marquee (Web, Mobile, Embedded, skills); later the feed's domain filters | A slow marquee shows breadth. It stops on hover and under reduced motion. |
| 10 | Stories with a few numbers each | Stripe stories | Welcome testimonials carousel (demo content, initials avatars) | Carousel slides only when the user asks, or slowly with pause on hover |
| 11 | Trust section with a real photo | GoFundMe, Stripe | Welcome trust and safety (payments direct, requirements checked, compare never rank, disputes) | Reveal only |
| 12 | Sticky header that blurs on scroll | Linear | Welcome header, then the app's top bar | Shadow and blur appear only after scrolling = "you have left the top" |
| 13 | Fast, consistent hover: lift and shadow in 150–250 ms | Linear, Stripe, Airbnb | Every card and button | Cause and effect for pointer users; visible focus ring for keyboard users |
| 14 | Hero screenshot that "settles" once (small scale and fade) | Linear | Welcome hero preview; later page transitions (fade-through) | Directs the first look to the product |
| 15 | Reduced motion respected everywhere | GoFundMe, Linear (dozens of rules) | Whole app (`DLMotion.reduced`) | No movement, only instant or opacity changes |

Phase D4 reuses 3, 6, 7, 12, 13 and 14 for skeletons, success moments, progress fills and list stagger.
