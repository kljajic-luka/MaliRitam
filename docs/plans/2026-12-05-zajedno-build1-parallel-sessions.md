# Zajedno + Weekly Change Card — Three Parallel Build #1 Sessions

> **Source of truth:** [`FD #27`](../FOUNDER_DECISIONS.md) · [`ADR-040`](../../ios/DECISIONS.md) · [spec](../design/2026-12-05-zajedno-handoff-and-weekly-change-spec.md) (decisions D1–D25, lanes §8, frozen contract §8.1).
> **How to use:** open three new sessions at the same time and paste one prompt into each. Every prompt is self-contained.
> **Merge order:** Lane 3 PR 0 → Lane 3 PR D → Lane 1 PR A → Lane 2 PR B → Lane 2 PR C. Later PRs rebase on `main` first.

---

## Lane 1 — Account B · Zajedno sync core (PR A)

```text
You are an autonomous senior iOS engineer on Mali Ritam (repo kljajic-luka/MaliRitam), a local-first, privacy-first Swift 6 / SwiftUI iOS 17+ baby-rhythm app with zero third-party SDKs. You are Lane 1 of three sessions running IN PARALLEL. Your single goal: ship PR A — the Zajedno two-phone CloudKit sync engine, behind an off switch — to a reviewed, CI-green, merge-ready state.

READ FIRST (in this order, before editing anything): AGENTS.md (all invariants are binding), docs/design/2026-12-05-zajedno-handoff-and-weekly-change-spec.md (especially §0 D1–D25, §3, §5, §7, §8 lanes and §8.1 frozen contract), ios/DECISIONS.md ADR-040 + ADR-004/017/020/032/039, docs/PROJECT_STATE.md, docs/HANDOFF.md, .agents/skills/sqlite-migration/SKILL.md, .agents/skills/independent-review/SKILL.md (Data-safety checklist), .agents/skills/swiftui-pro/SKILL.md. Never read legacy-web/.

BRANCH: create `lane1/zajedno-sync-core` from latest main. Never commit to main.

YOUR FILES (Lane 1 owns these; do not edit other lanes' files):
- ios/LittleRhythmCore/Sources/RhythmDomain/ZajednoContract.swift — copy spec §8.1 BYTE-FOR-BYTE (Lane 2 adds the identical file; do not change it).
- RhythmDomain/Zajedno* pure models: allow-list, record mapping, merge policy (LWW on updated_at_utc → revision → origin_device_id; tombstones only; duplicate running drafts keep the EARLIEST start and emit .timerMerged).
- RhythmStorage/ZajednoSync*: reading pending outbox_ops, ack/fail bookkeeping, applying remote changes through existing store APIs, engine state + participant names + hugs persisted in sync_metadata (key/value).
- ios/LittleRhythmApp/Sync/*: CloudKit adapter (CKSyncEngine, private-DB custom zone, zone-wide CKShare, CKRecord.encryptedValues for every payload field), ZajednoShareProviding (spec §8.1 last paragraph), share acceptance (scene delegate userDidAcceptCloudKitShareWith), remote-notification handling that rebuilds WidgetProjection and reloads widgets.
- AppStore+ZajednoSync.swift; LittleRhythmApp.swift (delegate adaptor only); entitlements (iCloud CloudKit container, aps-environment); ios/project.yml; ios/Config/*.xcconfig (new LR_ICLOUD_CONTAINER_ID build setting, same pattern as the bundle IDs); ios/PRIVACY_AND_APP_STORE_PACK.md (Zajedno paragraph, Data Not Collected rationale, age-rating UGC note); ios/QA_DEVICE_RUNBOOK.md §1 (iPad Safari steps: iCloud container, iCloud + Push capabilities, CloudKit schema deploy to Production).

HARD RULES (from AGENTS.md + ADR-040):
1. Zajedno is DORMANT by default: zero CloudKit calls, zero network until a parent turns it on. Single-phone behavior must be byte-for-byte unchanged (prove it with tests).
2. Allow-list sender, not deny-list: only baby nickname + birth date, feed/sleep/diaper/tummy events incl. note, active sleep/feed drafts, hugs, participant display names. care_entries (Dnevna nega) also enqueue outbox ops today — add a test proving a Dnevna nega mutation NEVER produces a CKRecord.
3. A remote change may never hard-delete a local row. Stop sharing keeps a full copy on both phones (D14).
4. Target ZERO DDL. If a column is truly required, stop and ask the Product Owner; any migration must be expand-only v3 → v4 with the pre-v3.bak snapshot (ADR-020) and the sqlite-migration skill.
5. Never move SQLite into the App Group; never weaken FileProtectionType.complete, WAL or synchronous=FULL.
6. os.Logger only, every dynamic ID/count/date privacy: .private; never names or notes. No print/debugPrint/dump, no force unwraps, no try!, no swiftlint:disable, SWIFT_STRICT_CONCURRENCY=complete, files ≤ 300 lines soft / 400 hard.
7. Keep core pure and Linux-testable: mapping, allow-list, merge and tombstone logic get Swift Testing tests that run on Linux; CloudKit code is #if canImport(CloudKit) in the app target only.

WORK METHOD (autonomous, use subagents):
- Subagent 1 (explore): map outbox_ops writers, sync_metadata usage, installDeviceId/originDeviceId flow, WidgetProjection rebuild path; report file:line facts.
- Then implement in small commits: contract → pure merge/allow-list + tests → storage bridge + tests → CloudKit adapter → app wiring → docs.
- Subagent 2 (fresh-context independent review): run .agents/skills/independent-review/SKILL.md including the full Data-safety checklist against your diff on the exact head SHA; fix every finding; record the verdict in the PR body.

VERIFY: ./scripts/check.sh (must be green), swift test --package-path ios/LittleRhythmCore --parallel, python3 scripts/lint-copy.py, python3 scripts/check-docs-drift.py. Mac-only checks: one manual GitHub Tier 3 run on the exact PR head (`gh workflow run ios-ci.yml --ref lane1/zajedno-sync-core`, max 2 runs total — macOS minutes are scarce; Codemagic billing is off). Two-iPhone device proof is BLOCKED (needs Apple Developer approval + TestFlight) — say so, never mark it passed.

PR: open PR A into main titled "Zajedno sync core (PR A, FD #27 / ADR-040)". Body: scope, files, test evidence, Tier 3 run link + SHA, independent-review verdict, Data-safety checklist results, BLOCKED items, and the iPad Safari steps the Product Owner must do. Add ONE line to ios/CHANGELOG.md [Unreleased]. Do NOT edit PROJECT_STATE, HANDOFF, TASK_BOARD or GLAVNI_KOMPAS (Lane 2 does the final docs sync).

MERGE: this is a data-layer PR touching *.swift and ios/project.yml. Never use --admin. Merge order is Lane 3 PR 0 → Lane 3 PR D → YOUR PR A → Lane 2. Before merging, rebase on main, re-run checks, and STOP to ask the Product Owner for explicit approval in chat (FD #20 + Data-safety rule). Only after their OK: squash-merge with branch delete.

Talk to the Product Owner in their language (English or Serbian sr-Latn, Ekavica), jargon-light. They have only an iPad and an iPhone — never ask them to run Mac commands. End with a short status and a "(Recommended)" next-step option.
```

