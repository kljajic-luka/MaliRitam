# Mali Ritam / Little Rhythm — Project Precedence & Overrides

> **Read this file FIRST before applying any rule from `swiftui-pro`.**
> Whenever an upstream rule in `references/*.md` conflicts with a rule below or with `AGENTS.md` / `.agents/rules/little-rhythm-ios-guardrails.md`, **Mali Ritam project rules win.**

- **Upstream Source:** `twostraws/SwiftUI-Agent-Skill` (`MIT License`, Copyright © 2026 Paul Hudson — preserved in `LICENSE`).
- **Pinned Upstream Commit:** `f2920b63995263f57b3e198674e89a602efba6d2` (upstream `2026-10-26`, vendored `2026-11-25`).

## 1. Platform, SDK & Swift Language Floor

- **Deployment Target:** Strictly **`iOS 17.0+`** — NEVER raise the deployment target for visual polish or newer SwiftUI modifiers.
- **Language & Toolchain Baseline:** **`Swift 6.0`** (`SWIFT_STRICT_CONCURRENCY = complete`) and **`Xcode 26.6`** (`macos-26` CI). Linux devbox verification runs Swift `6.3.2` (`./scripts/check.sh`).
- **Ignore Upstream iOS 27 / Xcode 27 Defaults for Production Code:**
  - Do **not** require or introduce Xcode 27-only syntax/APIs (`@ContentBuilder`, `ForEach` inside `toolbar()`, `ToolbarItem.hidden(_:)`).
  - Do **not** introduce iOS 26/27-only APIs (`ToolbarOverflowMenu`, `reorderable()`, `ConcentricRectangle()`, `WebView`, `.tabBarMinimizeBehavior`, ungated `ForEach(items.enumerated())`) unless explicitly requested and wrapped in `#available(iOS 26, *)` / `#available(iOS 27, *)` with an iOS 17 fallback.
  - Keep **iPhone Duo / resizability** best practices (`ViewThatFits`, no `UIScreen.main`, flexible frames, no regular-size-class feature gating) active for forward readiness (April 2027 compliance).

## 2. Calm Premium Design System (`ADR-024`, `03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md`)

- **Source of Truth:** Follow `ios/DECISIONS.md` (`ADR-024`) and `.agents/skills/premium-ui/SKILL.md` alongside this file.
- **Palette & Contrast:** Always use semantic tokens from `ios/LittleRhythmApp/Design/NurseryTheme.swift` (`NurseryPalette.day` warm linen `#F7F4EF`, `NurseryPalette.night` Night v3 warm deep ink `#101413`, botanical accent `#216052` / `#98D1BA`, plus soft category tints `tintFeed` / `tintDiaper` / `tintSleep` and `*Ink` on icon chips, quick-capture tiles, `Zapisi` icons, and `Ritam`). Every foreground/background pair must keep `>= 4.5:1` text (including `primaryText` on tints) and `>= 3.0:1` UI/icon/chart contrast (verified by `python3 scripts/lint-copy.py`).
- **Typography, Shape & Targets:** Titles and all numbers use `.fontDesign(.rounded)` (SF Pro Rounded) with `.monospacedDigit()` on numbers; body/labels stay default SF Pro; Dynamic Type only; max `2` weights besides `1` hero number; no ALL CAPS. Use `NotebookSpacing` (`4 / 8 / 12 / 16 / 20 / 24 / 32 pt`) and two radii only (`20 pt` containers / `12 pt` controls; chips = `.capsule`). Primary logging rows (`Hranjenje`, `Pelena`, `Spavanje`, primary sheet CTAs) MUST be **`>= 52 pt`** tall; all other interactive controls MUST be **`>= 44 × 44 pt`**.
- **Composition & Mascot:** Single column (`20 pt` inset), shared surface + `1 pt` hairline dividers (max `1` elevated shadowed element and `1` dominant element per screen). Keep the native iOS 26 Liquid Glass tab bar with outline -> `.fill` SF Symbols. Use our animated gouache hedgehog mascot (`design/mascot/README.md`) on empty, loading/waiting, onboarding, backup/export progress, `Ritam` sparse, `Nauka` empty, and Home's empty/first-day states (always `.accessibilityHidden(true)`, static under Reduce Motion, Apple-native SwiftUI animation only); keep the mascot off Home's main logging surface once entries exist, and out of Widgets/Live Activities/exports/`Dnevna razglednica` in this redesign.
- **Strictly Forbidden UI Patterns:** No purple/indigo/pastel gradients, gradient text, custom glassmorphism behind text, floating blobs, hero greeting banners, confetti, glowing progress rings, streaks, daily targets, grading badges, emoji icons, or gendered pink/blue themes.

