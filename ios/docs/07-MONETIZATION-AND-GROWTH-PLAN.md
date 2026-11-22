# 07 — Ethical Monetization, Solo-Founder Economics & Growth Plan

**Status:** Approved Product & Architecture Strategy (Triangulated from 3 Independent Late-2026 Deep Research Reports)  
**Model:** Phased Hybrid — **Free 1.0 Local Core** -> **One-Time Family-Shareable `Mali Ritam Pro` (1.1)** -> **Conditional Low-Cost Hosted Sync Pass (2.0)**  
**Privacy Guarantee:** Preserves Apple’s **`Data Not Collected`** privacy badge across Releases 1.0 and 1.1 via 100% native on-device StoreKit 2 (zero third-party IAP or analytics SDKs).

---

## 1. Strategic Foundation & Verified 2026 Market Context

1. **Late-2026 Market Opening:** Following Nara Baby’s October 2026 paywall shift (\$9.99/mo or \$99.99 lifetime locking unpaid users to read-only), Pampers Smart Sleep Coach’s November 2026 shutdown, and widespread data-sharing across mainstream trackers, there is high-trust organic demand for an ad-free, privacy-first, calm bedside notebook with a permanently free care ledger.
2. **Competitive Baselines Respected:**
   - **UNICEF Bebbo (Halo Beba)** owns free vaccination calendars and general developmental milestones in Serbia — Mali Ritam does NOT compete there and focuses on effortless 3 a.m. daily logging, visual rhythm, and peer-reviewed early-sleep/feeding neuroscience.
   - **Robin Baby**, **Pebbi**, and **Huckleberry** offer basic 2–3 caregiver sync for free, so basic couple sync alone cannot carry a high recurring fee.
3. **Demographic Ceiling & Bilingual Imperative:** Serbia (~59,500 live births/yr, ~21.6%–35% iOS share among young parents) provides a high-trust launch incubator (~2,200–3,100 active iOS newborn households/yr ceiling). Financially meaningful solo-founder scale relies on Day-1 bilingual `sr-Latn` + `en` parity serving the Serbian diaspora (Germany, Austria, Switzerland, UK, US) and privacy-minded English-speaking parents globally.
4. **Ethical Monetization Red Lines (Permanent):**
   - **Never Paywall Core Care or Data Ownership:** Unlimited Feed/Diaper/Sleep/Tummy Time logging, editing/backfill, Dark Mode, 7-day Rhythm, core `Nauka` (including AAP & Halo Beba safe-sleep and pediatrician red-flag checklists), `Za smenu`, `Za pregled` (24h/3d), `Dnevna razglednica`, `Nega i terapija`, Live Activities, opt-in Widgets, and full CSV/JSON owner exports remain **free forever** — including after any refund or subscription lapse.
   - **Zero Dark Patterns & Strict Nighttime Silence:** No ads, no clinical adequacy verdicts, no wake-window panic paywalls, no countdown timers, no trial ON/OFF toggles (rejected by Apple since Jan 2026), and **zero non-user-initiated upgrade hints between 21:00 and 07:00 local time**.

---

## 2. Phased Release & Pricing Roadmap

| Phase | Product & Billing Shape | Exact Proposed Pricing (PPP Localized) | Server Cost & Privacy Badge |
|---|---|---|---|
| **Release 1.0 (Launch)** | **100% Free Local Core** + invisible architecture hooks (`EntitlementProviding` stub) + Free **Nara Baby / Huckleberry CSV Importer** + external 2-question Caregiver-OS poll link in Settings. Zero StoreKit/CloudKit capabilities linked yet. | **€0 / \$0** | ~€9.32/mo fixed (Apple Dev + static site). **`Data Not Collected`**. |
| **Release 1.1 (`Mali Ritam Pro`)** | Single **One-Time Non-Consumable Unlock** (`isFamilyShareable = true`, covers up to 6 Apple Family members & all children forever). Verified on-device via native **StoreKit 2** (no RevenueCat, no server). | **€12.99** RS & Western Balkans · **€24.99** EU/DACH · **£21.99** UK · **~CHF 24** CH · **\$24.99** US | ~€9.32/mo fixed. **`Data Not Collected` PRESERVED**. |
| **Release 2.0 (Conditional Hosted Sync)** | Optional **Cross-Platform Caregiver Sync Pass** (Auto-Renewable Subscription, 14–21 day cardless/clean trial, built **only if** R1.0 user poll confirms sufficient mixed iPhone/Android household demand). Uses Supabase Frankfurt (`eu-central-1`) + lightweight Caregiver Web Companion (PWA) for Android partners/grandparents. | **€1.49/mo (€9.99/yr)** RS · **€1.99/mo (€14.99/yr)** EU · **\$1.99/mo (\$14.99/yr)** US | ~€41–€73/mo baseline (Supabase Pro + Staging + Resend). Privacy label updates to disclose cloud sync & purchases. |

