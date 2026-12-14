# Motion and imagery system (D2)

Every animation takes its timing from `frontend/lib/theme/motion.dart` (`DLMotion`). The shared widgets are in `frontend/lib/widgets/motion/dl_motion.dart`.

## Principles

1. **Motion explains something.** It shows where a thing came from, what changed, or that an action worked. Nothing moves for decoration alone.
2. **Once is enough.** Reveals run the first time a section is seen and never again on the way back up.
3. **Fast for feedback, slower for arrivals.** Hover and press use `fast`, content arriving uses `base`, and hero and success moments use `slow`.
4. **Reduced motion is a first-class mode.** When the platform asks for it (`MediaQuery.disableAnimations`), nothing moves. Changes are instant, or at most a fade. Loops stop on their final frame, auto-advance stops, and the marquee becomes a still list.
5. **Off screen, nothing runs.** Loops and the marquee pause when they are not visible (`visibility_detector`).
6. **The reading direction decides the direction of travel.** Anything that slides follows the language. In Arabic, things enter from the left (the end of the line) and the marquee runs the other way.
7. **Still means no frames.** A loop with long pauses waits on a timer, not the ticker, so the page draws nothing while nothing moves. A finished reveal removes its own wrappers and detector. Each section of a long page sits behind a `RepaintBoundary`, so scrolling moves layers instead of repainting the page. Measured numbers are in `LANDING_D3.md`.

## Tokens

| Token | Value | Use |
|---|---|---|
| `fast` | 150 ms | Hover, press, focus, small state changes |
| `base` | 250 ms | Reveals, cards, tabs, the carousel dots |
| `slow` | 400 ms | Hero entrance (×2), progress fills, story change, counters (×3) |
| `stagger` | 50 ms per item, at most 300 ms in total | Lists and grids arriving in reading order |
| `standard` | cubic(0.2, 0, 0, 1) | Things that move from one place to another |
| `emphasized` | Material emphasized | Hero "settle", dialogs, success moments |
| `decelerate` | cubic(0, 0, 0, 1) | Things arriving: reveals, toasts, list items |
| `accelerate` | cubic(0.3, 0, 1, 1) | Things leaving |
| `nudge` / `shift` / `travel` | 8 / 16 / 24 px | List items / cards and sections / hero pieces and toasts |
| `hoverLift`, `hoverScale` | 3 px, 1.015 | Card hover |

Helpers:
- `DLMotion.reduced(context)` is true under reduced motion, and in tests.
- `DLMotion.of(context, d)` returns `d`, or zero when motion is reduced.
- `DLMotion.staggerFor(i)` gives the delay for item `i`.

## Widgets

| Widget | What it does | Reduced motion |
|---|---|---|
| `DLReveal` | Fades in and rises `shift` px the first time it is 10% visible. Pass `index` for stagger. | Child shown at once, with no wrapper |
| `dlEnter(...)` | One-shot entrance for content that appears after an action (Scope Coach suggestions). Uses `flutter_animate`. | Plain child |
| `DLHoverLift` | Hover: rises 3 px with a wider, softer shadow (optional 1.5% scale). Keyboard focus anywhere inside draws a 2 px primary ring. | Shadow changes only |
| `DLCountUp` | Counts from 0 to the value when 40% visible. Digits have a fixed width; the screen reader hears only the final number. | Final number |
| `DLMarquee` | Endless row of chips at 28 px/s. Pauses on hover and off screen, and reverses in RTL. | Still, wrapped list |
| `DLEntranceScope` + `dlListItem(...)` (D4) | When a list's content arrives, its first eight items fade and rise with a 50 ms stagger. Items built later (scrolling, rebuilds) appear as they are. Change `round` to play it again (a new filter). The wrapper never changes, so an item keeps its state. | Items shown at once |
| `DLSuccessMark` (D4) | Top of a success dialog: the circle grows in with a small overshoot, the icon pops in, one soft ring spreads out. | Finished mark |
| `DLSkeletonList` / `DLSkeletonPage` (D4) | Rows in the shape of the content while it loads, pulsing gently. `DLSkeletonPage` is the whole-page version at reading width. | Still rows, no ticker |
| `DLEmptyState` / `DLErrorState` (D4) | Arrive with a short fade and rise, so an empty list reads as an answer. | Shown at once |
| `DLAcceptedProgress` (D4) | A newly accepted requirement fills the bar over `slow` with the emphasized curve. | Jumps to the value |
| `DLFadeIndexedStack` (D4) | Home tabs: every tab stays alive (scroll kept); the newly chosen one fades in over `base`. | Plain cut |
| Page transitions (D4) | Fade-through on every route (`DLFadeThroughTransitionsBuilder`): the old page fades out over the first 35% of `base`, then the new page fades in and rises slightly. | No transition |

## Packages

Only the two approved packages were added (`pubspec.lock` changes only by these and their one dependency):

- `flutter_animate` 4.5.2 (Flutter Favorite), with its dependency `flutter_shaders` 0.1.5.
- `visibility_detector` 0.4.0+2.

No Lottie: the empty states in D4 will be drawn in Flutter, so there is no licence to track.

## Imagery

- **Sources.** Real photos only, from Pixabay (Pixabay Content License; Unsplash or Pexels are also allowed), of:
  - people working;
  - small business owners (clinic, café, shop, workshop);
  - developers.

  Diverse, and from our region where possible. No brand logos and no famous people.
- **Format and size.** Cropped and compressed to WebP, bundled in `frontend/assets/images/landing/`, under 2.5 MB in total. Each file's source, author and licence is listed in `IMAGE_CREDITS.md`.
- **Loading.** Shown with fixed width and height, so there is no layout shift. While a photo decodes, its slot shows the tint, then the photo fades in (`base`; instant under reduced motion). Decoded at no more than twice the shown size. Never loaded from the network.
- **Fallback.** Until a photo is bundled, or if it cannot be read, a drawn tile (gradient and icon) takes its exact place.
- **Status.** Six photos are bundled (131 KB in total). See `IMAGE_CREDITS.md`.

## Demo content

All in `frontend/lib/demo/demo_content.dart`, behind `DEMO_CONTENT` (on by default). See `DEMO_CONTENT.md`.

## Testing

- `test/flutter_test_config.dart` sets `DLMotion.forceReduced = true` for every test. Goldens then show final frames, and no loop keeps a timer running.
- `test/widgets/motion_widgets_test.dart` turns motion back on and tests:
  - the reveal and the count-up, and their still versions;
  - the marquee's direction (it reverses in Arabic) and its still version;
  - the hover lift (none under reduced motion);
  - the stagger limit.
- `test/pages/landing_test.dart` covers the landing page itself (D3).
