# maliritam.com — Static Site (Cloudflare Pages)

Calm, email-free, zero-cookie website for **Mali Ritam / Little Rhythm**. Plain HTML + one CSS file + PNG mascots. **Zero JavaScript, zero analytics, zero cookies, zero forms, zero third-party fonts/CDNs.**

| Route | File | Used by |
|---|---|---|
| `/` | [`index.html`](index.html) | Landing page, playbook revision (bilingual, automatic Day/Night v3, one-sentence hero + one upright Night screenshot, 3 close-cropped feature cards incl. a real `Nauka` card, 30-second muted demo video, native FAQ, quiet pre-launch "Uskoro na App Store-u" label) |
| `/privacy/` | [`privacy/index.html`](privacy/index.html) | App `PublicSiteLinks.privacyPolicyURLString`, App Store Connect **Privacy Policy URL** |
| `/terms/` | [`terms/index.html`](terms/index.html) | App `PublicSiteLinks.termsOfUseURLString`, App Store Connect **EULA / Terms** link |
| `/feedback/` | [`feedback/index.html`](feedback/index.html) | App `PublicSiteLinks.feedbackBoardFallbackURLString`, App Store Connect **Support URL** |
| *(any other)* | [`404.html`](404.html) | Calm bilingual "page not found" (stops Cloudflare's default SPA fallback) |

Cloudflare automatically redirects `/privacy` → `/privacy/` (and likewise for `/terms` and `/feedback`), so the app's URLs without a trailing slash still work.

**Language:** Serbian (`sr-Latn`, Ekavica) shows by default. Adding `#en` to any URL (for example `https://maliritam.com/privacy/#en`) shows English instead. This uses CSS only, with no cookies and no scripts. Browsers that can't do this show both languages, one after the other.

---

## 5-Minute Deploy from iPad Safari (No Mac Needed)

1. Open **dash.cloudflare.com** in iPad Safari and sign in (or create a free account).
2. Go to **Workers & Pages → Create → Pages → Connect to Git**, authorize GitHub, and pick **`kljajic-luka/MaliRitam`**.
3. Fill in the build settings exactly:
   - **Production branch:** `main`
   - **Framework preset:** `None`
   - **Build command:** *(leave empty — if the field insists, type `exit 0`)*
   - **Build output directory:** `/`
   - **Root directory (advanced):** `site`
4. Tap **Save and Deploy**. Wait about 1 minute, then open the `*.pages.dev` link and check `/`, `/privacy/`, `/terms/`, `/feedback/`.
5. In the project, open **Custom domains → Set up a custom domain**, enter `maliritam.com` (then repeat for `www.maliritam.com`), and follow the DNS prompts. HTTPS turns on automatically.

### Keep it privacy-clean (one-time checks in the Cloudflare dashboard)

- **Web Analytics:** leave **off** for this Pages project and the `maliritam.com` zone (Founder Decision #8 — no analytics).
- **Scrape Shield → Email Address Obfuscation:** turn **off** for the zone. Otherwise Cloudflare injects a script and rewrites the `mailto:` links (the strict CSP would block it, and the support link could break).
- **Zaraz, Rocket Loader, Bot Fight Mode JS challenges:** leave **off**. They inject scripts.

### Verify after deploy (iPad Safari)

- Open each route in Day and Night mode (iPad **Settings → Display & Brightness**). The hedgehog should switch to its night version.
- Tap **English**. The URL ends in `#en` and the page switches language.
- Optional: in any online header checker, confirm `content-security-policy`, `referrer-policy: no-referrer` and `x-content-type-options: nosniff` on `https://maliritam.com/`.

**App Store Connect links:** Privacy Policy URL `https://maliritam.com/privacy/` · Support URL `https://maliritam.com/feedback/` · License Agreement: keep **Apple Standard EULA**, and use `https://maliritam.com/terms/` in the App Description footer. For the English (U.S./U.K.) storefront you can append `#en`.

---

## Editing Rules

- **Legal text is word-for-word from [`ios/PRIVACY_AND_APP_STORE_PACK.md`](../ios/PRIVACY_AND_APP_STORE_PACK.md) §1.** Edit the pack first, then mirror the same words inside the `data-pack="…"` blocks. `scripts/check-site.py` (run by `./scripts/check.sh`) fails if they drift.
- **Screenshots (real Build #1 Simulator captures, synthetic data only):** `assets/screens/*-sr.png` / `*-en.png` (750 × 1630: `hero-night-timer`, `feature-1-feed-day`, `feature-2-ritam-day`, `feature-3-nauka-day`) are resized captures from the Build #1 Simulator walkthrough (`FullAppTourUITests`, synthetic seeded data only — never real family data), showing the pastel Day & Night v3 palette, shared single-row header, and updated capture/Ritam/Nauka screens. Currently both `*-sr.png` and `*-en.png` use the verified Serbian simulator captures until a dedicated English simulator walkthrough is recorded.
- **Demo video:** `assets/demo/demo-sr.mp4` / `demo-en.mp4` (30 s, 600 × 1304, H.264, muted, burned-in captions, ≤ 4 MB each) and `poster-sr.png` / `poster-en.png` are rendered mock-ups from the same generator, so `site/_headers` allows `media-src 'self'`. Swap in the real `MotionTourUITests` simulator recording when available.
- **CTA:** the pre-launch `.store-soon` line is a status label on purpose (never style it as a button). Replace it with an `<a>` using Apple's official Download on the App Store badge when the app is live.
- **Never add:** `<script>`, `<form>`, `<iframe>`, cookies, analytics or tracking pixels, Google Fonts or any external CDN, email-capture widgets, competitor brand names, or clinical words (the gate enforces this).
- **Mascot:** web copies of the gouache hedgehog 02 live in `assets/mascot/`, copied from `ios/LittleRhythmApp/Resources/Assets.xcassets/Mascot/` (`@3x`, 540 px). Always use a `<picture>` with a `prefers-color-scheme: dark` source and `alt=""` (the hedgehog is decorative).
