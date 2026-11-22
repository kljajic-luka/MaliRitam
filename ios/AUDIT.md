# M0 Read-Only Audit: Legacy Next.js Prototype

**Date:** 2026-11-21
**Scope:** Read-only inventory of `/Users/kljaja01/Desktop/mali-ritam` before bootstrapping `/Users/kljaja01/Desktop/mali-ritam/ios/`.
**Git Baseline:** `6bd3835` (`Initial commit from Create Next App`) plus uncommitted local working tree changes (`src/`, `lib/`, `public/`, `tests/`, `package.json`, `next.config.ts`).

## Audit Boundaries Observed
- **Zero legacy files modified, deleted, or committed.**
- **Zero secrets read or printed** (`.env.local` was not opened or logged).
- **Zero live database or production API endpoints queried or exercised.**

## Verified Legacy Blockers (Why Public Release Rebuilds Cleanly)
1. **Default PIN & unauthenticated household reads:**
   - `src/lib/cloud-sync.ts` defines `DEFAULT_PARENT_PIN = "2026"`.
   - `src/app/api/family-state/route.ts` serves household state in `GET` from a query parameter (`householdId` defaulting to `DEFAULT_HOUSEHOLD_ID`) without per-adult user authentication.
2. **Clinical / health reassurance & adequacy inferences:**
   - `src/lib/science-engine.ts` (`computeReassuranceSnapshot`) evaluates wet diapers, feed counts, and sleep totals against age benchmarks and emits adequacy statements (e.g., *"Hidratacija je sasvim na mestu"*, *"siguran dokaz da dobija dovoljno mleka"*, and wake-window labels). This creates clinical liability and Apple App Review Guideline 1.4.1 risk, especially under sparse logging.
3. **Gender-specific & single-baby assumptions:**
   - `src/lib/science-engine.ts` (`buildFamilyPostcardText` and status strings) and `src/lib/micro-messages.ts` use masculine grammar (*"spavao je"*, *"našeg dečaka"*, *"Utonuo je"*) and require `birthDate` / `name` in `BabyProfile` (`src/types/baby.ts`).
4. **Third-party documentary references & non-MVP scope:**
   - `src/lib/science-engine.ts` and `src/lib/micro-messages.ts` attribute insights to Netflix's *"Babies"* documentary.
   - `src/types/baby.ts`, `src/components/CareTherapySection.tsx`, and `src/app/api/care-therapy/route.ts` introduce care/therapy item tracking (`CareTherapyState`), which is out of scope for the v1.0 local core.

## What Was Conceptually Referenced vs. Replaced
- **Conceptually referenced:**
  - Serbian 3-form pluralization pattern (`one` / `few` / `many` in `src/lib/serbian.ts`), reimplemented cleanly in Swift inside `LittleRhythmCore`.
  - Warm day/night visual naming (`Jutarnji lan` / `Noćni mir` seen in `src/components/MaliRitamApp.tsx`).
- **Replaced completely in `ios/`:**
  - Storage, concurrency, validation, formatting, copy, data model, privacy boundaries, and UI architecture are built from scratch in native Swift 6 (`LittleRhythmCore`) and planned SwiftUI (`LittleRhythmApp`), with zero web/Next.js/Neon code reused.
