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

## 2. Quiet Bedside Notebook Design System (`03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md`)

- **Palette & Contrast:** Always use semantic tokens from `ios/LittleRhythmApp/Design/NurseryTheme.swift` (`NurseryPalette.day` warm linen `#F7F4EF`, `NurseryPalette.night` deep ink `#121817`, botanical accent `#216052` / `#9FD9C2`). Every foreground/background pair must keep `>= 4.5:1` text and `>= 3.0:1` UI/chart contrast (verified by `python3 scripts/lint-copy.py`).
- **Spacing & Targets:** Use `NotebookSpacing` (`4 / 8 / 12 / 16 / 20 / 24 / 32 pt`). Primary logging rows (`Hranjenje`, `Pelena`, `Spavanje`, primary sheet CTAs) MUST be **`>= 52 pt`** tall; all other interactive controls MUST be **`>= 44 × 44 pt`**.
- **Composition:** Single column (`20 pt` inset), shared surface + `1 pt` hairline dividers. Do **not** replace calm sparse-first empty states (`Još nema zapisa`, `"—"`) with noisy illustrations or generic badges; only use `ContentUnavailableView` where it fits the quiet bedside aesthetic without visual clutter.
- **Strictly Forbidden UI Patterns:** No purple/pastel gradients, custom glassmorphism behind text, floating blobs, hero greeting banners, confetti, glowing progress rings, streaks, grading badges, or gendered pink/blue ("girl/boy") themes.

## 3. Calm 3 a.m. Micro-Animations

- Prefer subtle, zero-SDK native SwiftUI motion that confirms an action without delaying rapid one-thumb taps:
  - `.contentTransition(.numericText())` paired with `.monospacedDigit()` for timers and counts.
  - Subtle iOS 17+ `.symbolEffect` only on deliberate save confirmations or active timer indicators.
  - Short, low-overshoot transitions (`<= 0.28s`) with explicit `.animation(..., value:)` (never bare `.animation(_:)`).
- Always respect `@Environment(\.accessibilityReduceMotion)` (disable decorative transitions/symbol effects when enabled).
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
