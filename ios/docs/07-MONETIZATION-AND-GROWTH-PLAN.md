# 07 — Ethical Monetization, Solo-Founder Economics & Growth Plan

**Status:** Locked Product, Commercial & Compliance Strategy (`ADR-022`, Triangulated from 6 Deep Research & Adversarial Audits — Nov 2026)  
**Model:** Phased Hybrid — **Free 1.0 Local Core (`4–6 wks`)** -> **One-Time Family-Shareable `Mali Ritam Pro` (`1.1.0`, Zero Server)** -> **Hard-Gated Cross-Platform Sync (`2.0` / `Stage D`)**  
**Privacy Guarantee:** Preserves Apple’s **`Data Not Collected`** privacy badge across Releases 1.0 and 1.1 via 100% native on-device StoreKit 2 + opt-in Routine-Only CloudKit `CKShare` (with private `Dnevna nega` / clinical notes physically excluded from iCloud).

---

## 1. Strategic Foundation & Verified Late-2026 Market Context

1. **Late-2026 Market Opening & Crowded Switcher Lane:** Following Nara Baby’s October 8, 2026 paywall shift (`$9.99/mo` or `$99.99` lifetime locking unpaid users to read-only/CSV export) and Pampers Smart Sleep Coach’s shutdown, displaced parents actively seek private, non-subscription alternatives that import Nara/Huckleberry CSVs. However, nimble 2026 indies (*Pebbi*, *Robin Baby*, *MilkMode*, *TwinTally*) already compete for switchers — winning organic share requires verifiable `"Data Not Collected"` trust, effortless 2-tap 3 a.m. craft, and acute Day-1–14 Pro utility.
2. **Competitive Baselines Respected:**
   - **UNICEF Bebbo (Halo Beba)** owns free vaccination calendars and institutional developmental milestones in Serbia — Mali Ritam complements rather than competes with Bebbo, focusing on 3 a.m. 2-tap timers, visual rhythm, and cited sleep/feeding neuroscience.
   - **Robin Baby**, **Pebbi**, and **Huckleberry Free** give basic 2–3 caregiver cross-platform sync away for free, making low-scale hosted backend sync economically unviable for a solo founder.
3. **Validated TAM & Revenue Geography (`88%–96%` Diaspora + Global English):**
   - **Serbia & BCMS UX Lab:** Serbia records `59,483` live births/yr (`2025` RZS) at a **`21.6%` national iOS share** (StatCounter Oct 2025–Oct 2026) -> ~`12,850` iPhone-primary mothers/yr (~`18,900` newborn households/yr with >=1 iPhone). Across mutually intelligible `sr-Latn` Western Balkans (Serbia + Croatia + Bosnia & Herzegovina + Montenegro: ~`125,000` births/yr), ~`46,000` iOS-eligible newborn households/yr enter the market. **Serbia is our UX validation lab and 5-star review catalyst, not our standalone revenue base.**
   - **Primary Revenue Engine:** High-iOS, high-net-proceeds **Balkan Diaspora** (Germany, Austria, Switzerland `56.3%` iOS, UK `50.6%` iOS, US `59.8%` iOS) and **Global English** privacy-first parents generate **`88%–96%` of modeled net proceeds**. Paid Apple Ads (`$2.00–$8.90` CPI vs. `€0.22–€0.25` Base ARPU) remain permanently `€0`.
