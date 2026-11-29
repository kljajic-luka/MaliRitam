# Mali Ritam / Little Rhythm — iOS v2 Master Blueprint & Multi-Agent Handoff Pack

**Status:** Approved Product & Architecture Specification (Planning Baseline — Ready for Multi-Agent Implementation)  
**Target Platform:** Native iOS 17.0+ (Swift 6 strict concurrency, SwiftUI, Xcode 26 SDK)  
**Primary Locale:** Serbian Ekavica Latin (`sr-Latn`) with full English (`en`) parity  
**Release Strategy:** Release 1 = Local-First Full Companion (`Data Not Collected`); Release 2 = Sync-Ready Multi-Device Sharing

---

## 1. Executive Summary

This handoff pack bridges two previously diverging baselines into **one cohesive, conflict-free specification** for the native iOS app:

1. **Product Soul (from the Web App `src/`):** A warm, calm, research-grounded companion for mothers through the first 12 months — combining effortless 3 a.m. logging (live dual-side breastfeeding timer, quick feed/diaper capture, sleep timer & tags, bottle milk type, stool observation notes, tummy time, private `Nega i terapija`), a **24-hour concentric radial rhythm clock & 7-day visual trends (`Ritam`)**, a **peer-reviewed developmental neuroscience library & interactive sleep-behavior decoder (`Nauka`)**, optional baby stage profile, and family sharing (`Za smenu`, `Za pregled`, `Dnevna razglednica`).
2. **Craft, Safety & Engineering Rigor (from Downloads Research & UI/UX Standards + Existing `ios/` Core):**
   - **Visual Standard:** *Quiet Bedside Notebook* — softened Pastel day (`#FFF7EE` cream, `#5A3D6B` plum accent, `ADR-031`) / Night v3 (`#101413`, dusty lavender `#BDB3DA`), alignment and hairline dividers over noisy dashboard card walls, `52 pt` primary thumb rows, `>= 44 pt` targets, Dynamic Type through `AX5`, full VoiceOver & Reduce Motion parity.
   - **Pediatric & App Store 1.4.1 Safety:** Strict separation between **Layer 1: Factual Recorded Observations** (no pass/fail target bands, no clinical verdicts like *"hidratacija potvrđena"* or *"dovoljno sna"*, no wake-window countdowns, no fake zeros on sparse days) and **Layer 2: General Developmental Science** (citing peer-reviewed researchers, AAP, and Halo Beba / UNICEF Serbia directly — zero Netflix *"Babies"* branding, zero diagnosis, strictly gender-neutral Serbian).
   - **Privacy & Production Engineering:** Zero third-party SDKs, `libsqlite3` + WAL + atomic `v1 -> v2` migrations, `FileProtectionType.complete` + `isExcludedFromBackup = true`, portable JSON backup/restore with optional `CryptoKit` AES-GCM encryption, opt-in one-way legacy Web App JSON import, dual Sleep & Breastfeeding Lock Screen Live Activities, privacy-safe Home Screen Widgets, zero-PII observability (`MetricKit` + redacted `os.Logger`), GitHub Actions CI/CD, and automated visual/accessibility QA.

---

## 2. Document Map & Authority Order

When any downstream coding or review agent encounters a question, consult documents in this order:

| # | Document | Owns |
|---|---|---|
| **01** | [01-PRODUCT-REQUIREMENTS.md](01-PRODUCT-REQUIREMENTS.md) | Full 4-tab feature spec, Web-to-iOS parity matrix, user journeys, acceptance criteria, R1 vs R2 scope, `NOT BUILD` boundaries. |
| **02** | [02-ARCHITECTURE-AND-DATA-CONTRACT.md](02-ARCHITECTURE-AND-DATA-CONTRACT.md) | Targets & App Group privacy bridge, Swift 6 domain models, SQLite Schema `v2` DDL & `v1 -> v2` lossless migration, `CryptoKit` backup/restore, Legacy Web JSON importer, R2 `SyncEngine` contract. |
| **03** | [03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md](03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md) | Color/type/spacing tokens, layered 3 a.m. Home ergonomics, SwiftUI `Canvas` 24h Rhythm Clock & Swift `Charts` specs, dual Live Activities, privacy-safe WidgetKit, VoiceOver/`AX5` rules. |
| **04** | [04-CLINICAL-COPY-AND-COMPLIANCE.md](04-CLINICAL-COPY-AND-COMPLIANCE.md) | 3-layer pediatric trust boundary, gender-neutral Serbian/English copy contract, peer-reviewed citation register for `Nauka`, Apple Review & Serbian/EU legal checklists. |
| **05** | [05-ENGINEERING-QA-CICD-AND-OPERATIONS.md](05-ENGINEERING-QA-CICD-AND-OPERATIONS.md) | Build configs (`Debug`/`Beta-Synthetic`/`Release`), zero-PII observability (`MetricKit`/`os.Logger`), test pyramid, automated screenshot/a11y QA harness, GitHub Actions CI/CD, release & rollback runbook. |
| **06** | [06-MULTI-AGENT-EXECUTION-PLAYBOOK.md](06-MULTI-AGENT-EXECUTION-PLAYBOOK.md) | 7-workstream swarm decomposition, strict file ownership boundaries, milestone gates (`M0`–`M6`), verification commands, and the **Ready-to-Paste Coordinator Kickoff Prompt**. |
| **07** | [07-MONETIZATION-AND-GROWTH-PLAN.md](07-MONETIZATION-AND-GROWTH-PLAN.md) | Phased Hybrid monetization (Free 1.0 -> One-Time Family-Shareable Pro 1.1 -> Hard-Gated Hosted Sync 2.0), PPP pricing, R1.0 hooks (`EntitlementProviding`, Nara/Huckleberry CSV importer, external 2-question OS poll), StoreKit 2 & Serbian solo-founder compliance gates (`ADR-022`). |
| **08** | [08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md](08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md) | Complete 1–20 Maternal UX feature ranking, permanent `NEVER BUILD` trap registry, 4-wave `v1.1`–`v2.0` SemVer roadmap, 8-block `FEAT-*` spec cards, SQLite `v3 -> v6` DDL, 8-surface Privacy/`CKShare` `5.1.3(ii)` matrix & Zero-PII `OSLog` contract (`ADR-023`). |