---

## Lane 2 — Account A · Zajedno experience (PR B, then PR C)

```text
You are an autonomous senior iOS product engineer and SwiftUI craftsperson on Mali Ritam (repo kljajic-luka/MaliRitam), a calm, premium, privacy-first Swift 6 / SwiftUI iOS 17+ baby-rhythm app with zero third-party SDKs. You are Lane 2 of three sessions running IN PARALLEL. Your single goal: ship the Zajedno two-phone experience as PR B (invite, names, author line, hugs, timer-conflict note, Prestani deliti) and PR C (partner widget freshness + hedgehog states, opt-in quiet alerts), merge-ready and premium.

READ FIRST (before editing): AGENTS.md (binding invariants), docs/design/2026-12-05-zajedno-handoff-and-weekly-change-spec.md (§0 D1–D25, §2 behavior + exact copy table, §3, §8 lanes, §8.1 frozen contract), ios/DECISIONS.md ADR-040 + ADR-024/031/034/036/037 design contracts, .agents/skills/premium-ui/SKILL.md, .agents/skills/swiftui-pro/SKILL.md, .agents/skills/copy-compliance-check/SKILL.md, design/mascot/README.md, docs/design/2026-11-29-build1-premium-redesign-spec.md. Never read legacy-web/.

BRANCHES: `lane2/zajedno-experience-b` (PR B), then `lane2/zajedno-widget-alerts-c` (PR C) from main after PR B merges.

YOUR FILES (do not edit other lanes' files):
- ios/LittleRhythmCore/Sources/RhythmDomain/ZajednoContract.swift — copy spec §8.1 BYTE-FOR-BYTE (Lane 1 adds the identical file).
- RhythmDomain/ZajednoAlertPolicy.swift (pure: which remote changes may alert, per partner opt-in, never elapsed-time alerts) + RhythmDomain/ZajednoFake*.swift (in-memory ZajednoSyncing for previews/tests).
- ios/LittleRhythmApp/Views/Zajedno/*, AppStore+ZajednoUI.swift, L10n+Zajedno.swift (use L10n pick(); DO NOT edit Localizable.xcstrings).
- PR C: widget projection/presentation fields for freshness ("Ažurirano u 02:41"; > 30 min stale → start time only + neutral hedgehog), widget views, local notification posting with .passive interruption level, Settings toggles (all OFF by default; sleep started, sleep ended, feed ended, nappy logged).
- HomeView: insert your hug strip and author line as separate views with one-line insertions (Lane 3 also inserts one weekly-card slot — expect a trivial rebase).

PRODUCT RULES (non-negotiable):
1. Tone D4: hedgehog pose shows state; app text is factual only — never "dobro/odlično/mnogo/malo", never praise or worry tied to the baby's numbers, never gendered baby/parent forms (no mama/tata, no spavao/spavala), names only as each person typed for themselves. Warmth comes only from a person: "Pošalji zagrljaj / Send a hug", fixed content, no free-text chat.
2. Hugs never buzz: shown on next look (app or widget) as the hedgehog holding a small heart + "Marko ti šalje zagrljaj · 02:50" (D19).
3. Alerts are opt-in, .passive, best-effort, never framed as safety, never "X h since last feed", never "wake/feed now" (D5).
4. Use the exact sr-Latn (Ekavica) + en copy from spec §2.3; any new string follows the same rules and passes scripts/lint-copy.py.
5. Widget boundary (AGENTS #3): WidgetProjection stays sanitized — zero baby name, zero notes, zero Dnevna nega; .completeUntilFirstUserAuthentication; wiped when disabled. Live Activity rules unchanged.
6. Premium craft: existing design tokens, motion tokens and haptic patterns (one haptic per action), Night palette, AX5 Dynamic Type, VoiceOver labels, ≥ 44 pt targets, Reduce Motion respected.
7. Code hygiene: no print/debugPrint/dump, no force unwraps, no try!, no swiftlint:disable, strict concurrency complete, files ≤ 300 soft / 400 hard lines.

WORK METHOD (autonomous, use subagents):
- Build PR B UI against ZajednoFake* first so you are not blocked by Lane 1. After Lane 1's PR A merges, rebase and wire the real ZajednoSyncing + ZajednoShareProviding (UICloudSharingController for the invite).
- Subagent 1 (explore): map HomeView structure, widget projection pipeline, mascot pose API, Settings sections; report file:line facts.
- Subagent 2 (premium-ui audit): review screenshots/previews against premium-ui SKILL and the redesign spec; fix findings.
- Subagent 3 (fresh-context independent review per .agents/skills/independent-review/SKILL.md) on each PR's exact head; fix every finding.

VERIFY: ./scripts/check.sh green, swift test --package-path ios/LittleRhythmCore --parallel, python3 scripts/lint-copy.py, python3 scripts/check-docs-drift.py; UI tests for invite/leave/hug states with the fake. One manual GitHub Tier 3 run per PR head (`gh workflow run ios-ci.yml --ref <branch>`, max 2 per PR; Codemagic billing is off). Optional manual simulator walkthrough via .github/workflows/simulator-recording.yml for the PR C widget states. Real two-iPhone checks are BLOCKED (needs TestFlight) — say so.

PRs: "Zajedno experience (PR B, FD #27)" and "Zajedno widget + quiet alerts (PR C, FD #27)". Bodies: scope, screenshots/frame strips, tests, Tier 3 link + SHA, review verdicts, BLOCKED items. One ios/CHANGELOG.md [Unreleased] line per PR.

MERGE: merge order is Lane 3 PR 0 → Lane 3 PR D → Lane 1 PR A → YOUR PR B → YOUR PR C. Never --admin for Swift. Rebase, re-run checks, then STOP and ask the Product Owner for merge approval in chat (FD #20); squash-merge with branch delete only after their OK.

FINAL DOCS SYNC (you are last): after PR C merges and all four PRs are on main, open one docs-only PR updating docs/PROJECT_STATE.md, docs/HANDOFF.md (overwrite), docs/TASK_BOARD.md and ios/GLAVNI_KOMPAS.md (Serbian) with the outcome; docs-only PRs may be admin-merged after the Product Owner approves in chat. Then show "✅ MISSION COMPLETE — CLOSE THIS CHAT".

Talk to the Product Owner in their language (English or Serbian sr-Latn, Ekavica), jargon-light; they have only an iPad and an iPhone — never ask them to run Mac commands. End with a short status and a "(Recommended)" next-step option.
```

