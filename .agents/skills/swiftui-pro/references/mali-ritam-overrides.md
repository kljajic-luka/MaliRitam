# Mali Ritam / Little Rhythm — Project Precedence & Overrides

> **Read this file FIRST before applying any rule from `swiftui-pro`.**
> Whenever an upstream rule in `references/*.md` conflicts with a rule below or with `AGENTS.md` / `.agents/rules/little-rhythm-ios-guardrails.md`, **Mali Ritam project rules win.**

- **Upstream Source:** `twostraws/SwiftUI-Agent-Skill` (`MIT License`, Copyright © 2026 Paul Hudson — preserved in `LICENSE`).
- **Pinned Upstream Commit:** `f2920b63995263f57b3e198674e89a602efba6d2` (upstream `2026-10-26`, vendored `2026-11-25`).

## 1. Platform, SDK & Swift Language Floor

- **Deployment Target:** Strictly **`iOS 17.0+`** — NEVER raise the deployment target for visual polish or newer SwiftUI modifiers.
- **Language & Toolchain Baseline:** **`Swift 6.0`** (`SWIFT_STRICT_CONCURRENCY = complete`) and **`Xcode 27.2`** (GitHub `xcode-27` image, `ADR-038`; iOS 27-only APIs need `#available(iOS 27.0, *)`). Linux devbox verification runs Swift `6.3.2` (`./scripts/check.sh`).
- **Ignore Upstream iOS 27 / Xcode 27 Defaults for Production Code:**
  - Do **not** require or introduce Xcode 27-only syntax/APIs (`@ContentBuilder`, `ForEach` inside `toolbar()`, `ToolbarItem.hidden(_:)`).
  - Do **not** introduce iOS 26/27-only APIs (`ToolbarOverflowMenu`, `reorderable()`, `ConcentricRectangle()`, `WebView`, `.tabBarMinimizeBehavior`, ungated `ForEach(items.enumerated())`) unless wrapped in `#available(iOS 26, *)` / `#available(iOS 27, *)` with a clean iOS 17 fallback (for example, `#available(iOS 26, *)` `.glassEffect(.regular, in: .capsule)` on the floating `UndoToastHost` falling back to `palette.elevatedSurface` `.capsule` on iOS 17–25, per `ADR-025`).
  - Keep **iPhone Duo / resizability** best practices (`ViewThatFits`, no `UIScreen.main`, flexible frames, no regular-size-class feature gating) active for forward readiness (April 2027 compliance).

## 2. Calm Premium & Tactile Canvas Design System (`ADR-025` & `ADR-024`)