## 3. Calm Premium Motion, Haptics & 3 a.m. Safety (`ADR-024`)

- Use ONLY the 9 numeric `ADR-024` motion tokens (`press`, `select`, `tab`, `appear`, `celebrate`, `number`, `draw`, `idle`, `timerActive`) with iOS 17+ native SwiftUI APIs (`spring(duration:bounce:)`, `keyframeAnimator`, `phaseAnimator`, `.contentTransition(.numericText())`, `.contentTransition(.symbolEffect(.replace))`, `.symbolEffect(.bounce, value:)`):
  - Global caps: `bounce <= 0.35`; zero luminance flashing (`> 3x/s`); zero repeating period `< 2.0 s`; max `1` continuously animated element on screen; explicit `.animation(_:value:)` only (never bare `.animation(_:)`).
  - Never block or delay the 2-tap save path; apply Night Calm (`21:00–07:00` local) damping (`bounce × 0.5`, mascot `idle` disabled except blink, `appear` stagger off).
- Always respect `@Environment(\.accessibilityReduceMotion)` using each token's exact `ADR-024` fallback (crossfade/opacity/static).
- Gate every haptic (`NurseryHaptics` and `.sensoryFeedback`) through one wrapper bound to the `"Taktilni odziv"` Settings toggle; fire save haptics only after durable SQLite commit; zero UI sounds in v1.
- Never chatter VoiceOver on 1-second timer ticks; emit a single calm announcement only after durable SQLite commit.

## 4. Bilingual `L10n` & Pediatric Trust Copy Contract

- Preserve the project's typed `L10n` + `Localizable.xcstrings` workflow with strict **`sr-Latn` (Ekavica) + `en`** parity.
- Do **not** rewrite existing `L10n` call sites to raw `String(localized:)` or generated symbol keys unless explicitly requested.
- Enforce zero gendered baby copy, zero clinical/diagnosis/dosing verdicts, and `"Dnevna nega"` / `"Lična beleška"` terminology (`python3 scripts/lint-copy.py`).

## 5. Privacy, Storage, File Budgets & Hardware Reality

- **Zero Third-Party SDKs:** Apple frameworks only.
- **Zero-PII & Zero-Crash Hygiene:** `0` force unwraps (`!`/`try!`), `0` `print`/`debugPrint`/`dump`, `0` `// swiftlint:disable`, and explicit `privacy: .private` on dynamic `os.Logger` values. Do **not** recommend `fatalError()` in recoverable UI/storage flows — show calm recoverable error UI instead.
- **Storage Isolation:** Never store baby events, timestamps, notes, or `Dnevna nega` items in `@AppStorage` or App Group SQLite (`ADR-004`, `ADR-017`). Home Widgets (`LittleRhythmWidgets`) link ONLY `RhythmSharedBridge`.
- **File Budgets:** Keep new or refactored Swift files **`<= 300` lines soft / `<= 400` lines hard** (`audit-module`), extracting cohesive subviews rather than bloating `body` or forcing 1-tiny-enum-per-file churn on unrelated code.
- **Hardware Mode (`iPad + iPhone Only`):** In Linux devboxes, never assume Xcode MCP / `RenderPreview` is available; verify Swift syntax and checks via `./scripts/check.sh` and label Xcode/Simulator checks `BLOCKED (no Mac — iPad/iPhone only)`.
