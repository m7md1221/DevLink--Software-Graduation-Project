# Motion in the app (D4)

D4 carries the motion system from the landing page into the signed-in app. Everything uses the tokens in
`DLMotion` (see [MOTION_SYSTEM.md](MOTION_SYSTEM.md)) and turns off under reduced motion.

## What changed

| Where | Motion |
|---|---|
| Page transitions | `dl_transitions.dart` uses `DLMotion.base` with decelerate in and accelerate out; reduced motion swaps instantly. |
| Home feeds (customer, programmer) | Skeleton cards while loading, then the first eight posts fade and rise in a stagger. A new domain filter replays the entrance without losing the scroll position. |
| Home tabs | `DLFadeIndexedStack`: the new tab fades in, and each tab keeps its state. |
| Saved posts, search results, my applications | Same list entrance (`DLEntranceScope` + `dlListItem`). Only items present in the first 600 ms animate; later or paged items appear at once. |
| Detail and admin pages | `DLSkeletonPage` replaces ten full-page spinners, so the layout does not jump when content arrives. |
| Empty and error states | Fade in (`dlEnter`). |
| Success dialogs (8) | `DLSuccessMark`: the circle grows, the check pops, and a ring settles. |
| Accepted progress bar | Animates to its new value with the emphasized curve. |

## Feedback moments

In `widgets/motion/dl_feedback.dart`:

| Where | Motion |
|---|---|
| Requirement accepted | `DLBump`: the status chip pops once with a soft ring when it becomes accepted. The bar and the "n/m accepted" count move with it. |
| Engagement completed | `showDLCelebration`: 900 ms later, a card with the success mark and a small burst of dots. Closes by itself or on a tap. Shown only when the page sees the status change. |
| Messages | `DLMessageIn`: a bubble that arrives while the thread is open slides in from its own side, mirrored in Arabic. Older messages do not move. |
| Toasts | `DLScaffoldMessenger` draws every plain SnackBar as a toast that slides up. Call sites are unchanged. |
| Numbers | `DLAnimatedCount` rolls points, unread counts, accepted and criteria met to a new value; a level change pops its icon. |
| Loading | The engagement page uses `DLSkeletonPage`; the compare screen uses `DLSkeletonList`. |

## Checks

- `flutter test`: 226 pass, including new tests for the stagger, state kept across rebuilds, late items, replay, the success mark (normal and reduced) and the tab fade.
- `flutter analyze`: 19 issues, the same as main (none new).
- Goldens: welcome screens regenerated; images are precached so light and dark are deterministic.
- Web release build passes.

## Video

`.local/videos/motion-d4.mp4` (2:23, not in the repo):
- customer, desktop: light, dark and Arabic;
- programmer, phone: dark English and Arabic.

The sign-ins happen before recording, so no credentials are on screen. The success-mark scene sends one real support message ("Motion check") in the dev database.

`.local/videos/motion-d4b.mp4` (1:18, not in the repo): an engagement from a new message to completion, then Arabic in dark.
