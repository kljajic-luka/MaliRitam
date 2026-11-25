---
trigger: glob
globs: "ios/**"
description: UX, clinical safety, privacy, and Swift 6 architecture guardrails for Mali Ritam / Little Rhythm iOS.
---

# Mali Ritam / Little Rhythm — iOS Always-On Engineering & UX Guardrails

Canonical Blueprint: `ios/docs/README.md` (`01` through `07`). Any change under `ios/` must obey every rule below without exception.

## 0. Communication With the Product Owner (Always On)
- Match whichever language the Product Owner writes in (English or Serbian `sr-Latn`, Ekavica), keeping explanations clear, practical, and jargon-light (framed around real parent/caregiver impact at 3 a.m. and clear engineering trade-offs). App UI/copy always remains strictly bilingual `sr-Latn` (Ekavica) + `en`.
- Whenever stopping at a milestone, decision point, or end of task, ALWAYS present interactive next-step questions with at least one `(Recommended)` option.

## 1. Platform, Toolchain & Isolation Floor
- **Deployment Target:** Keep `iOS 17.0+` and `Swift 6.0` (`SWIFT_STRICT_CONCURRENCY = complete`). Never raise the minimum OS target for decorative visual effects.
- **Zero Third-Party Dependencies (Release 1):** Use Apple frameworks only (`SwiftUI`, `Canvas`, `Charts`, `SQLite3`, `CryptoKit`, `ActivityKit`, `WidgetKit`, `AppIntents`, `CoreHaptics`, `MetricKit`, `OSLog`). Never add analytics, crash-reporting, or ad SDKs.
- **Workspace Isolation:** Never read, index, or modify quarantined legacy Next.js files under `legacy-web/`, never read or print `.env*`, signing keys (`*.p8`, `*.p12`, `*.mobileprovision`), or `Local.xcconfig`, and never ship `SyntheticFixtures` or test launch flags in `Release` builds.
- **No External Actions:** Never deploy, enroll in paid services, upload to TestFlight, submit to App Store Connect, or touch real family data.

## 2. Quiet Bedside Notebook UI & SwiftUI Craft Checklist
- **Visual Direction:** Quiet bedside notebook for tired adults at 3 a.m. — warm paper day (`#F7F4EF`, ink `#212B2A`, secondary `#3B4D49`, accent `#216052`) and deep ink night (`#121817`, text `#E6EEE9`, secondary `#A1B3AA`, accent `#9FD9C2`). Disciplined chart colors (`chartDaySleep`, `chartNightSleep`, `chartFeedMarker`) live inside `Ritam` charts only.
- **Composition:** Single column, `20 pt` horizontal inset, `4/8/12/16/20/24/32 pt` spacing scale. Prefer one shared surface + `1 pt` hairline dividers over card-per-row walls. Never add hero banners, greetings, glowing progress rings, confetti, gradients, custom glassmorphism, or decorative illustrations to Home.
- **Ergonomics & Accessibility:**
  - `Početna` -> Feed or Diaper save in `<= 2` deliberate taps.
  - Primary logging rows `>= 52 pt` height; all other interactive targets `>= 44 × 44 pt`.
  - Native Dynamic Type text styles only (zero fixed pixel font sizes), `.monospacedDigit()` on all times/timers/numbers, clean `HStack` -> `VStack` reflow at `dynamicTypeSize.isAccessibilitySize` (`AX5`), Serbian diacritics `č ć š ž đ`.
  - Contrast `>= 4.5:1` for text and `>= 3.0:1` for large text, icons, borders, and chart marks in Light, Dark, and Increase Contrast.
  - Respect `@Environment(\.accessibilityReduceMotion)`. Confirm only after durable SQLite commit (`Sačuvano` + `Poništi` Undo banner + single VoiceOver announcement). Never chatter VoiceOver on 1-second timer ticks. Never hide edit/delete solely behind swipe or long-press.
- **SwiftUI Review Hygiene (SwiftUI Pro / Apple HIG principles):**
  - Keep state ownership clean (`@Observable` on `@MainActor`, `@Bindable` for bindings, value-type `Sendable` snapshots from actors).
  - Avoid heavy work in `body`; precompute snapshots/chart series in `LittleRhythmCore`.
  - Use explicit `id` identity, native navigation/sheets/pickers, and verify `performAccessibilityAudit()` on every screen.

## 3. Pediatric Trust & Gender-Neutral Bilingual Copy Contract
- **3-Layer Split:** Keep **Layer 1 (Factual Recorded Observations)** strictly separate from **Layer 2 (General Peer-Reviewed Developmental Science in `Nauka`)**. Never emit **Layer 3 (Clinical Advice / Diagnosis / Dosing)**.
- **Sparse-First Honesty:** Missing days show `"—"` or neutral empty text (`Još nema zapisa`). Never display fake `0` counts, target bands, goal lines, streaks, or guilt copy.
- **Strictly Forbidden Copy:**
  - Gendered baby forms (`dečak`, `devojčica`, `spavao`, `spavala`, `jeo`, `jela`, `utonuo`, `njegov mozak`, `za našeg dečaka`).
  - Clinical/adequacy verdicts (`hidratacija potvrđena`, `siguran dokaz`, `dovoljno mleka`, `dovoljno sna`, `sve je u redu`, `odlično napreduje`, `zdrav ritam`, `prozor budnosti`, `preporučena strana`, `cilj`, `doza`, `dijagnoza`, `trening sna`).
  - Third-party documentary branding (`Netflix`, `dokumentarac „Babies”`). Cite peer-reviewed researchers, universities, AAP, and Halo Beba / UNICEF Serbia directly.
- **Full Bilingual Parity:** Every user-facing string (including `Nauka` articles, decoder, errors, and exports) must ship in both `sr-Latn` (Ekavica) and `en`.

## 4. Privacy & Persistence Invariants
- Keep primary SQLite DB in private App Support (`0o700`, WAL, `synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Never relax primary DB protection.
- `Nega i terapija` is strictly private & local — exclude from `Za smenu`, `Dnevna razglednica`, Home Widgets, and Live Activities.
- Home Screen Widgets read ONLY a sanitized opt-in 3-timestamp `WidgetProjection.json` in the App Group (zero baby name, zero notes, zero care items), wiped immediately when disabled or erased.
- Lock Screen Live Activities display neutral timer text only (`Spavanje · od HH:mm` / `Dojenje · Leva`) and enforce `.requiresAuthentication` on all write intents.
- `os.Logger` must NEVER log user data, timestamps, notes, or nicknames (`.private` or omitted).

## 5. Ethical Monetization & Release 1.0 Boundaries
- Release 1.0 ships 100% free with zero StoreKit paywall UI and zero unused IAP/CloudKit entitlements (only the `EntitlementProviding` free-core stub, `NaraHuckleberryCSVImporter`, and external 2-question OS poll link).
- NEVER paywall core logging, editing, dark mode, 7-day Rhythm, safe-sleep/red-flag science, or CSV/JSON owner exports.
- When Release 1.1 (`Mali Ritam Pro`) is implemented later, use 100% native on-device StoreKit 2 (no RevenueCat SDK), enable `isFamilyShareable = true`, enforce a strict **21:00–07:00 nighttime silence window** (zero upgrade hints), and never link iCloud/CloudKit for infant/therapy data without written Apple 5.1.3(ii) clarification.