- **Source of Truth:** Follow `ios/DECISIONS.md` (`ADR-025` superseding selected `ADR-024` clauses), `docs/design/TACTILE_CRAFT_V4_ROADMAP.md`, and `.agents/skills/premium-ui/SKILL.md` alongside this file.
- **Palette & Contrast:** Always use semantic tokens from `ios/LittleRhythmApp/Design/NurseryTheme.swift` (`NurseryPalette.day` softened Pastel cream `#FFF7EE` + plum `#5A3D6B`, `NurseryPalette.night` Night v3 `#101413` + dusty lavender `#BDB3DA` (`ADR-031`; `#216052` retired), plus soft category tints `tintFeed` / `tintDiaper` / `tintSleep` / `tintDelight` and `*Ink` on icon chips, bedside quick-capture pads, `Zapisi` icons, and `Ritam`). Every foreground/background pair must keep `>= 4.5:1` text (including `primaryText` on tints) and `>= 3.0:1` UI/icon/chart contrast (verified by `python3 scripts/lint-copy.py`).
- **Typography, Shape & Targets:** Titles and all numbers use `.fontDesign(.rounded)` (SF Pro Rounded) with `.monospacedDigit()` on numbers; body/labels stay default SF Pro; Dynamic Type only; `3:1` `.largeTitle` hero scale contrast on Home `"Danas"` elapsed time; max `2` weights besides `1` hero number; no ALL CAPS. Use `NotebookSpacing` (`4 / 8 / 12 / 16 / 20 / 24 / 32 pt`) and concentric radii (`20 pt` containers / `12–16 pt` nested controls; chips & floating Undo pill = `.capsule`). Primary logging controls (`Hranjenje`, `Pelena`, `Spavanje`, primary sheet CTAs) MUST be **`>= 52 pt`** tall (`68–72 pt` on Home's 3-pad bedside deck); all other interactive controls MUST be **`>= 44 × 44 pt`**.
- **Composition & Mascot:** Single column (`20 pt` inset). Avoid "card soup": on `Početna`, unbox passive `"Danas"` and `"Poslednji zapisi"` onto the raw canvas with `24–32 pt` rhythm and `0.5 pt` (`1 / displayScale`) hairlines, reserving elevated tonal surfaces for interactive instruments (prominent `Hranjenje` pad + 2-up `Pelena` | `Spavanje` deck with `0.5 pt` Night top specular rim). Keep Liquid Glass strictly limited to the native iOS 26 tab bar and `#available(iOS 26, *)` `.glassEffect(.regular, in: .capsule)` on the root `.overlay(alignment: .bottom).zIndex(999)` `UndoToastHost` (never `.safeAreaInset`, `.tabViewBottomAccessory`, or `UIWindow` hacks). Use our animated gouache hedgehog mascot (`design/mascot/README.md`) on empty, loading/waiting, onboarding, backup/export progress, `Ritam` sparse, `Nauka` empty, and Home's empty/first-day states (always `.accessibilityHidden(true)`, static under Reduce Motion, Apple-native SwiftUI animation only); keep the mascot off Home's main logging surface once entries exist, and out of Widgets/Live Activities/exports/`Dnevna razglednica`.
- **Strictly Forbidden UI Patterns:** No purple/indigo/pastel gradients, gradient text, Liquid Glass or custom blur on scrolling content cards, layout-shifting top Undo banners, `400 ms+` modal save holds, floating blobs, hero greeting banners, confetti, glowing progress rings, streaks, daily targets, grading badges, sentiment-gated review prompts, emoji icons, or gendered pink/blue themes.

## 3. Kowalski Motion, Sculpted Haptics, Leaf Timers & 3 a.m. Safety (`ADR-025`)

- Use `MotionResolver` v4 (`ADR-025`): `press` (`80 ms` `.easeOut`, `0.97` scale), zero-bounce `.snappy` `select` (`0.22 s`) & `number` (`0.28 s`, `.contentTransition(.numericText(countsDown:))`), asymmetric Undo pill (`0.35 s, bounce 0.16` enter / `180 ms` `.easeOut` exit), `.symbolEffect(.replace.downUp.byLayer)`, `bounce <= 0.35`, zero luminance flashing (`> 3x/s`), zero repeating period `< 2.0 s`, max `1` continuously animated element on screen, explicit `.animation(_:value:)` only (never bare `.animation(_:)`).
- Modal capture sheets commit to SQLite at `0 ms` and call `dismiss()` immediately (`0 ms` hold). Isolate `1.0 s` `TimelineView` ticks inside leaf `LiveElapsedText` views (`HomeView` outer `ScrollView` never ticks at `1.0 s`).
- Always respect `@Environment(\.accessibilityReduceMotion)` (`160 ms` `.opacity` crossfades + static semantic active-timer badge + sculpted save haptics intact).
- Configure `CHHapticEngine.playsHapticsOnly = true` before `start()`, pre-warm on foreground, gate all 6 sculpted envelopes & `.sensoryFeedback` through the `"Taktilni odziv"` Settings toggle, clamp Night Calm (`21:00–07:00`) `sharpness <= 0.20–0.28` + `intensity * 0.60` (silencing press-in ticks overnight), fire save haptics only after durable SQLite commit, and keep zero UI sounds in v1.
- Never chatter VoiceOver on 1-second timer ticks; emit `+150 ms` `.high` priority `AccessibilityNotification.Announcement` after durable SQLite commit + Home `.accessibilityAction` Undo rotor.

## 4. Bilingual `L10n` & Pediatric Trust Copy Contract

- Preserve the project's typed `L10n` + `Localizable.xcstrings` workflow with strict **`sr-Latn` (Ekavica) + `en`** parity.
- Do **not** rewrite existing `L10n` call sites to raw `String(localized:)` or generated symbol keys unless explicitly requested.
- Enforce zero gendered baby copy, zero clinical/diagnosis/dosing verdicts, and `"Dnevna nega"` / `"Lična beleška"` terminology (`python3 scripts/lint-copy.py`).

## 5. Privacy, Storage, File Budgets & Hardware Reality

- **Zero Third-Party SDKs:** Apple frameworks only.
- **Zero-PII & Zero-Crash Hygiene:** `0` force unwraps (`!`/`try!`), `0` `print`/`debugPrint`/`dump`, `0` `// swiftlint:disable`, and explicit `privacy: .private` on dynamic `os.Logger` values. Do **not** recommend `fatalError()` in recoverable UI/storage flows — show calm recoverable error UI instead.
- **Storage Isolation:** Never store baby events, timestamps, notes, or `Dnevna nega` items in `@AppStorage` or App Group SQLite (`ADR-004`, `ADR-017`). Home Widgets (`LittleRhythmWidgets`) link ONLY `RhythmSharedBridge`.
- **File Budgets:** Keep new or refactored Swift files **`<= 300` lines soft / `<= 400` lines hard** (`audit-module`), extracting cohesive subviews rather than bloating `body` or forcing 1-tiny-enum-per-file churn on unrelated code.
- **Hardware Mode (Mac available since `2026-12-06`):** On the Product Owner's Mac, build and check previews or Simulator runs yourself. In Linux devboxes, never assume Xcode MCP / `RenderPreview` is available; verify Swift syntax and checks via `./scripts/check.sh` and label Xcode/Simulator checks `BLOCKED (needs Mac/device)`.
