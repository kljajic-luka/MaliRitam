# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Craft v4 Roadmap:** [`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](design/TACTILE_CRAFT_V4_ROADMAP.md)

- **Handoff Timestamp (UTC):** `2026-11-26T18:20:00Z`
- **Outgoing Account / Environment:** `Account: B` · Branch `feat/craft-001-core-motion-toast-friction-review` · Linux Devbox (Antigravity)
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Prior Verified `main` Baseline:** `ADR-025` governance pack merged on `main` (following `#47` `0ed51ee` and `#48` `f8ae54d`)

## Completed in Current Session (`Account: B` — `CRAFT-001` Core v4 Motion, Toast, Friction & Review Engine)

1. **`MotionResolver` v4 Kowalski Tokens & Toast Physics ([`MotionResolver.swift`](../ios/LittleRhythmCore/Sources/RhythmDomain/MotionResolver.swift)):**
   - Updated `press` (`0.08 s` `.easeOut`, `scaleOnPress = 0.97`), zero-bounce `.snappy` `select` (`0.22 s, bounce: 0`) & `number` (`0.28 s, bounce: 0`), `appear` (`0.42 s, bounce: 0.18`), `celebrate` (`0.35 s, bounce: 0.22`), and standardized `Reduce Motion` crossfades to `0.16 s` (`160 ms`) while staying 100% source-compatible with all existing `LittleRhythmApp` callers.
   - Added `ToastMotionSpec` + `MotionResolver.resolveToast(...)` encoding `+110 ms` entry delay, asymmetric enter/exit/flick/snap-back curves, `24 pt` / `110 pt/s` dismiss thresholds, and upward rubber-banding (`c = 0.55, d = 60 pt`).
2. **Coalescing/Pauseable `UndoToastState`, Smart Bottle `mL`, Rolling 14-Day `UXFrictionTracker` & `ReviewPromptEligibility`:**
   - Added pure [`UndoToastState.swift`](../ios/LittleRhythmCore/Sources/RhythmDomain/UndoToastState.swift) (`4.5 s` default / `9.0 s` VoiceOver-or-AX, rapid-fire `coalescedCount` & `pulseRevision`, `pause(at:)` / `resume(at:)`, `< 8 s` rapid-undo check).
   - Extended backward-compatible `UserPreferences` ([`Models.swift`](../ios/LittleRhythmCore/Sources/RhythmDomain/Models.swift)) with `lastBottleVolumeMl` (clamped `10...350 mL`, default `90 mL`), rolling 14-day zero-PII [`UXFrictionTracker.swift`](../ios/LittleRhythmCore/Sources/RhythmDomain/UXFrictionTracker.swift) (wiped on `eraseAllData()`), and review cooldown metadata.
   - Extended [`AnonymousFeatureSummary.swift`](../ios/LittleRhythmCore/Sources/RhythmDomain/AnonymousFeatureSummary.swift) and [`FeedbackMessageBuilder.swift`](../ios/LittleRhythmCore/Sources/RhythmContent/FeedbackMessageBuilder.swift) with a concise bilingual zero-PII 14-day UX Health line, and added pure `ReviewPromptEligibility.isEligible(_:)` enforcing all `ADR-025` daytime/cadence/friction/release gates.
3. **`AppStore` State Cleanup ([`AppStore.swift`](../ios/LittleRhythmApp/State/AppStore.swift), [`AppStore+Feedback.swift`](../ios/LittleRhythmApp/State/AppStore+Feedback.swift)):**
   - Wired `undoToastState`, `pauseUndoTimer()`, `resumeUndoTimer()`, smart bottle `mL` persistence on bottle feed save, rapid-undo / immediate-edit / error friction tracking, and `shouldRequestAppStoreReview(at:)` / `recordAppStoreReviewPrompted(at:)`.
   - Fixed S14 item `#4`: aligned `startFeedTimer` to `playSleepStarted`, removed duplicate `playSoftTick` in `switchFeedTimerSide` & `togglePauseFeedTimer`, routed `performUndo()` through `playUndoRewindHaptic()` (zero `Design/` edits — `CRAFT-002` swaps that 1 line to `haptics.playUndoRewind(enabled:)`), and upgraded post-save VoiceOver announcements to `+150 ms` `.high` priority `AccessibilityNotification.Announcement`.
4. **Tests:** Updated [`MotionResolverTests.swift`](../ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/MotionResolverTests.swift) and added [`CraftCoreV4Tests.swift`](../ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/CraftCoreV4Tests.swift) (`+5` `@Test` cases -> `116/116` in `21` suites).

## Latest Verification Evidence

- **Local Linux `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` + `swiftc -parse -swift-version 6` on `AppStore*.swift`:** **PASS (exit `0`)** — `368/368` bilingual keys, `54/54` WCAG Day/Night contrast pairs, `check-docs-drift.py` clean, `62/62` hook & static-sensor tests, `check-site.py` clean, `swift-format` + `SwiftLint 0.65.1` (`0` violations across `8` changed/new Swift files), and **`116/116` `LittleRhythmCore` Swift Testing `@Test` cases in `21` suites**.
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Local Xcode `26.6` build, `RhythmBackup` (`CryptoKit`/`CommonCrypto`), `audit_copy_and_release.sh` Mach-O `ZERO_LEAKS` scan, and Simulator `XCUITest` / `performAccessibilityAudit()`.
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical CoreHaptics envelope feel, `21:00–07:00` wooden-nightstand acoustic silence, and VoiceOver `.high` priority timing on hardware.

## Single Recommended Next Mission

- **After `CRAFT-001` PR merges -> `Account: A` — Execute `CRAFT-002` (`feat/craft-002-sculpted-corehaptics`):** Implement audio-safe `playsHapticsOnly = true` 6-envelope `CoreHaptics` + `21:00–07:00` Nightstand frequency clamp in `NurseryHaptics.swift` / `HapticMap.swift`, wire `prewarm` on `scenePhase == .active` in `RootView.swift`, and switch the 1-line `AppStore.playUndoRewindHaptic()` call to `haptics.playUndoRewind(enabled: preferences.hapticsEnabled)` per [`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](design/TACTILE_CRAFT_V4_ROADMAP.md) §2.

## Do-Not-Touch / Warnings for Next Agent

- **1-Line Handoff Hook for `CRAFT-002`:** `AppStore.playUndoRewindHaptic()` in [`AppStore.swift`](../ios/LittleRhythmApp/State/AppStore.swift) currently delegates to `haptics.playSoftTick` so `main` stays 100% Xcode-compilable without touching `Design/` in `CRAFT-001`. Switch that 1 line to `haptics.playUndoRewind(enabled: preferences.hapticsEnabled)` once `playUndoRewind(enabled:)` lands in `NurseryHaptics.swift`.
- **Do NOT** read, index, or modify `legacy-web/`, ask the Product Owner to use a Mac, or repeat decided rows in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md).