### Why One-Time Pro Beats Subscriptions for Local Features (and Beats Non-Renewing Passes)
- **Apple Guideline 3.1.2(a):** Apple rejects auto-renewable subscriptions that merely unlock static local features without ongoing server/content cost. A Non-Consumable Pro unlock cleanly satisfies 3.1.2(a).
- **Baby Aging-Out Reality:** Daily logging naturally tapers around Months 6–14. Capturing €12.99 / €24.99 upfront generates higher blended net LTV per family than an ultra-cheap monthly sub, eliminates Year-2 renewal resentment, and turns graduated parents into Baby #2 / friend advocates.
- **Apple Family Sharing Advantage:** Non-Consumables support `isFamilyShareable = true` (one purchase covers Mom + Partner + up to 6 Apple Family members), whereas Non-Renewing 12-Month Passes are **disqualified** from Apple Family Sharing and require custom expiry/restore tracking.
- **iCloud / CloudKit Caution (Apple Guideline 5.1.3(ii)):** Because Apple Guideline 5.1.3(ii) prohibits storing personal health information in iCloud — and Mali Ritam includes `Nega i terapija` and pediatrician notes — **do not promise or ship CloudKit/iCloud sync of infant care records without prior written Apple policy clarification**. Furthermore, Serbia's ~22%–35% iOS share means most Serbian couples are mixed iOS/Android, making external poll validation essential before investing in any sync engine.

---

## 3. Exact `Mali Ritam Pro` Feature Scope (Release 1.1)

Focused strictly on **high-utility, zero-marginal-cost, low-maintenance craft** (intentionally excluding heavy ongoing editorial/audio production treadmills):

| Pro Pillar | Included Capabilities | Free Baseline Preserved Forever |
|---|---|---|
| **1. Extended Rhythm & Factual Checkup PDF (`Za pregled Pro`)** | 30 / 90 / 365-day visual Rhythm archive + clean, printable bilingual **1-Page Factual Pediatrician Visit PDF** (recorded events, exact timezones, sparse-day transparency, explicit non-medical disclaimer). **Cardless "First Milestone Free" preview:** every family gets **1 free Checkup PDF** to test in a real doctor visit before buying. | 7-day Rhythm clock & charts, 24h / 3-day `Za pregled` timeline, unlimited raw CSV & JSON exports. |
| **2. Multi-Baby, Saved Handoff Layouts & Quiet Craft** | Multi-Baby / Twins & Sibling profile switcher (every timer, shortcut, widget, Live Activity & export bound strictly to `babyId`; core logging for any created child never locked on refund/revocation) + reusable custom **Shift Handoff layouts** (`Baka`, `Tata`, `Dadilja`, bilingual toggle, private `Nega i terapija` always suppressed by default) + extra calm bedside paper/ink palettes & alternate app icons. | Single baby profile, standard `Za smenu` handoff, Day (`Jutarnji lan`) & Night (`Noćni mir`) themes, full Accessibility/Contrast. |
| **3. Native Apple Watch Companion (`watchOS`)** | Hands-free 3 a.m. wrist logging for Feed, Diaper & Sleep + active timer Watch Complications via `WatchConnectivity` with reliable offline queue to iPhone. | Full iPhone logging, Dual Lock Screen Live Activities, Home Screen Widgets, Siri Shortcuts. |

*Note on Release 1.1 Staging:* Pillars 1 & 2 can ship first in `v1.1.0` (minimal code surface, fastest validation) with Pillar 3 (`watchOS` companion) either bundled in `v1.1.0` or delivered as a free expansion to all Pro owners in `v1.1.1`/`v1.2.0` to keep QA risk bounded.

---

