# Delight Layer & Visual Direction — "Cute, proud, shareable" (2026-11-29)

> **Status:** Accepted (`Founder Decision #17`, [`ADR-030`](../../ios/DECISIONS.md)). Docs and design only. Post-pilot; nothing here changes Build #1 or the pre-pilot light freeze (`Founder Decision #13`).
> **Builds on:** [`2026-11-29-product-vision-and-gap-analysis.md`](2026-11-29-product-vision-and-gap-analysis.md) (`Founder Decision #16`, `ADR-029`).
> **Design canvas (private, claude.ai):** https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb, with pages *Vision v1*, *3 Directions* and *Delight features*.
> **Reference:** Chris Raroque's indie-app design playbook (founder research). It is reference only; ADR numbers win.

## 1. Why

Moms adopt an app because it is useful, and also because it is **beautiful, feels like theirs, makes them proud, and gets shown to friends**. Today's app is calm and correct but too quiet to make anyone say *"this is so cute"*. This layer adds pride and shareability **without streaks, guilt, or tracking**.

## 2. Decisions (Founder Decision #17)

### 2.1 Visual direction: B · Cute Pastel (leading, validate with moms)

- Butter / lilac / peach / mint category tints on a warm cream canvas, chunky rounded type, soft sticker-like cards, hedgehog front and centre.
- The founder leans to **B**. Before implementation, show A (Calm Premium+), B (Cute Pastel) and C (Bold Minimal) to the founder's sister plus 4 moms and ask: *"Which one would you screenshot for a friend?"* A clear preference for another direction reopens this choice.
- Every pastel pair must still pass WCAG contrast (`>= 4.5:1` text) and keep a dimmed Night variant for 3 a.m. Pastel is for the day; night stays dark and quiet.
- This changes the post-pilot palette and illustration direction of `ADR-024`. Motion, haptics, Reduce Motion and the 2-tap save rules stay as they are.

### 2.2 Pride without guilt

| Feature | What it is | Rules |
|---|---|---|
| **Baby's firsts** | The app notices baby moments (e.g. "longest sleep so far: 5 h 10 min") and celebrates them with the cheering hedgehog plus one cited science line. | Celebrates the **baby**, never the parent's consistency. No streaks, no "you missed a day". |
| **Weekly Rhythm Card** | An auto-made 9:16 card every Sunday: optional photo, week sleep bars, 3 highlights, one science fact, small Mali Ritam mark. | One-tap "hide name and photo" switch. Excludes `Dnevna nega` and all private surfaces. |
| **Monthly photo moment** | On each month-day (1 mo, 2 mo…) the hedgehog offers one photo, which feeds the card and the journal. | Max one offer per month; "Ne sada" is silent and not repeated that month. Shows only months taken, never empty slots. |
| **Keepsake journal (`Uspomene`, Pro)** | Month photos + a timeline of firsts (auto + manual) → printable first-year book. | Manual notes stay local. |

### 2.3 Social loop: what friends actually see

- **Shareable cards** (weekly card, first-moment card, postcard) with a subtle Mali Ritam mark.
- **Widgets + StandBy** pretty enough that friends ask "what app is that?". They never show the baby's name, notes or photos (`ADR-004` widget boundary unchanged).
- **Mom-to-mom invite card**: an image plus an App Store link, with a personal note. No referral codes, no tracking.

### 2.4 Hedgehog = living companion

Seven moods, one character: morning, sleeping with the baby, cheering a first, monthly photo, reading (Nauka / Pitaj waiting), cozy (saved / gift), and "oops, no worries" (errors / empty). One small animation plus a light haptic per moment, always honouring Reduce Motion. **The hedgehog follows the baby and never judges the parent**, and is never sad about a missed day.

### 2.5 Baby photos: on-device + encrypted backup

- Stored in private Application Support with the same file protection as the primary database (`ADR-004`), and included in the encrypted backup (`BackupCrypto`).
- **Never** in widgets, Live Activities, the App Group, the AI payload, CSV exports, or `Za smenu`. A photo leaves the phone only when the parent shares a card.
- Amends `ADR-023`'s "zero photos stored in SQLite/backups" clause. Storage format, size caps and backup impact are specced before implementation.

### 2.6 Tabs: `Početna · Ritam · Nauka · Uspomene`

`Uspomene` replaces the `Zapisi` tab. The full history list moves inside `Ritam` (one tap from the day picker). Final placement is confirmed in the Ritam Concept C spec (`Founder Decision #15`).

### 2.7 Learning without analytics SDKs (Raroque's spirit, privacy way)

Keep zero SDKs and `"Data Not Collected"` (`Founder Decision #8` stands). Replace PostHog/Loops/Canny with Raroque's highest-signal habit: **5–10 live onboarding calls**, watching moms use the app without helping, plus the in-app `FeedbackSheet` and the Day-7 / Day-21 check-ins.

### 2.8 Monetization layering

- **Free forever:** all logging, age-range reassurance, Nauka basics, firsts, weekly card, monthly photo prompt, widgets, invite card.
- **Pro (one-time, `ADR-022`):** the "cute and proud" extras: keepsake journal and first-year book, extra card styles, hedgehog outfits, partner sync.
- **AI companion:** separate small subscription (`ADR-029`).
- Raroque's "no free plan" model is intentionally **not** adopted: paywalled logging drove Nara Baby's recent rating to ~1.8 stars (founder monetization brief).

## 3. Open items (human-only)

- 5-mom direction check (A / B / C) before any pastel implementation.
- Final gouache hedgehog pose set for the seven moods (the canvas uses a vector stand-in).
- Photo storage size and backup budget spec; Serbian proofreading of new copy.