4. **Ethical Monetization Red Lines (Permanent):**
   - **Never Paywall Core Care, Accessibility, Siri, or Data Ownership:** Unlimited Feed/Diaper/Sleep/Tummy Time logging, editing/backfill, Dark Mode, 7-day Rhythm, core `Nauka` (AAP & Halo Beba safe-sleep + static red-flag checklists), `Za smenu`, `Za pregled` (24h/3d), `Dnevna razglednica`, `Dnevna nega`, Dual Lock Screen Live Activities, opt-in Home Widgets, **all 6 Siri & Action Button `AppIntents`**, and raw CSV/JSON/`.mrbak` owner exports remain **free forever** — including after any refund or revocation.
   - **Unconditional Nighttime Silence (`21:00–07:00`) + Calm Daytime Discovery (`07:00–21:00`):** Zero ads, zero wake-window panic paywalls, zero trial ON/OFF toggles, and **zero non-user-initiated upgrade prompts between `21:00` and `07:00` local time**. Because `93%` of first purchases happen on Day 0 (and `61.5%` of parents stop tracking before Month 4), `v1.1` adds a single calm **daytime-only (`07:00–21:00`) Pro Overview card** plus contextual daytime prompts after CSV import, partner invite, or the 1 free Checkup PDF preview.

---

## 2. Phased Release & Storefront-Accurate Pricing Roadmap