## 4. Release 1.0 Engineering Hooks & Organic Growth Features (Build Now!)

To make Release 1.1 effortless without polluting Release 1.0 with unused billing/cloud entitlements (avoiding Apple Guideline 2.1 / unused capability flags):

1. **`EntitlementProviding` Protocol + `ProFeature` Enum (in `LittleRhythmCore`):**
   ```swift
   public enum ProFeature: String, CaseIterable, Sendable {
       case longRangeRhythm
       case checkupPDF
       case multiBabyAndHandoffLayouts
       case extraCraftThemes
       case appleWatchCompanion
       case hostedCrossPlatformSync
   }

   public struct EntitlementSnapshot: Equatable, Sendable {
       public let isProUnlocked: Bool
       public let isSyncPassActive: Bool
       public let lastVerifiedAtUtc: Date?
   }

   public protocol EntitlementProviding: Sendable {
       func currentSnapshot() async -> EntitlementSnapshot
       func isUnlocked(_ feature: ProFeature) async -> Bool
       func refresh() async
   }
   ```
   - Release 1.0 injects `FreeCoreEntitlementService` (no StoreKit UI, no purchase prompts, zero `StoreKit` payment flows). Release 1.1 swaps in `StoreKit2EntitlementService` cleanly without rewriting domain logic or core views.
   - **Hard Policy Rule:** Never add `.logEvent`, `.editHistory`, `.exportCSV`, `.exportBackup`, `.deleteData`, or `.revokeCaregiver` to `ProFeature`.
2. **Multi-Baby & Sync-Safe Data Schema (already aligned with `02-ARCHITECTURE-AND-DATA-CONTRACT.md`):**
   - Tree-shaped relational schema anchored on `baby_id` (zero many-to-many join tables).
   - Every timer draft (`active_sleep_draft`, `active_feed_draft`), `AppIntent`, Live Activity, Widget projection, and export carries explicit `babyId` (never relies on fragile global UI selection).
   - Canonical language-agnostic enum keys stored in SQLite (enabling bilingual *"Two Languages, One Baby"* PDFs & future partner views).
   - Add `origin_device_id TEXT` column on `events` / `care_entries` (local random install UUID, non-hardware, wiped on erase) to aid future R2 conflict provenance.
   - Keep primary SQLite strictly in private App Support (`FileProtectionType.complete`); NEVER move the full SQLite DB to the App Group. Mirror ONLY the sanitized 3-timestamp `WidgetProjection.json` (and in R1.1 a single verified `isPro` flag) into the App Group container.
3. **Separated `ReportDataBuilder` vs Future `PDFRenderer`:**
   - Keep factual report data aggregation inside `LittleRhythmCore` (`CheckupSnapshot` / `ReportDataBuilder`) completely decoupled from UIKit/SwiftUI PDF drawing so future `Za pregled Pro` PDFs share 100% unit-tested timestamp/DST/sparse-day logic.
4. **Free Competitor CSV Importer (`NaraHuckleberryCSVImporter`) in Release 1.0:**
   - Placed right next to the Legacy Mali Ritam Web App JSON importer in `Podešavanja -> Uvoz podataka`.
   - Parses standard **Nara Baby** and **Huckleberry** exported CSV files (auto-detecting header format), maps Feed, Diaper, and Sleep rows into canonical `BabyEvent`s, shows a clear preview (`X pronađenih unosa, Y preskočenih`), deduplicates deterministically via `legacySourceId`, and commits atomically with full rollback on error.
   - Captures displaced late-2026 Nara/Huckleberry parents organically at €0 acquisition cost!
5. **Quiet 2-Question External Caregiver-OS Poll Link in `Podešavanja`:**
   - Subtle row inside `Podešavanja` (`Pomozi nam za verziju 2.0 · 20 sekundi`) opening a static external web form via Safari (`Link`), asking only: *(1) Da li još neko beleži pored tebe?* and *(2) Koji telefon koristi (iPhone / Android / samo moj telefon)?*
   - Zero analytics or forms inside the iOS binary -> preserves Apple’s **`Data Not Collected`** badge while yielding real mixed-OS data before any R2 backend investment.

---

## 5. StoreKit 2, Apple Review & Solo-Founder Governance Checklist (For Release 1.1+)