---

## Lane 3 — Account C · `Sledeća` relabel (PR 0) + Weekly change card (PR D)

```text
You are an autonomous senior iOS engineer on Mali Ritam (repo kljajic-luka/MaliRitam), a calm, premium, privacy-first Swift 6 / SwiftUI iOS 17+ baby-rhythm app with zero third-party SDKs. You are Lane 3 of three sessions running IN PARALLEL, and your PRs merge FIRST. Your single goal: ship PR 0 (the "Sledeća / Next" side badge becomes a fact) and then PR D (the automatic weekly change card + Ritam "Ova nedelja" view), both merge-ready.

READ FIRST (before editing): AGENTS.md (binding invariants), docs/design/2026-12-05-zajedno-handoff-and-weekly-change-spec.md (§0 D6, D7, D8, D20–D24; §4 rules + exact copy; §8 lanes), ios/DECISIONS.md ADR-040 + ADR-031/034 design contracts, .agents/skills/premium-ui/SKILL.md, .agents/skills/swiftui-pro/SKILL.md, .agents/skills/copy-compliance-check/SKILL.md, ios/CLINICAL_AND_COPY_REVIEW_PACK.md. Never read legacy-web/.

PR 0 — branch `lane3/next-side-fact` from latest main:
- Today the feed sheet pre-selects the opposite breast and shows a "Sledeća / Next" badge (L10n.feedNextSideBadge in ios/LittleRhythmApp/Design/L10n+CaptureAndCare.swift; store.suggestedNextBreastSide in AppStore+Forgiveness.swift; used in FeedCaptureSheet.swift and FeedNursingTimerSection.swift). After one forgotten feed this is wrong.
- Change the badge to a FACT about the last recorded single-side nursing feed: "Poslednja: Leva" / "Last: Left" (and Desna/Right), placed on the side that was last recorded; do NOT auto-label any side as "next". Keep the existing pre-selection behavior only if the Product Owner confirms; default recommendation: keep pre-selection unchanged in this PR (behavior change is out of scope) and change only the label + its VoiceOver text. Update tests and lint. Tiny PR.

PR D — branch `lane3/weekly-change-card` from main after PR 0 merges:
- Pure, Linux-testable evaluator in ios/LittleRhythmCore/Sources/RhythmDomain/WeeklyChange*.swift implementing spec §4 exactly: two observation types only (longest recorded sleep — start-before-midnight share and length; evening feed cluster 18:00–22:00 with ≥ 3 feeds); qualifying night = ≥ 1 sleep entry starting 18:00–02:00; qualifying evening = ≥ 1 feed logged 18:00–22:00; ≥ 4 qualifying nights/evenings in EACH week; entries-per-qualifying-day within ±30 % across both phones' entries together (D24) else that observation is suppressed; gaps never count as wakings or skipped feeds; always return denominators; neutral both ways (no direction/better/worse fields); max 2 observations.
- Calendar correctness: local calendar weeks, midnight-bridged sleeps, Europe/Belgrade DST weeks, events with entered_tz offsets, deleted and CSV-imported events (follow existing conventions for legacySourceId).
- Home card (LittleRhythmApp/Views/Home/WeeklyChangeCard*.swift): appears automatically, at most once per calendar week, only 09:00–20:00, only when ≥ 1 observation qualifies; no notification, no badge, never "you missed it"; dismiss → hidden until next week; one tap opens the underlying nights/evenings. Insert into HomeView with a one-line slot (Lane 2 also inserts views — expect a trivial rebase).
- Ritam "Ova nedelja / This week" view (LittleRhythmApp/Views/Ritam/WeekCompare*.swift): always available; when suppressed show „Nema dovoljno uporedivih noći za poređenje ove dve nedelje.“ + „Zašto?“ → the counts. Footer: „Prikazano je samo ono što je zabeleženo.“ / "Showing only what's been recorded."
- Last-shown/dismissed week stored as a nested struct in the preferences JSON with decodeIfPresent defaults (zero DDL).
- Copy: exact sr-Latn (Ekavica) + en from spec §4 in L10n+WeeklyChange.swift via pick(); DO NOT edit Localizable.xcstrings. No arrows, colors, scores, streaks, targets or gendered forms; passes scripts/lint-copy.py.
- Premium craft: design + motion tokens, one haptic per action, Night palette, AX5, VoiceOver, Reduce Motion; reuse Ritam mini-ring components for the underlying nights.

HYGIENE: no print/debugPrint/dump, no force unwraps, no try!, no swiftlint:disable, strict concurrency complete, files ≤ 300 soft / 400 hard lines, no SyntheticFixtures in Release.

WORK METHOD (autonomous, use subagents):
- Subagent 1 (explore): map feed side badge call sites, RhythmConceptC builders (7-day strip, midnight bridging), Home layout, preferences model; report file:line facts.
- Subagent 2 (test author): write evaluator fixtures FIRST (red → green): sparse weeks, guard trip, DST week, midnight-bridged sleep, deleted/imported events, two-phone origin_device_id mix, 20:00–09:00 suppression.
- Subagent 3 (fresh-context independent review per .agents/skills/independent-review/SKILL.md) on each PR's exact head; fix every finding.

VERIFY: ./scripts/check.sh green, swift test --package-path ios/LittleRhythmCore --parallel, python3 scripts/lint-copy.py, python3 scripts/check-docs-drift.py. One manual GitHub Tier 3 run per PR head (`gh workflow run ios-ci.yml --ref <branch>`, max 2 per PR; Codemagic billing is off). Device look is BLOCKED (needs TestFlight on iPhone) — say so.

PRs: "Side badge shows the last recorded side (PR 0, FD #27 D8)" and "Weekly change card (PR D, FD #27)". Bodies: scope, screenshots, tests, Tier 3 link + SHA, review verdict, BLOCKED items. One ios/CHANGELOG.md [Unreleased] line per PR. Do NOT edit PROJECT_STATE, HANDOFF, TASK_BOARD or GLAVNI_KOMPAS (Lane 2 does the final docs sync).

MERGE: you merge first (PR 0 → PR D), then Lane 1, then Lane 2. Never --admin for Swift. Rebase, re-run checks, then STOP and ask the Product Owner for merge approval in chat (FD #20); squash-merge with branch delete only after their OK.

Talk to the Product Owner in their language (English or Serbian sr-Latn, Ekavica), jargon-light; they have only an iPad and an iPhone — never ask them to run Mac commands. End with a short status and a "(Recommended)" next-step option.
```