| Phase | Product & Billing Shape | Storefront List Pricing (`15%` SBP -> Net EUR) | Server Cost & Privacy Badge |
|---|---|---|---|
| **Release 1.0 (`4–6 wk` Free Launch Window)** | **100% Free Local Core** + `EntitlementProviding` stub + Free **Nara Baby / Huckleberry CSV Importer** + **6 Free Siri / Action Button Shortcuts** + cookie-free/IP-stripped 2-question OS poll on Cloudflare Pages. Zero StoreKit/CloudKit entitlements linked. *(Capped at `4–6 weeks` to earn first 30–50 reviews before early switchers graduate.)* | **`€0 / $0`** (`0 RSD` Serbian tax filings) | ~`€9.32/mo` fixed (Apple Dev + domain + Cloudflare Pages). **`Data Not Collected`**. |
| **Release 1.1.0 (`Mali Ritam Pro`)** | Single **One-Time Non-Consumable Unlock** (`isFamilyShareable = true`, covers both parents' iPhones & up to 6 Apple Family members). Native **StoreKit 2** + opt-in **Routine-Only CloudKit `CKShare`** (zero backend). | **`$9.99 USD` RS** (`€6.45` net — RS storefront bills in USD incl. 20% PDV) · **`€12.99` HR/ME** (`€8.83` net) · **`€24.99` EU/DACH** (`€17.70–€17.85` net) · **`£21.99` UK** (`€18.63` net) · **`CHF 24–25` CH** (`€20.60+` net) · **`$24.99 USD` US** (`€19.37` net; test `$29.99` / `CHF 29` post-sync) | ~`€9.32/mo` fixed (`€0` cloud server cost). **`Data Not Collected` PRESERVED**. |
| **Release 2.0 (`Stage D` Hosted Cross-Platform Sync)** | **Hard-Gated** Cross-Platform Sync Pass (built **only** if all 3 Stage D commercial & corporate gates in §5.4 pass). Frankfurt `eu-central-1` (client-side E2EE) + **Android PWA** (avoiding Google Play Personal-account street-address disclosure). | **`€1.49/mo` (`€9.99/yr`)** RS · **`€1.99/mo` (`€14.99/yr`)** EU · **`$1.99/mo` (`$14.99/yr`)** US | `€210–€690+/mo` fully loaded (Infra + GDPR Art. 9 DPIA + EU/UK Art. 27 Reps + Serbian `d.o.o.`). |

### Architectural Resolution: Routine-Only CloudKit `CKShare` vs. Guideline `5.1.3(ii)` (`ADR-022`)
- **Why `v1.1.0` Needs Household Sync:** Without partner sync, two-parent households churn within 48–72 hours, compressing offline-only freemium conversion to `1.1%–1.6%` (`€3.1k` Year-1 Base). In our highest-proceeds markets (US `61%`, CH `59%`, UK `54%`), the majority of iOS-eligible couples are **dual-iPhone households**.
- **How We Preserve Both Guideline `5.1.3(ii)` & `"Data Not Collected"`:** Under Apple's App Privacy rules (verified across shipping 2026 apps *TwinTally*, *Milkmoon*, *ProjectFlow*, and *Swabbie*), data stored solely in a user's private/shared iCloud container via `CloudKit` (`CKShare`) with zero developer access keeps the **`"Data Not Collected"`** Nutrition Label and **`€0` server cost**. To honor **Guideline `5.1.3(ii)`** (barring personal health/clinical records in iCloud), `Mali Ritam Pro` syncs **strictly routine non-medical Feed, Sleep, and Diaper timestamps**, while **`Dnevna nega` (`Daily care notes`) and pediatrician notes remain 100% local-only on the originating device and are physically excluded from CloudKit schemas**.

---

## 3. Exact `Mali Ritam Pro` Scope (`Release 1.1.0` — Day-1–14 Urgency; `watchOS` Cut)

> **`watchOS` Capital-Allocation Decision (`ADR-022`):** **Cut `watchOS` from `v1.1.0` (deferred indefinitely / `v1.2+`).** Apple Watch ownership sits around `~31%–34%` in the US and lower across Europe/Serbia, `WatchConnectivity` introduces chronic timer-drift QA burden, and our **free Lock Screen Live Activities + 6 free Siri / Action Button shortcuts** already deliver hands-free 3 a.m. logging to 100% of iPhone parents.

| Pro Pillar (`v1.1.0`) | Included Capabilities | Free Baseline Preserved Forever |
|---|---|---|
| **1. Zero-Server Routine-Only iCloud Family Sync (`CKShare`)** | Opt-in iPhone-to-iPhone household sync for routine Feed, Sleep & Diaper logs across co-parents (`isFamilyShareable = true` covers both parents under one purchase; **`Dnevna nega` & clinical notes physically excluded**). | Full single-phone offline logging, one-way `Za smenu` handoff text/cards, manual `.json`/`.mrbak`/`.csv` portability. |
| **2. Pumping & Freezer Stash Engine + Newborn Weight Log** | Dedicated expressed-milk / pumping volume tracker, supply trend view & **Freezer Stash Countdown**, plus a simple **non-percentile Newborn Weight Log** in `Za pregled` for Days 3–14 recovery visits. | Standard breast (L/R timer) & bottle (`ml`/`oz`) logging, 24h / 3-day `Za pregled` summary. |
| **3. Extended Rhythm (`30/90/365d`) & Checkup PDF (`Za pregled Pro`)** | 30 / 90 / 365-day visual Rhythm archive + printable bilingual **1-Page Factual Pediatrician Visit PDF** (**1 free Checkup PDF preview** included ahead of the 2-week visit) + Keepsake PDF bonus. | 7-day Rhythm radial clock & charts, unlimited raw CSV & JSON exports. |
| **4. Multi-Baby / Twins, Handoff Templates & Bedside Craft** | Multi-Baby / Twins profile switcher (bound by `babyId`; core logging never locked on refund/revocation) + saved **Shift Handoff templates** (`Baka`, `Tata`, `Dadilja`) + extra calm paper/ink palettes & alternate icons. *(Month 1–6 Solids/Allergen ledger parked as `v1.2` expansion.)* | Single baby profile, standard `Za smenu` handoff, Day (`Jutarnji lan`) & Night (`Noćni mir`) themes, full AX5/Contrast, 6 Siri/Action Button shortcuts. |

---

## 4. Release 1.0 Engineering Hooks & Zero-Budget Organic Loops (Ready on `main`)

1. **Compiler-Clean `EntitlementProviding` Stub & Sync-Ready Schema (`LittleRhythmCore`):** `FreeCoreEntitlementService` ships in `v1.0` with zero StoreKit UI or unused capabilities (preventing Guideline `2.1` / `2.5.19` flags); `babies` table, `origin_device_id`, and `ReportDataBuilder` are already decoupled.
2. **Free `NaraHuckleberryCSVImporter` (`<= 25 MB`):** Captures post-Oct-2026 Nara Baby & Huckleberry switchers offline with deterministic `legacySourceId` deduplication and atomic rollback.
3. **4 High-Leverage Zero-Budget Distribution Loops:**
   - **Checkup & Postcard Footer Loop:** Discreet non-guilt footer on shared summaries (*"Logged privately on-device with Mali Ritam — no account, no cloud"*) seen organically by pediatricians, lactation consultants, and *patronažne sestre*.
   - **Static Cloudflare Switcher & Privacy Guides:** Fast plain-English & Serbian guides (*"How to export Nara Baby CSV"*, *"How to verify any baby tracker with iOS App Privacy Report"*) deep-linking to **3–5 organic Custom Product Pages (CPPs)** (never putting competitor names in App Store Connect metadata).
   - **Rule-Compliant Community Authority:** Neutral App Privacy nutrition-label comparisons and developer megathreads (`r/iosapps`) rather than promotional parenting-sub spam.
   - **6 Free Siri & Action Button Shortcuts:** Merchandised directly on Screenshot #1 / CPP #2 for arms-full 3 a.m. logging.

---

## 5. StoreKit 2, Scenario Economics & Serbian `Fizičko Lice` Tax/Legal Gates

### 5.1 Native StoreKit 2 & Family Sharing Rules (`v1.1.0`)
- Render localized price via `product.displayPrice` (`>= 16 pt`) in a custom Quiet Bedside Notebook sheet (never `SubscriptionStoreView`), listen to `Transaction.updates` + `Transaction.currentEntitlements`, wire **Restore Purchases** (`Vrati kupovinu`) to `AppStore.sync()`, and link both the **Privacy Policy** and **Apple Standard EULA + Supplemental Terms**.
- Remember that `isFamilyShareable = true` **cannot be disabled once turned on** in App Store Connect, and filter internal buyer diagnostics on `inAppOwnershipType == .purchased` (ignoring `.familyShared` seats).
- **Enroll in Apple Small Business Program (`15%` commission) at least `6 weeks` before shipping `v1.1.0`** (activation takes effect 15 days after the end of the approval fiscal month; skipping this leaks `26%–30%` commission). Keep all billing on native StoreKit 2 rather than EU external web checkout (preserving Apple Merchant-of-Record VAT handling and Family Sharing).

### 5.2 Modeled Year-1 & Year-2 Net Proceeds Scenarios (Zero Paid Ads, `3.4%` Refund Rate)
- **Conservative (`P10–P25`, `5k -> 8.5k` installs, `0.7%–0.8%` conv.):** `€566` Year 1 (`€47/mo`) -> `€1,110` Year 2 (`€93/mo`).
- **Base (`Median Indie`, `14.5k -> 26.5k` installs, `1.3%–1.5%` conv.):** `€3,123` Year 1 (`€260/mo`) -> `€6,684` Year 2 (`€557/mo`).
- **Breakout (`P85–P90` w/ Routine CloudKit `CKShare` + Pumping + Switcher SEO, `41.5k -> 81.5k` installs, `2.7%–3.1%` conv.):** **`€18,984` Year 1 (`€1,582/mo`) -> `€43,334` Year 2 (`€3,611/mo`)**.

### 5.3 Serbian `Fizičko Lice` Tax, Banking & Cross-Border Checklist (`2026–2027`)
*(Operational research summary for confirmation with a certified Serbian tax advisor / counsel — not formal legal/tax advice.)*
1. **Stages A & B (`€0` Gross Inflows):** 100% lawful as an unregistered *fizičko lice* (`ZoET` Art. 3(2)); **`0 RSD` tax filings and `0 RSD` social contributions** (`ZPDG` Art. 95(7)). Verify your Serbian employment contract (*ugovor o radu*) for non-compete or off-hours IP clauses before Stage A.
2. **Stage C (`v1.1` StoreKit 2 Payouts via `frilenseri.purs.gov.rs`):** File **Form `PP OPO-K`** within **30 days** after any calendar quarter with `> 0 RSD` inflows:
   - **2026 Model A (`<= ~204,100–211,100 RSD/qtr`):** Standardized deduction **`110,647 RSD/qtr` (~`€945/qtr`)**; `20%` tax + `24%` PIO (no floor) + `0 RSD` health if employed full-time (`7,003 RSD/qtr` min health if unemployed) -> **`0 RSD` total tax/contributions up to ~`€945/qtr`** if employed!
   - **2026 Model B (`> ~211,100 RSD/qtr`):** `66,733 RSD + 34%` deduction; `10%` tax + `24%` PIO (`36,934 RSD/qtr` min floor) -> `16.7%–20.9%` effective rate above `€2,560/qtr` (employed). *(Deductions CPI-index annually every Feb 1 under `ZPDG` Art. 12a.)*
   - **Entity Crossover (`5829` vs. `6201` vs. `d.o.o.`):** Stay on *Frilenseri* until net inflows stabilize above **`~1.88M RSD/yr` (`~€16,000/yr`)**, then evaluate **Preduzetnik paušalac under code `5829` (*Izdavanje ostalih softvera*)** (`2.056` coefficient + `0.5×` Year-1 discount, roughly half the cost of `6201`, capped at `<= 6M RSD/yr`; passes *test samostalnosti* at `<= 2/9` criteria). Remember: a *preduzetnik* carries **unlimited personal liability** (`ZPD` Art. 85) — **only a Serbian `d.o.o.` (`ZPD` Art. 139)** shields personal assets.
3. **Banking FX Pack, VAT & IRS Form `W-8BEN`:**
   - Restrict paid territories strictly to **Apple Schedule 2, Exhibit B Section 1** (Apple acts as Merchant of Record collecting/remitting VAT across RS, EU-27, UK, CH, US; **0% Irish WHT** from Apple Distribution International Ltd., Cork).
   - Prepare a **4-document FX onboarding PDF** for your Serbian bank's *devizno poslovanje* desk: (1) signed *Izjava o osnovu priliva* under **NBS code `301`** (software copyright/license) or **`302`** per bank preference, (2) Apple DPLA + Schedule 2 + Exhibit A, (3) App Store Connect legal-name match screenshot, and (4) monthly Apple Financial Report.
   - Submit **individual IRS Form `W-8BEN`** (never `W-8BEN-E`; Serbian JMBG on Line 6a, Part II treaty blank — prevents `24%` backup withholding, valid 3 full calendar years) and **audit your very first US Apple Financial Report** to confirm whether Apple applies **`0%`** (Reg. `§ 1.861-18` copyrighted-article agency sale) or **`30%`** US withholding on US buyers.

### 5.4 Hard Commercial & Corporate Gates Before Building `v2.0` (`Stage D` Hosted Sync)
**Never trigger `v2.0` hosted Postgres sync off a 300–500 response free-interest poll** (mixed-OS polls overstate willingness to pay against free synced rivals *Huckleberry*, *Pebbi*, and *Nighp*, while hosted infant logs trigger **GDPR Art. 9 / ZZPL Art. 17 minor health data** under CJEU *Lindenapotheke* `C-21/23` and strip our `"Data Not Collected"` badge). Require **all three** gates before writing a line of `Stage D` backend code:
1. **Scale Gate:** **`>= 12,000–15,000` sustained MAU** (~`35,000+` annual organic installs; true fully loaded break-even is `13,200–24,400 MAU` at `€690–€765/mo`).
2. **Willingness-to-Pay Gate:** A **priced pre-commitment smoke test** (*"Reserve Cross-Platform Sync Pass at €14.99/yr"*) proving `>= 8%–15%` paid conversion among mixed-OS households.
3. **Corporate & Regulatory Shield Gate:** Incorporate a **Serbian `d.o.o.`** for personal asset protection, appoint **EU and UK GDPR Article 27 Representatives**, complete a formal **Art. 35 DPIA & Art. 30 / ZZPL Art. 47 ROPA** with explicit parental Art. 9 consent, ship Guideline `5.1.1(v)` in-app account deletion, serve Android via **PWA**, and evaluate client-side E2EE / separate companion app packaging so flagship iOS `"Data Not Collected"` trust is not eroded.
