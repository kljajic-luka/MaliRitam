# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md)

- **2026-12-04 · Account A · UX appeal mission complete (PR-1 through PR-7):** All 10 agreed pre-TestFlight UX-appeal items (`FD #26`) are landed before Build #1:
  - **PR-1 (`#143`, `aca3ac0`):** Pro 3-pillar scope + pre-Build-#1 timing (`FD #26`). **0m** macOS.
  - **PR-2 (`#144`, `4a44171`):** Zapisi tour scroll fix, bolder inactive tab labels, warm English copy. **5m 15s** macOS ([Tier 3 run 47294916324](https://github.com/kljajic-luka/MaliRitam/actions/runs/47294916324)).
  - **Walkthrough 1 ([run 47296595803](https://github.com/kljajic-luka/MaliRitam/actions/runs/47296595803)):** **7m 23s** macOS. Captured Day+Night seeded day-two Ritam (Product Owner reviewed and kept ring as-is — **Item 7 closed, no PR-6 needed**).
  - **PR-3 (`#145`, `9069045`):** Specific feed/diaper quick capture, welcome feeding choice + CSV import link, follow-up Zapisi frame check. **4m 59s** macOS ([Tier 3 run 47298066059](https://github.com/kljajic-luka/MaliRitam/actions/runs/47298066059)).
  - **PR-4 (`#146`, `57e061f`):** Nominative postcards with longest-sleep highlight, visual-first postcard sheet, simplified Za smenu. **6m 01s** macOS ([Tier 3 run 47305792271](https://github.com/kljajic-luka/MaliRitam/actions/runs/47305792271)).
  - **PR-5 (`#147`, `a82eae3`):** Calm first-day empty Home (Item 4) + shared single-row scrolling `RitamTabHeader` across all 4 tabs, Variant A (`Za smenu` inside `"⋯"`) after FD #24 mockup approval (Item 5). **8m 58s** macOS total ([failed 47343238636](https://github.com/kljajic-luka/MaliRitam/actions/runs/47343238636) `3m 50s` caught stale `CoreTestRunner` token; [green 47344671313](https://github.com/kljajic-luka/MaliRitam/actions/runs/47344671313) `5m 08s` on `f307ab0`).
  - **Walkthrough 2 ([run 47346720246](https://github.com/kljajic-luka/MaliRitam/actions/runs/47346720246)):** **14m 05s** macOS (`scope=full`, `include_existing=false`) — **5/5 full journeys passed (exit 0)**, including Zapisi returning to `Sve`, calm empty Home, and shared headers on all 4 tabs.
  - **PR-7 (`#148`, site-only, Item 8b):** Refreshed `site/assets/screens/*.png` (`750 × 1630`) from Walkthrough Run 2 real Build #1 Simulator captures, updated `site/index.html` alt text and `site/README.md`, verified with `scripts/check-site.py` and `./scripts/check.sh`. **0m** macOS.
  - **Mission total macOS runner time:** **46m 41s** across 5 Tier 3 runs + 2 Walkthrough runs (`0` DDL, `0` new preference fields, `0` privacy/storage changes).
- **Proofreader queue:** Serbian copy flags from PR-3 and PR-4 are recorded in [`ios/CLINICAL_AND_COPY_REVIEW_PACK.md` §5.3](../ios/CLINICAL_AND_COPY_REVIEW_PACK.md#53-pregled-lektora-za-srpski-jezik-serbian-language-editor-sign-off--not-run); PR-5 and PR-7 added zero new in-app Serbian strings.
- **Site screenshots caveat:** each `*-en.png` is currently the same Serbian (`sr-Latn`) Simulator capture as its `*-sr.png` twin; record an English walkthrough and swap the `*-en.png` files when one exists.
- **Deferred Swift cleanup (no Swift PR was open during PR-7, so nothing was changed):** `L10n.handoffRecentTitle` in `ios/LittleRhythmApp/Design/L10n+SheetsAndSettings.swift` has no call sites, and its catalog key `handoff.recent.title` in `Localizable.xcstrings` has no Swift reference either. Remove both in the next Swift PR and re-run `python3 scripts/lint-copy.py` (key parity).
- **Local Xcode, Simulator, and physical iPhone verification:** **BLOCKED (no Mac — iPad/iPhone only)** / **BLOCKED (needs TestFlight on iPhone)**.

## Next

**TestFlight Build #1 (`v1.0.0-beta.1`):** Once Apple Developer Program approval arrives, complete iPad Safari setup (`ios/QA_DEVICE_RUNBOOK.md` §1: App Name, Bundle IDs/App Group, `App Manager` API key, 7 GitHub Secrets, custom domain/mailbox check), cut `v1.0.0-beta.1` via `./scripts/release.sh`, and run `.github/workflows/testflight-upload.yml` for the Founder iPhone pass (`docs/pilot/FOUNDER_IPHONE_SCRIPT.md` + `docs/plans/2026-12-01-r10-founder-iphone-checklist.md`).
