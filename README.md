# Mali Ritam / Little Rhythm (iOS v1.0)

Native, local-first, privacy-first iOS baby care and daily rhythm tracker built with Swift 6.0 and SwiftUI (`iOS 17.0+`, zero third-party SDKs, Apple `"Data Not Collected"` posture).

> **Product Owner Compass (Serbian):** Open [`ios/GLAVNI_KOMPAS.md`](ios/GLAVNI_KOMPAS.md) for current release status, active weekly priorities, and the 8-week launch plan.
> **AI Agent Governance:** Read [`AGENTS.md`](AGENTS.md), [`docs/PROJECT_STATE.md`](docs/PROJECT_STATE.md), and [`docs/HANDOFF.md`](docs/HANDOFF.md) before starting any session.

## Repository Layout

- `ios/` — Native iOS application (`LittleRhythmApp`), core package (`LittleRhythmCore`), Home/Lock Screen widgets (`LittleRhythmWidgets`), UI/accessibility tests (`LittleRhythmUITests`), and compliance/architecture docs.
- `docs/` — Living project state, cross-account coordination, founder decisions, design specs, plans, research, and tech debt (`PROJECT_STATE.md`, `HANDOFF.md`, `TASK_BOARD.md`, `FOUNDER_DECISIONS.md`, `AUDIT_BASELINE.md`, `TECH_DEBT.md`, `design/`, `plans/`, `research/`).
- `.agents/` — Scoped Antigravity rules (`.agents/rules/`), Agent Skills (`.agents/skills/`), and deterministic hooks (`.agents/hooks.json`).
- `scripts/` — Deterministic local guard hooks and verification scripts.
- `legacy-web/` — **Quarantined, frozen archive** of the earlier Next.js prototype (read-only reference; excluded from iOS development, AI indexing, and CI).

## Local macOS Prerequisites

- **Clone path:** Keep this repository outside iCloud-synced directories (use e.g. `~/Code/mali-ritam`, not iCloud-synced `~/Desktop` or `~/Documents`) to avoid `com.apple.FinderInfo` codesign failures.
- **Toolchain:** Xcode 26.6+ (iOS 26 SDK — mandatory for App Store uploads since April 28, 2026); verify compatibility with Xcode 27 / iOS 27 SDK ahead of Apple's April 2027 mandate.
- **Core verification (macOS):**
  - `swift test --package-path ios/LittleRhythmCore`
  - `swift run --package-path ios/LittleRhythmCore LittleRhythmCoreCLIHarness`
  - `ios/scripts/audit_copy_and_release.sh`
