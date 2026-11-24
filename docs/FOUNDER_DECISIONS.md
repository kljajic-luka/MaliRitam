# Mali Ritam / Little Rhythm — Founder Decisions (Human-Only Calls)

> **Rule for AI agents:** Never silently decide or change any item below. Ask the Product Owner before writing code, metadata, or legal copy that depends on an open decision.
> **Strategic Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **App Store & Privacy Pack:** [`ios/PRIVACY_AND_APP_STORE_PACK.md`](../ios/PRIVACY_AND_APP_STORE_PACK.md)

**Last Updated (UTC):** `2026-11-23`

| # | Decision | Status | Current Call / Trade-Offs | When Needed |
|---|---|---|---|---|
| 1 | **v1.0 Scope, Languages & 3 a.m. UX Lock** | **Decided (`2026-11-23`)** | Strictly `sr-Latn` (Ekavica) + `en` in-app; `English (U.K.)` (`en-GB`) primary App Store Connect metadata (do not put Serbian text under Croatian `hr`); **no** Serbian Cyrillic in v1.0; **no** Face ID app lock in v1.0 (device passcode + `FileProtectionType.complete` + app-switcher blur preserve 3 a.m. speed); **no** CloudKit/iCloud storage of infant/therapy data (Guideline 5.1.3(ii), [`ADR-016`](../ios/DECISIONS.md)). | Locked for v1.0 |
| 2 | **App Store Category (`Lifestyle` vs. `Health & Fitness`)** | **Pending Founder Call** | `Health & Fitness` or `Medical` triggers Apple's **Regulated Medical Device Status** declaration (EEA/UK/US — required for new apps now and all existing apps by early 2027) and heightens Guideline 1.4.1 / 5.1.1(ix) healthcare scrutiny. Positioning as a personal daily log in **Lifestyle** reduces medical-app review risk (still declare Regulated Medical Device Status = `No` if prompted). | Before creating App Store Connect record (Phase 2) |
| 3 | **Apple Developer Enrollment (`Individual` vs. `Legal Entity`) & EU DSA Trader Address** | **Pending Founder Call** | Annual cost is `$99/yr` (includes 25 hrs/mo Xcode Cloud). **Risks of Individual enrollment:** (a) Guideline 5.1.1(ix) prefers legal entities for healthcare-adjacent apps, and (b) **EU Digital Services Act (DSA)** trader status publicly displays trader contact details on the EU App Store. A sole proprietorship / company requires a D-U-N-S number (allow 2–4 weeks) and a non-home business/support address. | Before Phase 2 TestFlight enrollment |
| 4 | **App Name Reservation & Trademark Check** | **Pending Founder Call** | Reserve `Mali Ritam` / `Little Rhythm` in App Store Connect as soon as Developer enrollment completes and run a quick trademark/store search in Serbia & EU before buying final domains (`maliritam.rs` / `littlerhythm.app`). | Phase 2 (after enrollment) |
| 5 | **Pricing & Monetization Rollout** | **Decided (`ADR-016`)** | **v1.0 ships 100% free** (zero StoreKit IAP UI, zero unused entitlements). Paid `Mali Ritam Pro` one-time Family-Shareable unlock is parked for v1.1 (verify Serbian banking/tax setup + Apple Small Business Program 15% rate before v1.1). | Locked for v1.0; revisit pre-v1.1 |
| 6 | **Privacy Policy & Support Legal Review** | **Pending Founder Call** | Draft bilingual policy & static HTML exist in [`ios/PRIVACY_AND_APP_STORE_PACK.md`](../ios/PRIVACY_AND_APP_STORE_PACK.md). Before public App Store release, have a lawyer review it against **Serbian ZZPL** and **GDPR** (including support-email data-recipient notices) and publish on HTTPS with a dedicated support alias. | Before Phase 4 public App Store submission |

## Upcoming Platform Compliance Dates (Track Monthly)

- **Nov 16, 2026 -> Jan 12, 2027:** Answer App Store Connect's two new Age Rating descriptors (*Shared Location* = `No`, *Dating and Relationships* = `No`).
- **Early 2027:** Regulated Medical Device Status enforcement deadline for existing apps in EEA/UK/US (new apps declare on submission; select `No`).
- **April 2027:** iOS 27 SDK becomes mandatory for App Store uploads (track via manual `.github/workflows/xcode27-readiness.yml`).
