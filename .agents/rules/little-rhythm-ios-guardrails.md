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

## 2. Calm Premium & Tactile Canvas Craft Checklist (`ADR-024` + `ADR-025`)
- **Visual Direction (Source of truth: `ios/DECISIONS.md` `ADR-025` & `ADR-024`, `docs/design/TACTILE_CRAFT_V4_ROADMAP.md`, `.agents/skills/premium-ui/SKILL.md`):** Calm Premium + Tactile Canvas v4 — softened Pastel day (`ADR-031`: `#FFF7EE`, ink `#2D2433`, secondary `#5E5168`, accent `#5A3D6B`; `#216052` retired) and Night v3 (`#101413`, surface `#161B1A`, text `#E4E6E1`, secondary `#A3AEA7`, dusty accents `#BDB3DA` / `#E5C3A6` / `#A9C2AE`), plus WCAG-verified soft category tints (`tintFeed`, `tintDiaper`, `tintSleep`, `tintDelight` + `*Ink`) allowed on icon chips, tactile quick-capture pads, `Zapisi` row icons, and `Ritam` (never full-screen backgrounds or gradients; subtle `0.5 pt` Night top-edge specular rim `Color.white.opacity(0.08)` allowed on primary bedside instrument pads only).
- **Composition, Canvas & Shape:** Single column, `20 pt` horizontal inset, `4/8/12/16/20/24/32 pt` spacing scale, concentric radii (`20 pt` containers / `12–16 pt` nested controls; chips & floating Undo pill = `.capsule`; inner < outer). Avoid "card soup": on `Početna`, unbox passive `"Danas"` (`3:1` `.largeTitle` SF Pro Rounded Bold hero readout below quiet label) and `"Poslednji zapisi"` directly onto the raw canvas separated by `24–32 pt` whitespace and quiet `0.5 pt` (`1 / displayScale`) hairline dividers, reserving elevated tonal surfaces for interactive instruments (prominent `Hranjenje` pad + 2-up `Pelena` | `Spavanje` `68–72 pt` deck with `AX5` vertical reflow). Liquid Glass (`.glassEffect`) is strictly restricted to the native iOS 26 tab bar and `#available(iOS 26, *)` `.glassEffect(.regular, in: .capsule)` on the root floating thumb-zone `UndoToastHost` (never on scrolling content cards/rows). Keep Home's active logging surface free of mascot/illustrations once entries exist; render the animated gouache hedgehog (`design/mascot/README.md`) on empty, loading/waiting, onboarding, backup/export progress, `Ritam` sparse, `Nauka` empty, and Home's empty/first-day states (always `.accessibilityHidden(true)`, static under Reduce Motion, excluded from Widgets/Live Activities/exports/`Dnevna razglednica`).
- **Motion, Haptics, Timers & Sound (`ADR-025`):** Enforce Kowalski's Frequency Gate via `MotionResolver` (`press` `80 ms` `.easeOut` `0.97`, zero-bounce `.snappy` `0.22 s` `select` & `0.28 s` `number`, asymmetric floating Undo capsule `0.35 s, bounce 0.16` enter / `180 ms` exit, `bounce <= 0.35`, zero flashing `> 3x/s`, zero repeating period `< 2 s`, max `1` continuous animation on screen, explicit `.animation(_:value:)`). Modal capture saves commit at `0 ms` and invoke `dismiss()` immediately (`0 ms` hold). Isolate `1.0 s` `TimelineView` ticks inside leaf `LiveElapsedText` views (`HomeView` outer `ScrollView` never ticks at `1.0 s`). Configure `CHHapticEngine.playsHapticsOnly = true` before `start()`, pre-warm on foreground, gate all 6 sculpted envelopes & `.sensoryFeedback` through `"Taktilni odziv"`, clamp Night Calm (`21:00–07:00`) `sharpness <= 0.20–0.28` + `intensity * 0.60` (silencing press-in ticks overnight), and keep zero UI sounds in v1.
- **R1 — Live-digit width safety (`2026-11-28`):**
  - Live timer digits always get their own line, or a guaranteed full width (`.lineLimit(1)`, `.fixedSize()`, `.layoutPriority(1)`). They never share a row with variable-width text or controls.
  - 1 Hz timers never use `.numericText()` or a per-tick animation; use `.contentTransition(.identity)`.
  - `.numericText()` stays only for counters that change because something was saved.