### 5.1 Native StoreKit 2 Contract (Zero Third-Party SDKs)
- Fetch products via `Product.products(for:)`; render localized price strictly via `product.displayPrice` (`>= 16 pt`, more prominent than any secondary copy).
- Use a custom Quiet Bedside Notebook SwiftUI sheet (or `ProductView`) for One-Time Pro — **not** `SubscriptionStoreView`, which only supports auto-renewable subscription groups.
- Start one app-lifetime `Transaction.updates` detached listener on startup; verify `VerificationResult.verified(transaction)` on-device; call `await transaction.finish()` only after idempotently updating entitlement state.
- Sync active entitlements on launch/foreground using `for await result in Transaction.currentEntitlements` (avoid deprecated singular `Transaction.currentEntitlement(for:)`).
- Wire visible **Restore Purchases** (`Vrati kupovinu`) button to `try await AppStore.sync()` (never call `AppStore.sync()` automatically on launch).
- Include functional in-app links to Privacy Policy & Terms of Use (Apple Standard EULA) and clear dismiss button.
- Include a brief 3-line Apple Family Sharing setup tip in Settings for couples sharing a purchase.

### 5.2 Solo-Founder Unit Economics & Break-Even Reference (15% Small Business Program)
- **Enroll in Apple Small Business Program (15% commission)** before launching paid IAPs (otherwise Apple charges 30% / 26% EU).
- **Per-Payer Net Proceeds (after local VAT & 15% SBP):** ~€9.20 in Serbia (€12.99 incl. 20% VAT), ~€17.85 in Germany (€24.99 incl. 19% VAT), ~€19.32 in US (\$24.99 tax-exclusive).
- **Zero-Server Break-Even:** ~€112/yr fixed cost breaks even at **~8–15 paying families/year** (~220–300 active households at 3% conversion).
- **Scale Reality:** Zero-Server One-Time Pro beats hosted Supabase net profit below ~7,500–8,000 active households. Meaningful indie side income (€410–€690/mo net pre-tax) requires ~10,000 active bilingual households at 3%–5% conversion — reinforcing organic word-of-mouth, diaspora reach, and Nara/Huckleberry CSV migration over paid ads.

### 5.3 Pre-Monetization Legal, Tax & Storefront Gates (Serbia-Based Founder)
*(Research pointers for verification with a licensed Serbian accountant / *knjigovođa* and lawyer — not formal legal/tax advice.)*
1. **Serbian Tax Regime Progression:** Launch lean under Serbia's quarterly **Frilenseri Model A** (`frilenseri.purs.gov.rs`, zero fixed company overhead, ~€3,763/yr tax-free quarterly deduction in 2026) -> evaluate **Model B** at ~€8K–€28K/yr -> migrate to *Preduzetnik Paušalac* / *d.o.o.* only once revenue or liability/Apple org requirements justify fixed overhead. Confirm bank wire classification (*šifra osnova priliva*), Apple Financial Report bookkeeping, and Serbia's 8M RSD PDV threshold with an accountant.
2. **Apple Category & Guideline 5.1.1(ix):** Categorize under **Health & Fitness** or **Lifestyle** (NOT *Medical*) to minimize Individual-vs-Organization entity friction while maintaining strict non-diagnostic copy.
3. **EU Digital Services Act (DSA) Trader Verification:** Submit Apple DSA Trader verification **3–4 weeks BEFORE launching paid IAPs in Germany/Austria/EU** (prepare dedicated support email, business contact phone/SIM, and compliant address/P.O. Box so EU builds are not stuck in *"Cannot Sell – Trader Status Not Provided"*).

### 5.4 Low-Cost Pre-Build Validation Before Writing Release 1.1 Billing Code
1. **TestFlight Concierge Artifact Check (20–30 families):** After 3–4 weeks of free v1.0 beta use, test real parent reaction to the 1-Page Pediatrician Checkup PDF at an actual checkup.
2. **Transparent Bilingual Price-Sensitivity Check:** Validate €12.99 RS / €24.99 EU-US bands across Serbian parent communities and diaspora groups without using deceptive "fake door" purchase buttons inside a live App Store binary (which violate Apple Guideline 2.1).
3. **External 2-Question OS Poll:** Collect empirical iPhone-vs-Android partner split from the first 300–500 organic households before greenlighting Release 2.0 sync engineering.
