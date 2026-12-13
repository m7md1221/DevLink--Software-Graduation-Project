# Image credits

Every bundled photo is listed here with its source page, author and licence. Photos come only from Unsplash (Unsplash License) or Pexels (Pexels License): free for commercial and non-commercial use, no permission needed, attribution appreciated. No brand logos, no famous people.

| File (frontend/assets/images/landing/) | Shows | Source page | Author | Licence | Size |
|---|---|---|---|---|---|
| clinic.webp | A clinic owner at her desk | not yet bundled | | | |
| cafe.webp | A café owner behind the counter | not yet bundled | | | |
| developer.webp | A programmer at work | not yet bundled | | | |
| workshop.webp | A workshop owner with a tablet | not yet bundled | | | |
| trust.webp | A customer and a programmer reviewing work together | not yet bundled | | | |

**Status (2026-12-13).** The photos are not in yet:
- Unsplash and Pexels refuse automated visits (403).
- Their search needs an API key.

Until the files exist, the landing page draws a gradient tile with an icon at the exact same size, so nothing shifts when the photos arrive. See NEEDS_YOU #18 for the two ways to add them.

**Steps when adding a photo:**
1. Download from the photo's own page.
2. Crop to the shown ratio (1:1 for the circles, 3:2 for the wide tile and the trust photo).
3. Resize to twice the shown size (at most 1600 px wide).
4. Save as WebP at quality 75–80.
5. Fill in the row.
6. Add `assets/images/landing/` to `pubspec.yaml`.

Keep the total under 2.5 MB.
