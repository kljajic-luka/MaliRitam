# Pilot-Readiness Gate — Build #1 (`v1.0.0-beta.1`) → Wave 1 (`5` Moms)

> **Session:** S8 of [`../plans/2026-11-29-five-of-five-roadmap.md`](../plans/2026-11-29-five-of-five-roadmap.md) · **Candidate code commit:** `main` [`c976d8b`](https://github.com/kljajic-luka/MaliRitam/commit/c976d8b9f67dc7d2195cf7e787eab64e35661a89) (`MARKETING_VERSION: 1.0.0`, `SQLite v3` zero DDL, `ITSAppUsesNonExemptEncryption = NO`, Apple `"Data Not Collected"`)
> **Companion docs:** [`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) (≤ 15 min data-safety round-trip) · [R10 Founder iPhone Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) (≤ 20 min feel/haptics/widgets/a11y) · [`PILOT_KIT.md`](PILOT_KIT.md) (Wave 1/2 assistant playbook) · [`../../ios/QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) (Mac-free iPad setup)

## Verdict

- **Code & Automated Gates:** **READY for `v1.0.0-beta.1` → TestFlight Build #1.** All pre-pilot engineering and redesign sessions (`S1`–`S7` and `R0`–`R10` + `R8b`) are merged on `main`, Linux `./scripts/check.sh` passes, GitHub Actions Tier 1–3 (`macos-26`, Xcode `26.6`, incl. `RhythmBackup` & `ZERO_LEAKS` Release audit) passes on `main` `c976d8b`, and R10 passed the Spec §9 premium audit (`mean 4.67`, lowest row `4`).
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

## 3. Automated Verification Evidence (`main` `c976d8b`)

| Gate | Platform / Toolchain | Scope Verified | Evidence / Link | Result |
|---|---|---|---|---|
| **Local Unified Gate** | Linux Swift `6.3.2` (`./scripts/check.sh`) | `lint-copy.py` (bilingual parity, WCAG Day/Night pairs, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption=NO`, `privacy: .public` & Night caption guards), `check-docs-drift.py`, `test-hooks.py`, `check-site.py`, Linux `swift test` (4 modules) | Run on `main` `c976d8b` (`2026-12-01`) | **PASS** (`RhythmBackup`/`xcodebuild` verified in Tier 3 below) |
| **GitHub Tier 1–3 (`ios-ci.yml`)** | `ubuntu-slim` + `ubuntu-24.04-arm` + **`macos-26` (Xcode `26.6`)** | Tier 1 guardrails, Tier 2 Gitleaks + Linux Core tests, **Tier 3 full 5-module `swift test` incl. `RhythmBackup` (CryptoKit/CommonCrypto)**, XcodeGen 3-config isolation (`Debug`/`BetaSynthetic`/`Release`), unsigned `Debug` + `BetaSynthetic` Simulator builds, `audit_copy_and_release.sh` (`ZERO_LEAKS` in Release) | [GitHub Actions Run #46743075059](https://github.com/kljajic-luka/MaliRitam/actions/runs/46743075059) (`main` `c976d8b`, `2026-12-01` — Tier 1 `14s`, Tier 2 `1m56s`, Tier 3 `4m21s`) | **PASS** |
| **Codemagic `ios-pr-check`** | `mac_mini_m2` (Xcode `26.6`) | Required PR gate on PR `#128` final head `02242b9` (squash-merged verbatim as `main` `c976d8b`): Debug build, 5-module `swift test`, strict SwiftLint, `R9AccessibilityUITests` (Standard + AX5 sr Day / en Night), `audit_copy_and_release.sh` | [PR #128](https://github.com/kljajic-luka/MaliRitam/pull/128) (`02242b9` → `c976d8b`) | **PASS** |
| **Codemagic `ios-screenshots` (Tier 4 Visual QA & A11y)** | `mac_mini_m2` (Xcode `26.6`) | 8 recorded journeys (screenshot matrix, 4 motion tours, bedside flows, AX5 sr Day + en Night) with per-journey screen recordings + frame strips; compared beside B1 designs | Audit v2 builds `6b0fca42`, `6b0fd37b` + [Audit v2](../audits/2026-12-02-premium-audit-v2.md) + [Audit v2 Canvas](https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#artboard-AuditV2Backlog) | **PARTIAL / TRACKED** — matrix, Reduce Motion, Night 03:17 and the AX5 pair **PASS** in both runs; onboarding passes once and hits the known intermittent `Zapisi` tab audit flag once; `02-home-motion-tour` (Nauka audit right after the tab fade) and `06-bedside-flows` (stale Back tap) red, test-only, tracked as Audit v2 PR #6 in [`../TECH_DEBT.md`](../TECH_DEBT.md) P2. Not a pilot blocker. |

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
| 3 | **Tag `v1.0.0-beta.1` & Upload Build #1 to TestFlight** | **`BLOCKED (waiting on #1 & #2)`** | Account C (tag) + 🧑 Founder / CI (upload) | `ios/CHANGELOG.md` is cut for `1.0.0-beta.1` in this PR. After merge & secrets setup: run `./scripts/release.sh v1.0.0-beta.1 && git push origin v1.0.0-beta.1`, then run `.github/workflows/testflight-upload.yml` (`release_tag: v1.0.0-beta.1`). CI auto-tags `build/<N>` on the built SHA. |
| 4 | **Founder Physical-iPhone Verification (Build #1)** | **`BLOCKED (needs TestFlight on iPhone)`** | 🧑 Founder (iPhone) | Run [`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) (≤ 15 min: log → Lock Screen stop → `.mrbak` export → erase → restore → diagnostics) + [R10 Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) (≤ 20 min) + `3–5` nights (`QA_DEVICE_RUNBOOK.md` §6). |
| 5 | **Live `maliritam.com` domain & `support@maliritam.com` EU inbox** | **`BLOCKED (requires founder Cloudflare / EU-mailbox check)`** | 🧑 Founder (iPad Safari) | Confirm `https://maliritam.com/{privacy,terms,feedback}` resolve with HTTPS and send 1 test email to `support@maliritam.com` confirming EU-hosted inbox delivery. |
| 6 | **Human `sr-Latn` proofreader & Pediatrician `Nauka` skim** | **`BLOCKED (requires human sign-off)`** | Human reviewers | Proofread new `R9`/`S5`/`S6` Serbian strings; complete pediatrician skim of `Nauka` (`CLINICAL_AND_COPY_REVIEW_PACK.md`) **before Wave 2**; collect all 3 formal sign-offs + ZZPL/GDPR check before Stage B public App Store release. |
| 7 | **Instruments rig RAM ≤ 12 MB & layered Icon Composer icon** | **`BLOCKED (no Mac — iPad/iPhone only)`** | Post-pilot (when Mac available) | Tracked in [`../TECH_DEBT.md`](../TECH_DEBT.md); non-blocking for Build #1 / Wave 1. |

---

## 6. Exact Build #1 Launch Sequence (Once Apple Approves)

1. **iPad Safari (`QA_DEVICE_RUNBOOK.md` §1):** Reserve `Mali Ritam` / `Little Rhythm`, create App Group `group.com.kljaja.littlerhythm` + explicit Bundle IDs (`com.kljaja.littlerhythm`, `com.kljaja.littlerhythm.widgets`), generate `-legacy` `.p12` + 2 profiles + **`App Manager`** key, and save all 7 GitHub Secrets.
2. **Tag `v1.0.0-beta.1` (Account C or Founder):** On clean `main` (with `## [1.0.0-beta.1]` already cut in `ios/CHANGELOG.md`), run `./scripts/release.sh v1.0.0-beta.1` and `git push origin v1.0.0-beta.1`.
3. **Upload Build #1 (iPad Safari → GitHub Actions):** Run **`TestFlight Cloud Upload (Mac-Free iPad Pipeline)`** with `release_tag: v1.0.0-beta.1`. Confirm green workflow summary (`Version 1.0.0`, `Build <N>`, exact `SHA`, auto-pushed `build/<N>` tag).
4. **Founder iPhone Pass:** Install Build #1 via TestFlight → complete [`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) + [R10 Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) + `3–5` nights.
5. **Wave 1 (`5` Close Moms):** Create a **30-seat TestFlight Public Link** (`Non-Trader` EU DSA posture for closed TestFlight) and run [`PILOT_KIT.md`](PILOT_KIT.md).
