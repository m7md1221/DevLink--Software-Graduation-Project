# Demo content

DevLink is a graduation prototype, so the landing page carries some sample content. All of it is in `frontend/lib/demo/demo_content.dart` and is controlled by one setting:

```
flutter build web --dart-define=DEMO_CONTENT=false   # hides all sample content
```

`DEMO_CONTENT` is on by default.

## Rules

- **Fictional only.** Every name, role, business and quote is invented. There are no real people, companies, brands or logos.
- **No photos for testimonials.** They use initials avatars (`DLAvatar`), never stock photos of real people next to invented quotes.
- **Labelled on screen.** The stories section says "Sample stories for this prototype. Names and businesses are fictional." The Scope Coach teaser says "Example suggestions."

## What it contains

| Item | Where it shows | When DEMO_CONTENT=false |
|---|---|---|
| 4 testimonials (Rana Saadeh, Omar Haddad, Lina Barghouti, Yazan Khoury; all fictional) with a one-line result each | Landing "Stories" carousel; "Stories" footer link | Section and link hidden |
| Stats boost: +120 projects, +860 requirements accepted, +240 programmers, +95 completed | Landing counters (added to the live counts) | Live counts only |
| Scope Coach examples: 3 requirements each for clinic, café, shop and sensor ideas, plus a general fallback | Landing "Try the Scope Coach" teaser | Still shown, because it is a labelled example, not a claim |

The rest of the landing page is product text, and the example project card and portfolio describe how the product works. Their names (Hala Codes, Omar Haddad) are also fictional.

## Live numbers

The counters come from `GET /api/Public/stats`:
- an anonymous endpoint that returns counts only;
- cached for 5 minutes, so one database read serves every visitor.

It returns:
- **projects:** approved, visible projects;
- **requirements accepted;**
- **programmers:** active programmer accounts;
- **completed engagements.**

If the server cannot be reached, the counters are hidden rather than shown as zeros.
