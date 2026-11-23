---
trigger: glob
globs: "ios/**/*.swift, ios/project.yml, ios/**/Package.swift"
description: "Swift 6 strict concurrency, private SQLite / App Group anti-0xdead10cc safety, 3 a.m. SwiftUI accessibility, and file-size rules for iOS code."
---

# iOS & Swift 6 Architecture Rules

- **Swift 6 Concurrency:** All targets must compile cleanly under `SWIFT_STRICT_CONCURRENCY = complete`. Prefer immutable `Sendable` value types (`struct`, `enum`). Isolate UI state cleanly to `@MainActor`; never add `@unchecked Sendable` without a documented safety invariant and ADR reference in `ios/DECISIONS.md`.
- **Deterministic Time & Testing:** Never call `Date()` or `Date.now` directly inside domain or storage calculation logic. Inject `Clock` / `Calendar` dependencies so midnight rollovers, leap days, and DST transitions are deterministic and unit-testable.
- **File-Size & Hygiene Discipline:** Target `<= 300` lines soft / `<= 400` lines hard for all new or refactored Swift files (one primary type per file for domain models and feature views). Never introduce force unwraps (`!`), `try!`, `print()`, `debugPrint()`, `dump()`, or inline `// swiftlint:disable` directives.
- **SQLite Durability & Anti-0xdead10cc (`ADR-004`, `ADR-017`):**
  - Keep the authoritative SQLite database strictly inside private Application Support (`0o700`, `isExcludedFromBackup = true`, `FileProtectionType.complete`, WAL, `PRAGMA synchronous = FULL`, `PRAGMA foreign_keys = ON`).
  - **Never** move or share a live SQLite database inside an App Group container (prevents background `0xdead10cc` terminations).
  - Home Screen Widgets (`LittleRhythmWidgets`) must read ONLY the sanitized `< 4 KB` `WidgetProjection.json` (`FileProtectionType.completeUntilFirstUserAuthentication`, zero baby name, zero notes, zero `Nega i terapija`, purged on disable/erase).
  - All Lock Screen Live Activity write intents must enforce `.requiresAuthentication` so `FileProtectionType.complete` is never weakened.
- **3 a.m. SwiftUI, Accessibility & Live Activity Ergonomics:**
  - Keep primary logging rows `>= 52 pt` height and all other interactive targets `>= 44 × 44 pt`; always use native `Button` controls (never `.onTapGesture` on cards).
  - Support `200%+` Dynamic Type (`AX3`–`AX5` reflow with zero clipped text), Dark Interface contrast, `@Environment(\.accessibilityReduceMotion)`, and non-color visual cues alongside `Ritam` chart colors.
  - Render Live Activity timers using native `Text(timerInterval:)` (zero 1-second pushes), keep payloads `< 4 KB` and Lock Screen height `<= 160 pt`, and reconcile stale Live Activities at app launch.
- **Visual & Build Verification:** On macOS with Xcode MCP (`xcrun mcpbridge`) or Simulator available, build and inspect Dark Mode previews/screenshots for modified SwiftUI views before claiming UI work complete. On Linux environments, explicitly mark iOS Simulator/Xcode checks `BLOCKED (needs Mac/device)`.