- **R2 — One "in progress" signal (`2026-11-28`):**
  - While a timer runs, the live row is the only place that says so.
  - Other surfaces hide their duplicate. For example, the Danas sleep line hides, and the "Poslednji podoj · pre X" hero hides while nursing runs.
- **Ergonomics & Accessibility:**
  - `Početna` -> Feed or Diaper save in `<= 2` deliberate taps (`0 ms` post-commit dismiss + floating bottom Undo capsule with `>= 56 × 44 pt` `"Poništi"`/`"Undo"` target, upward rubber-band, and `>= 24 pt` / `> 110 pt/s` downward flick dismiss).
  - Primary logging pads/rows `>= 52 pt` height (`68–72 pt` on Home bedside pads); all other interactive targets `>= 44 × 44 pt`.
  - Dynamic Type text styles only (zero fixed pixel font sizes): SF Pro Rounded (`.fontDesign(.rounded)`) for titles and all numbers, default SF Pro for body/labels, `.monospacedDigit()` on all times/timers/numbers, max `2` weights per screen besides `1` hero number, zero ALL CAPS, clean `HStack` -> `VStack` / `ViewThatFits` reflow at `dynamicTypeSize.isAccessibilitySize` (`AX5`), Serbian diacritics `č ć š ž đ`.
  - Contrast `>= 4.5:1` for text (including `primaryText` on category tints) and `>= 3.0:1` for large text, icons (`tint*Ink`), borders, and chart marks in Light, Dark, and Increase Contrast.
  - Respect `@Environment(\.accessibilityReduceMotion)` (`160 ms` `.opacity` crossfades + static semantic active-timer badge + sculpted save haptics intact). Emit `+150 ms` `.high` priority `AccessibilityNotification.Announcement` after durable SQLite commit + Home `.accessibilityAction` Undo rotor. Never chatter VoiceOver on 1-second timer ticks. Never hide edit/delete solely behind swipe or long-press.
- **SwiftUI Review Hygiene (SwiftUI Pro / Apple HIG / `premium-ui`):**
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
- Home Screen Widgets read ONLY a sanitized opt-in `WidgetProjection.json` (latest times, running-sleep start, today's counts; `ADR-036`) in the App Group (zero baby name, zero notes, zero care items), wiped immediately when disabled or erased.
- Lock Screen Live Activities display neutral timer text only (`Spavanje · od HH:mm` / `Dojenje · Leva`) and enforce `.requiresAuthentication` on all write intents.
- `os.Logger` must NEVER log user data, timestamps, notes, or nicknames (`.private` or omitted).

## 5. Ethical Monetization & Release 1.0 Boundaries
- Release 1.0 ships 100% free with zero StoreKit paywall UI and zero unused IAP/CloudKit entitlements (only the `EntitlementProviding` free-core stub, `NaraHuckleberryCSVImporter`, and external 2-question OS poll link).
- NEVER paywall core logging, editing, dark mode, 7-day Rhythm, safe-sleep/red-flag science, or CSV/JSON owner exports.
- When Release 1.1 (`Mali Ritam Pro`) is implemented later, use 100% native on-device StoreKit 2 (no RevenueCat SDK), enable `isFamilyShareable = true`, enforce a strict **21:00–07:00 nighttime silence window** (zero upgrade hints), and never link iCloud/CloudKit for infant/therapy data without written Apple 5.1.3(ii) clarification.
