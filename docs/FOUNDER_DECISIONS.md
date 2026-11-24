# Mali Ritam / Little Rhythm — Founder Decisions (Human-Only Calls)

> **Rule for AI agents:** Never silently decide or change any item below. Ask the Product Owner before writing code, metadata, or legal copy that depends on an open decision.
> **Strategic Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **App Store & Privacy Pack:** [`ios/PRIVACY_AND_APP_STORE_PACK.md`](../ios/PRIVACY_AND_APP_STORE_PACK.md)

**Last Updated (UTC):** `2026-11-24`

| # | Decision | Status | Current Call / Trade-Offs | When Needed |
|---|---|---|---|---|
| 1 | **v1.0 Scope, Languages & 3 a.m. UX Lock** | **Decided (`2026-11-23`)** | Strictly `sr-Latn` (Ekavica) + `en` in-app; `English (U.K.)` (`en-GB`) primary App Store Connect metadata (do not put Serbian text under Croatian `hr`); **no** Serbian Cyrillic in v1.0; **no** Face ID app lock in v1.0 (device passcode + `FileProtectionType.complete` + app-switcher blur preserve 3 a.m. speed); **no** CloudKit/iCloud storage of infant/therapy data (Guideline 5.1.3(ii), [`ADR-016`](../ios/DECISIONS.md)). | Locked for v1.0 |
| 2 | **App Store Category (`Lifestyle` vs. `Health & Fitness`)** | **Decided (`2026-11-24`)** | Primary = **`Lifestyle`** (Optional Secondary = **`Reference`**); **Regulated Medical Device Status = `No`**. Positions Mali Ritam accurately as a calm personal daily log and reduces Guideline 1.4.1 / 5.1.1(ix) medical-app review risk. | Locked for v1.0 (App Store Connect Phase 2) |
| 3 | **Apple Developer Enrollment (`Individual` vs. `Legal Entity`) & EU DSA Trader Address** | **Decided (`2026-11-24`)** | **`Individual`** (`$99/yr` in Phase 2), using a **P.O. Box + dedicated support email and phone** for EU Digital Services Act (DSA) Trader display so personal home details never appear publicly on the EU App Store. *(Because the Product Owner currently has **only an iPad + iPhone and no MacBook**, Phase 2 TestFlight uploads will run 100% Mac-free via **GitHub Actions `macos-26` + App Store Connect API Key** generated in iPad Safari rather than Xcode Cloud, which requires a Mac once for initial setup.)* | Locked for Phase 2 TestFlight enrollment |
| 4 | **App Name Reservation & Trademark Check** | **Pending Founder Call** | Reserve `Mali Ritam` / `Little Rhythm` in App Store Connect from iPad Safari as soon as Developer enrollment completes and run a quick trademark/store search in Serbia & EU before buying final domains (`maliritam.rs` / `littlerhythm.app`). | Phase 2 (after enrollment) |
| 5 | **Pricing & Monetization Rollout** | **Decided (`ADR-016`)** | **v1.0 ships 100% free** (zero StoreKit IAP UI, zero unused entitlements). Paid `Mali Ritam Pro` one-time Family-Shareable unlock is parked for v1.1 (verify Serbian banking/tax setup + Apple Small Business Program 15% rate before v1.1). | Locked for v1.0; revisit pre-v1.1 |
| 6 | **Privacy Policy & Support Legal Review** | **Pending Founder Call** | Draft bilingual policy & static HTML exist in [`ios/PRIVACY_AND_APP_STORE_PACK.md`](../ios/PRIVACY_AND_APP_STORE_PACK.md). Before public App Store release, have a lawyer review it against **Serbian ZZPL** and **GDPR** (including support-email data-recipient notices) and publish on HTTPS with a dedicated support alias. | Before Phase 4 public App Store submission |

## Active Hardware Constraint (`iPad + iPhone Only` — No MacBook)

- **Current Founder Devices:** **iPad + iPhone only** (MacBook is broken / unavailable).
- **Rule for AI Agents:** Never ask the Product Owner to run macOS terminal/Xcode commands or USB-cable installs. All code verification runs in Linux devboxes (`$0` via `./scripts/setup-linux-swift.sh` + `./scripts/check.sh`) or cloud CI, and physical iPhone testing will run via **Mac-free GitHub Actions -> TestFlight** once Phase 2 enrollment starts.

## Upcoming Platform Compliance Dates (Track Monthly)

- **Nov 16, 2026 -> Jan 12, 2027:** Answer App Store Connect's two new Age Rating descriptors (*Shared Location* = `No`, *Dating and Relationships* = `No`).
- **Early 2027:** Regulated Medical Device Status enforcement deadline for existing apps in EEA/UK/US (new apps declare on submission; select `No`).
- **April 2027:** iOS 27 SDK becomes mandatory for App Store uploads (track via manual `.github/workflows/xcode27-readiness.yml`).
