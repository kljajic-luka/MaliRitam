# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Site Guide:** [`site/README.md`](../site/README.md) | **Calm UX Audit:** [`docs/design/2026-11-28-calm-ux-audit-and-decisions.md`](design/2026-11-28-calm-ux-audit-and-decisions.md)

- **Handoff Timestamp (UTC):** `2026-11-28T18:30:00Z`
- **Outgoing Environment:** Claude Code cloud session · branch `claude/blissful-archimedes-re4y0q` · Linux devbox
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Apple Developer Enrollment & Build #1 Target:** unchanged (paid, waiting on Apple approval; contact Apple Developer Support around `4 Dec 2026` if still pending).

## Completed in Current Session

1. **Critical review of `maliritam.com` against the founder's landing-page playbook** (Chris Raroque video notes). Verdict: the section order was right, but the craft was not premium: homemade phone frames, unreadable full-screen shots, a hero clipped at the laptop fold, a disabled "button" as the main CTA, a feature row with a dimmed sheet and a Settings screen, a heavy black video block, the privacy claim repeated 3×, and no sign of the product's real difference (Ritam + `Nauka`).
2. **P0 landing fix (this branch, founder-approved plan):**
   - Hero: "Bebin ritam, jasan i u tri ujutru." / "Your baby's rhythm, clear even at 3 a.m." + one-line sub; one upright Night timer screenshot sized to always fit the first screen; text-left / phone-right from `880 px`.
   - Quiet `.store-soon` status label instead of the fake button; privacy promise once (`hero-meta`) + FAQ.
   - Three tinted, close-cropped feature cards: full-height feed sheet, Ritam Day clock, and a new `Nauka` Fenton card (copy verbatim from `ScienceCatalog.swift` + `L10n+CaptureAndCare.swift`).
   - Generator (`design/landing-media/`): iOS status bar + Dynamic Island, `750 × 1630` stills, Ritam center text no longer touches the ring, opaque Night tab bar, video re-rendered with a 03:17 welcome poster.
   - New FAQ "Da li je ovo medicinski savet?"; shorter `<title>`; AI deliberately **not** mentioned (v1.2 / `ADR-028` would contradict today's "no server" promise).
3. **Founder Decision #8 amended:** a zero-JS `mailto:` waitlist was chosen (separate PR, after a privacy-pack §1 line).

## Verification

- `./scripts/check.sh`: lint-copy, docs drift, hooks and `check-site` **PASS**. Swift format/lint/tests **BLOCKED (needs Mac/device)** (no Swift touched).
- Playwright renders at 390 px (iPhone 14) and 1366×768 / 1440×900, light + dark, SR + EN: hero phone fully above the fold, no horizontal scroll.

## Next (one goal per chat)

1. **Waitlist `mailto:` PR:** add a "kept until launch, then deleted" line to `ios/PRIVACY_AND_APP_STORE_PACK.md` §1 → mirror into `site/privacy/` → add a prefilled `mailto:support@maliritam.com?subject=…` link where `.store-soon` sits (allowed by `check-site.py` only for that exact address, so the gate must accept the `?subject=` form).
2. **P1 landing:** "Zdravo, ja sam Luka" maker section (founder writes 3–4 sentences, optional photo) + one calm sleeping-hedgehog spot.
3. Swap the rendered mock-ups for real `MotionTourUITests` captures once a macOS CI run is available.