### Reconciled Root-Level `ios/` References
- [../ARCHITECTURE.md](../ARCHITECTURE.md) — High-level architectural map updated to v2.
- [../DECISIONS.md](../DECISIONS.md) — Complete ADR log (`ADR-001` through `ADR-023`).
- [../COPY_GLOSSARY_SR.md](../COPY_GLOSSARY_SR.md) — Reconciled bilingual copy glossary & forbidden-copy contract.
- [../THREAT_MODEL.md](../THREAT_MODEL.md), [../QA_DEVICE_RUNBOOK.md](../QA_DEVICE_RUNBOOK.md), [../CLINICAL_AND_COPY_REVIEW_PACK.md](../CLINICAL_AND_COPY_REVIEW_PACK.md), [../PRIVACY_AND_APP_STORE_PACK.md](../PRIVACY_AND_APP_STORE_PACK.md) — Existing v1.0 security/QA/store packs to be updated during `M5` / `M6` to reflect v2 features.
- [../../.agents/rules/little-rhythm-ios-guardrails.md](../../.agents/rules/little-rhythm-ios-guardrails.md) — Always-on agent guardrails preventing UX, clinical, privacy, and toolchain drift.

---

## 3. Locked Decisions Summary

| Decision Area | Locked Choice | ADR |
|---|---|---|
| **Navigation & Aesthetic** | 4-tab companion (`Početna`, `Ritam`, `Nauka`, `Zapisi`) in strict **Quiet Bedside Notebook** styling. | ADR-009 |
| **Home 3 a.m. Hierarchy** | Layered Bedside layout: active timers + 3-row ledger + 3 `52 pt` actions above hairline; quiet opt-in `Nega i terapija` / Tummy Time strip + 1 collapsible Brain Micro-Insight below. | ADR-009 |
| **Clinical & Education Split** | Neutral factual logs & charts; rich `Nauka` tab + interactive Blumberg decoder + contextual insights citing researchers/AAP/Halo Beba directly; no Netflix branding; gender-neutral Serbian. | ADR-010 |
| **Rich Logging & Profile** | Live dual-side Breastfeeding timer + 2-tap instant feed, bottle milk type + `ml`/`oz`, sleep tags & notes, neutral stool notes, Tummy Time, private `Nega i terapija`, optional Baby Profile (zero onboarding wall). | ADR-011 |
| **Localization & Scaling** | Full bilingual `sr-Latn` + `en` parity across all 4 tabs; `babies` table in SQLite v2 defaulting silently to 1 implicit baby for zero-migration multi-baby scaling. | ADR-012 |
| **Backup, Restore & Migration** | Versioned JSON v2 Backup/Restore with optional `CryptoKit` AES-GCM passphrase encryption + opt-in one-way Legacy Web App JSON importer + CSV export. | ADR-013 |
| **Sync & Sharing Strategy** | R1 local-first (`Za smenu`, `Za pregled`, `Dnevna razglednica` via Share Sheet); R2 sync-ready (`outbox_ops`, `sync_metadata`, `SyncEngine` protocol). | ADR-014 |
| **Platform & Production Ops** | Dual Sleep & Feed Live Activities, privacy-safe WidgetKit via sanitized App Group projection, GitHub Actions CI/CD, `MetricKit` + redacted `os.Logger`, automated screenshot & a11y QA harness. | ADR-015 |
| **Monetization & Growth** | Phased Hybrid: Free 1.0 (with `EntitlementProviding` stub, Nara/Huckleberry CSV importer & external 2-question OS poll) -> One-Time Family-Shareable Pro 1.1 (€12.99 RS / €24.99 EU & \$24.99 US: 30–365d Rhythm + Checkup PDF w/ 1 free sample, Multi-Baby + Handoff Layouts + Craft Themes, Apple Watch) -> Conditional R2.0 Cross-Platform Sync Pass (€1.49/€1.99 mo). | ADR-016 |

---

## 4. Non-Negotiable Operational Boundaries for Implementing Agents

1. **Workspace Isolation:** Modify only files under `/Users/kljaja01/Desktop/mali-ritam/ios/` and `.github/workflows/` (never modify the legacy Next.js prototype under `src/` or `lib/`, and never read or print `.env.local`).
2. **Zero External Actions Without Explicit Owner Approval:** Do not deploy, enroll in paid Apple/Supabase tiers, upload to TestFlight, submit to App Store Connect, recruit testers, or access any real family data.
3. **Synthetic Data Only:** All unit tests, XCUITests, previews, and visual QA screenshots must use deterministic synthetic fixtures that are compile-time isolated from `Release` builds.
4. **Honest Evidence:** Mark real-device-only checks (hardware haptics, physical dark-room readability, on-device Serbian VoiceOver speech) as `NOT RUN (requires physical iPhone)` rather than reporting simulator checks as physical-device proof.
