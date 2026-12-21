# Pilot-Readiness Gate — Build #1 (`v1.0.0-beta.1`) → Wave 1 (`5` Moms)

> **Session:** S8 of [`../plans/2026-11-29-five-of-five-roadmap.md`](../plans/2026-11-29-five-of-five-roadmap.md) · **Candidate baseline:** `main` [`8b3b4cf`](https://github.com/kljajic-luka/MaliRitam/commit/8b3b4cf) + Build #1 release-gate & changelog alignment (`MARKETING_VERSION: 1.0.0`, `SQLite v3` zero DDL, `ITSAppUsesNonExemptEncryption = NO`, Apple `"Data Not Collected"`)
> **Companion docs:** [`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) (≤ 15 min data-safety round-trip) · [R10 Founder iPhone Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) (≤ 20 min feel/haptics/widgets/a11y) · [`PILOT_KIT.md`](PILOT_KIT.md) (Wave 1/2 assistant playbook) · [`../../ios/QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) (Mac-free iPad setup)

## Verdict

- **Code & Automated Gates:** **READY for `v1.0.0-beta.1` → TestFlight Build #1.** Pre-pilot sessions (`S1`–`S7`, `R0`–`R10` + `R8b`), Audit v2/v3 polish (`#132`/`#133`/`#138`), Night Polish + Xcode 27.2/iOS 27 Live Activities (`#139`/`#140`), `ADR-039` backup-flag clearing (`#142`), UX Appeal (`#143`–`#148`, `#159`), Living Hedgehog M4 art (`#156`) + `FD #29` stage 1 (`#158`), and all `FD #27` / `ADR-040` Zajedno + Weekly Change Card PRs (`#151`–`#154`, `#161`) are merged on `main`. On `main` (`8b3b4cf`) + this Mac Bash 3.2 `scripts/check.sh` fix, local macOS (`Xcode 27.2`) `./scripts/check.sh`, `LittleRhythmCore` (`swift test --parallel`), and `./ios/scripts/audit_copy_and_release.sh` (incl. Release Simulator `ZERO_LEAKS` isolation) pass cleanly.
- **Wave 1 (`5` Moms) Gate:** **`BLOCKED` on external / physical-device gates only** (Apple Developer approval + 7 GitHub Secrets → TestFlight Build #1 upload → Founder physical-iPhone verification → live `maliritam.com` / `support@maliritam.com` confirmation). Zero code blockers remain.

---

## 1. Pre-Pilot Roadmap (`S1`–`S7`) Traceability

| Session | Goal | PR & Merge SHA | Automated Status | Remaining `BLOCKED` / Human Follow-Up |
|---|---|---|---|---|
| **S1** | Governance & decisions (`ADR-032`, `FD #20`, D3/D5 notes, D4 data-safety checklist, drift guards, Claude/Git hooks) | [#82](https://github.com/kljajic-luka/MaliRitam/pull/82) (`4df1c73`) | **PASS** (`check-docs-drift.py`, `test-hooks.py`) | None |
| **S2** | Automatic Codemagic required PR check (`Mali Ritam — iOS PR Check`, Xcode `26.6`, `Protect main` ruleset `27902161`) | [#90](https://github.com/kljajic-luka/MaliRitam/pull/90) (`3ecec12`) | **PASS** (verified green on `#90`, red on throwaway `#91`; live on every Swift PR) | None (P1 `cm_pr_failure_comment.sh` pre-step false-pass fixed with positive `PASSED` marker + regression tests in `scripts/ci/test-release-tools.py`) |
| **S3** | No silent in-memory fallback (`StorageUnavailableView`, disk-connected write gates, honest `"unknown"` schema version) | [#93](https://github.com/kljajic-luka/MaliRitam/pull/93) (`35ff889`) | **PASS** (D4 independent review `APPROVE`, Core tests + Codemagic green) | None |
| **S4** | Primary SQLite device/iCloud backup inclusion (`ADR-032`), auxiliary exclusions, `ADR-021` restore timer safety, privacy/site sync | [#103](https://github.com/kljajic-luka/MaliRitam/pull/103) (`9931467`) | **PASS** (D4 independent review + per-file backup flag & restore tests + `check-site.py`) | **`BLOCKED (needs TestFlight on iPhone)`:** physical encrypted `.mrbak` export → erase → restore round-trip ([`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) Steps 3–5) |
| **S5** | Calm daytime-only backup reminder (`09:00..<20:00`, never nights/active timers), welcome backup line & Guideline 5.1.1 copy parity | [#121](https://github.com/kljajic-luka/MaliRitam/pull/121) (`b493715`) | **PASS** (`BackupReminderEligibility` tests, AX5 UI test, `lint-copy.py`, Codemagic green) | **`BLOCKED (requires human sign-off)`:** human `sr-Latn` proofreader pass on S5 backup copy (before public launch) |
| **S6** | Zero-PII pilot diagnostics (private backup-excluded MetricKit archive `10 files / 2 MB`, 24h `OSLogStore` excerpt, core logging, opt-in preview/share) | [#124](https://github.com/kljajic-luka/MaliRitam/pull/124) (`7dce47a`) | **PASS** (D4 independent review, archive rotation/redaction tests, `privacy: .public` lint guard, Codemagic green) | **`BLOCKED (needs TestFlight on iPhone)`:** preview & share sheet check ([`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) Step 6); human `sr-Latn` proofreader pass |
| **S7** | Release traceability (`v*` tag support + automatic `build/<N>` tag on `BUILT_SHA`), `App Manager` API key (`ADR-022` D5), `release.sh --cut-changelog`, stale `preview-*` cleanup | [#126](https://github.com/kljajic-luka/MaliRitam/pull/126) (`df726a5`) | **PASS** (`test-release-tools.py`, GitHub Tier 1–2 + Codemagic green) | **`BLOCKED (waiting on Apple Developer approval)`:** create `App Manager` API key & configure 7 GitHub Secrets ([`QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) §1.3–§1.4) |

---

## 2. Build #1 Premium Redesign (`R0`–`R10` + `R8b`, `ADR-034`, `ADR-036`) Traceability

| Session | Scope | PR & Merge SHA | Status |
|---|---|---|---|
| **R0** | `FD #22`, `ADR-034`, Build #1 redesign spec & session plan | [#94](https://github.com/kljajic-luka/MaliRitam/pull/94) (`a4f07a0`) | **PASS** |
| **R1** | Colour, depth, paper grain (`PaperGrain.metal`), Nauka New York serif, WCAG AA + sRGB Increase Contrast | [#95](https://github.com/kljajic-luka/MaliRitam/pull/95) (`a91caed`) | **PASS** |
| **R2** | Quiet & physical motion tokens + 6 sound-free `CoreHaptics` patterns + hedgehog tap purr | [#98](https://github.com/kljajic-luka/MaliRitam/pull/98) (`eb0afc5`) | **PASS** (nightstand feel → device) |
| **R3** | Sleep Live Activity 8-hour rule (`7 h 45 m` calm final card) + Lock Screen sleeping hedgehog | [#101](https://github.com/kljajic-luka/MaliRitam/pull/101) (`0a13373`) | **PASS** (9h overnight run → device) |
| **R4 / R4b** | Mascot art intake (`<= 10 MB` budget: `9.2 MB`), `AppIcon` Any/Dark/Tinted, V3 curl & V4 wake 12 fps HEIC clips | [#97](https://github.com/kljajic-luka/MaliRitam/pull/97) (`2055b52`), [#107](https://github.com/kljajic-luka/MaliRitam/pull/107) (`18b6645`) | **PASS** |
| **R5** | Home recomposition, header moon/sun override, morning bubble (`07:00..<11:00`), pinned 64 pt pads, floating tab bar | [#105](https://github.com/kljajic-luka/MaliRitam/pull/105) (`feaab36`) | **PASS** |
| **R6** | Hedgehog engine (`MascotDirector`, `MascotBellyBreath.metal`, blink, ear twitch, clip player, offscreen/RM pause) | [#110](https://github.com/kljajic-luka/MaliRitam/pull/110) (`8fe153b`) | **PASS** (Instruments RAM → `BLOCKED (no Mac)`) |
| **R7** | Ritam Concept C 24h ring, midnight-bridged `.tonight`, scrub + Audio Graph, 7-day strip, `keepsakeBloom` | [#113](https://github.com/kljajic-luka/MaliRitam/pull/113) (`78d8c9d`) | **PASS** |
| **R8 / R8b** | Widget restyle, Tinted silhouette, StandBy, plus `ADR-036` 1-tap widget logging & today counts (`60 s` repeat guard) | [#112](https://github.com/kljajic-luka/MaliRitam/pull/112) (`5e433f3`), [#117](https://github.com/kljajic-luka/MaliRitam/pull/117) (`bac173b`) | **PASS** (D4 approved; Tinted/StandBy/pad feel → device) |
| **R9** | Single-screen Welcome, Nauka reading, bilingual copy/plurals & AX5 accessibility sweep | [#115](https://github.com/kljajic-luka/MaliRitam/pull/115) (`85e8c01`) | **PASS** (proofreader sign-off pending) |
| **R10** | Spec §9 premium audit (`mean 4.67`, lowest row `4`), Night captions `>= 13 pt` (`.calmCaption` + lint), AX5 screenshots, founder checklist | [#128](https://github.com/kljajic-luka/MaliRitam/pull/128) (`c976d8b`) | **PASS** ([audit](../audits/2026-12-01-r10-premium-audit.md); rows 6/7/8/11 hold at 4 pending iPhone pass) |

---

## 2b. Post-S8 Build #1 Additions Merged Before `v1.0.0-beta.1`

| Wave | Scope | PR & Merge SHA | Status |
|---|---|---|---|
| **Audit v2 → v3 & Night stays Night** | Per-journey motion frame strips & `XCTMemoryMetric` `<= 12 MB` CI gate, `FD #23` Night-hours default, and 9 bundled polish fixes | [#132](https://github.com/kljajic-luka/MaliRitam/pull/132) (`de482cf`), [#133](https://github.com/kljajic-luka/MaliRitam/pull/133) (`f73be76`), [#138](https://github.com/kljajic-luka/MaliRitam/pull/138) (`4032e47`) | **PASS** |
| **Night Polish & Xcode 27.2 (`FD #25`, `ADR-037`/`038`)** | Still night clock hero, `NightSafeLink` dark cards, 1 haptic per action, iOS 27 compact Dynamic Island & StandBy Live Activities, `Xcode 27.2` CI pin | [#139](https://github.com/kljajic-luka/MaliRitam/pull/139) (`65992f6`), [#140](https://github.com/kljajic-luka/MaliRitam/pull/140) (`7234946`) | **PASS** (device look → iPhone) |
| **Backup Flag Recovery (`ADR-039`)** | Verified fail-open clearing of legacy backup-exclusion flags | [#142](https://github.com/kljajic-luka/MaliRitam/pull/142) (`f4d43b5`) | **PASS** |
| **UX Appeal & Streamlined Home/Feed (`FD #26`)** | Pro pillars, Zapisi tour/copy, capture/welcome improvements, visual postcards first, calm empty Home + shared header, refreshed `site/` captures, streamlined feed keyboard | [#143](https://github.com/kljajic-luka/MaliRitam/pull/143)–[#148](https://github.com/kljajic-luka/MaliRitam/pull/148), [#159](https://github.com/kljajic-luka/MaliRitam/pull/159) (`f108320`) | **PASS** |
| **Zajedno + Weekly Change Card (`FD #27`, `ADR-040`)** | `Poslednja: Leva` badge, weekly change card + `Ova nedelja`, dormant CloudKit `CKShare` sync core (`D4` reviewed, `Dnevna nega` isolated), sharing UI/hugs, widget freshness & quiet `.passive` alerts | [#151](https://github.com/kljajic-luka/MaliRitam/pull/151) (`869bfe3`), [#153](https://github.com/kljajic-luka/MaliRitam/pull/153) (`29b00e7`), [#154](https://github.com/kljajic-luka/MaliRitam/pull/154) (`3b9b68a`), [#152](https://github.com/kljajic-luka/MaliRitam/pull/152) (`869e165`), [#161](https://github.com/kljajic-luka/MaliRitam/pull/161) (`8b3b4cf`) | **PASS** (2-iPhone CloudKit & notifications → iPhone) |
| **Living Hedgehog Art M4 & Stage 1 (`FD #28` / `FD #29`)** | Art intake (`N1`–`N3`, `K2`, `K3`, widget stills) under `12 MB` budget + `FD #29` / Proposed `ADR-041` direction | [#156](https://github.com/kljajic-luka/MaliRitam/pull/156) (`d877a7b`), [#158](https://github.com/kljajic-luka/MaliRitam/pull/158) (`0c05df2`) | **PASS** |

---

## 3. Automated Verification Evidence (`main` `8b3b4cf` + Build #1 Release Alignment)

| Gate | Platform / Toolchain | Scope Verified | Evidence / Link | Result |
|---|---|---|---|---|
| **Local Unified Gate (`./scripts/check.sh`)** | macOS (`Xcode 27.2`, Bash `3.2.57`) | `lint-copy.py`, `check-docs-drift.py`, `test-hooks.py`, `test-release-tools.py` (incl. Bash 3.2 empty-array & `release.sh` check), `check-site.py`, `swift-format`, full 5-module `swift test` incl. `RhythmBackup` | Verified on `ci/fix-check-sh-beta1-changelog` from `8b3b4cf` (`2026-12-07`) | **PASS** (`swiftlint` not installed locally: `BLOCKED (needs Mac/device)` in `check.sh`; `ffmpeg` skipped) |
| **Release Simulator & Copy Audit (`./ios/scripts/audit_copy_and_release.sh`)** | macOS (`Xcode 27.2`, iOS 27 Simulator SDK) | `Localizable.xcstrings` bilingual parity + forbidden-copy scan, `plutil` manifests/plists, `LittleRhythmCoreCLIHarness`, Release Simulator build (`LittleRhythmApp` + `LittleRhythmWidgets`) & `ZERO_LEAKS` binary isolation | Run on `8b3b4cf` (`2026-12-07`) | **PASS** |
| **GitHub Tier 1–3 (`ios-ci.yml`) Baseline** | `ubuntu-slim` + `ubuntu-24.04-arm` + `xcode-27` (`Xcode 27.2`) | Tier 1 guardrails, Tier 2 Gitleaks + Linux Core tests, Tier 3 full 5-module `swift test`, XcodeGen 3-config isolation, unsigned `Debug` + `BetaSynthetic` builds, `audit_copy_and_release.sh` | Baseline `c976d8b` ([Run #46743075059](https://github.com/kljajic-luka/MaliRitam/actions/runs/46743075059)) + `FD #25`–`#27` Swift PR runs on `main` | **PASS** (`ios-pr-check` on Codemagic paused while `BILLING_NOT_ENABLED`) |
| **Codemagic `ios-screenshots` (Tier 4 Visual QA, A11y & Memory)** | `mac_mini_m2` (`Xcode 27.2`) | 9 recorded journeys (incl. AX5 Day/Night & `09-mascot-memory` `XCTMemoryMetric <= 12 MB`) + frame strips | [Audit v3](../audits/2026-12-02-premium-audit-v3.md); Walkthrough 2 passed on `#147` (`47346720246`) | **READY / OPTIONAL** (Codemagic billing off; local Simulator XCUITests run on Mac when Swift changes) |

---

## 4. Privacy & Support Inbox Alignment Audit (`FD #13` #5 · Scorecard Row 8)

| Surface | Checked Value | Status |
|---|---|---|
| `ios/LittleRhythmCore/Sources/RhythmContent/PublicSiteLinks.swift` | `support@maliritam.com`, `https://maliritam.com/{privacy,terms,feedback}` | **PASS** (`PublicSiteLinksTests`) |
| `ios/PRIVACY_AND_APP_STORE_PACK.md` §1 (`sr-Latn` + `en`) | `ADR-032` device-backup inclusion (`Data Not Collected`), auxiliary exclusions, `support@maliritam.com`, EU-adequate provider (`ZZPL` Art. 64), 90-day purge | **PASS** |
| `site/privacy/index.html` & `site/terms/index.html` | Word-for-word parity with `PRIVACY_AND_APP_STORE_PACK.md` §1; zero JS/cookies/trackers; strict `site/_headers` CSP | **PASS** (`scripts/check-site.py`) |
| `site/feedback/index.html` | Direct `mailto:support@maliritam.com`, zero-PII reminder, TestFlight screenshot privacy warning, 90-day retention note | **PASS** (`scripts/check-site.py`) |
| **Live Cloudflare custom domain (`maliritam.com`) & live EU inbox (`support@maliritam.com`)** | `maliritam.pages.dev` preview deploys are active on Cloudflare Pages; custom domain DNS + live EU-hosted email delivery/routing for `support@maliritam.com` cannot be verified from this VM | **`BLOCKED (requires founder Cloudflare / EU-mailbox check)`** — verify before Wave 1 invites / App Store submission (`site/README.md`) |

---

## 5. Open / `BLOCKED` Gates Before Pilot & Public Launch

| # | Gate | Status | Owner | Unblock Action |
|---|---|---|---|---|
| 1 | **Apple Developer Program enrollment** (`$99/yr`, Individual) | **`BLOCKED (waiting on Apple Developer approval)`** | 🧑 Founder | Paid (`< 7` days ago). Contact Apple Developer Support if still pending around **`4 Dec 2026`**. |
| 2 | **App Store Connect & 7 GitHub Secrets** (App Name, Bundle IDs, App Group, persistent `-legacy` `.p12`, 2 profiles, **`App Manager`** API key per `ADR-022` D5) | **`BLOCKED (waiting on #1)`** | 🧑 Founder (iPad Safari + `a-Shell`) | Follow [`ios/QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) §1.1–§1.4 (revoke any older `Admin` key if present). |
| 3 | **Tag `v1.0.0-beta.1` & Upload Build #1 to TestFlight** | **`BLOCKED (waiting on #1 & #2)`** | Agent, `ops` lane (tag) + 🧑 Founder / CI (upload) | `ios/CHANGELOG.md` is aligned for `## [1.0.0-beta.1] - 2026-12-07` and `./scripts/check.sh` + `./scripts/release.sh` pass on clean `main`. After secrets setup: run `./scripts/release.sh v1.0.0-beta.1 && git push origin v1.0.0-beta.1`, then run `.github/workflows/testflight-upload.yml` (`release_tag: v1.0.0-beta.1`). CI auto-tags `build/<N>` on the built SHA. |
| 4 | **Founder Physical-iPhone Verification (Build #1)** | **`BLOCKED (needs TestFlight on iPhone)`** | 🧑 Founder (iPhone) | Run [`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) (≤ 15 min: log → Lock Screen stop → `.mrbak` export → erase → restore → diagnostics) + [R10 Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) (≤ 20 min) + `3–5` nights (`QA_DEVICE_RUNBOOK.md` §6), plus two-iPhone `Zajedno` CloudKit sync & quiet alerts. |
| 5 | **Live `maliritam.com` domain & `support@maliritam.com` EU inbox** | **`BLOCKED (requires founder Cloudflare / EU-mailbox check)`** | 🧑 Founder (iPad Safari) | Confirm `https://maliritam.com/{privacy,terms,feedback}` resolve with HTTPS and send 1 test email to `support@maliritam.com` confirming EU-hosted inbox delivery. |
| 6 | **Human `sr-Latn` proofreader & Pediatrician `Nauka` skim** | **`BLOCKED (requires human sign-off)`** | Human reviewers | Proofread new `R9`/`S5`/`S6`/Audit-v3 (`#2`, `#5`), Night Polish (`FD #25`), UX Appeal, and `Zajedno` (`FD #27`) Serbian strings; complete pediatrician skim of `Nauka` (`CLINICAL_AND_COPY_REVIEW_PACK.md`) **before Wave 2**; collect all 3 formal sign-offs + ZZPL/GDPR check before Stage B public App Store release. |
| 7 | **Layered Icon Composer icon** *(rig RAM `<= 12 MB` covered by CI `09-mascot-memory`)* | **Mac unblocked (`2026-12-06`); post-pilot polish** | Agent, `ui` lane (local Mac) | Tracked in [`../TECH_DEBT.md`](../TECH_DEBT.md); non-blocking for Build #1 / Wave 1. |

---

## 6. Exact Build #1 Launch Sequence (Once Apple Approves)

1. **iPad Safari (`QA_DEVICE_RUNBOOK.md` §1):** Reserve `Mali Ritam` / `Little Rhythm`, create App Group `group.com.kljaja.littlerhythm` + explicit Bundle IDs (`com.kljaja.littlerhythm`, `com.kljaja.littlerhythm.widgets`), generate `-legacy` `.p12` + 2 profiles + **`App Manager`** key, and save all 7 GitHub Secrets.
2. **Tag `v1.0.0-beta.1` (agent or Founder):** On clean `main` (with `## [1.0.0-beta.1]` already cut in `ios/CHANGELOG.md`), run `./scripts/release.sh v1.0.0-beta.1` and `git push origin v1.0.0-beta.1`.
3. **Upload Build #1 (iPad Safari → GitHub Actions):** Run **`TestFlight Cloud Upload (Mac-Free iPad Pipeline)`** with `release_tag: v1.0.0-beta.1`. Confirm green workflow summary (`Version 1.0.0`, `Build <N>`, exact `SHA`, auto-pushed `build/<N>` tag).
4. **Founder iPhone Pass:** Install Build #1 via TestFlight → complete [`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) + [R10 Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) + `3–5` nights.
5. **Wave 1 (`5` Close Moms):** Create a **30-seat TestFlight Public Link** (`Non-Trader` EU DSA posture for closed TestFlight) and run [`PILOT_KIT.md`](PILOT_KIT.md).
