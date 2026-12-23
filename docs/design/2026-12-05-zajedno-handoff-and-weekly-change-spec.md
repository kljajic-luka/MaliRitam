# Zajedno (two-phone shared handoff) + Weekly change card — Spec

> **Status:** DRAFT v2 — decided interactively with the Product Owner (`2026-12-05`). Becomes binding when recorded as **`FD #27`** + an ADR.
> **Changes on approval:** partner sync moves from `v1.1` Pro (`FD #26`, `ADR-022`) into **TestFlight Build #1** and its two-phone base becomes **free**; Pro keeps extras. Build #1 freeze (`FD #13`, `FD #22`) is lifted for this scope only.
> **Related:** [`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`](../../ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md) §7 exclusion matrix · [`2026-11-29-delight-and-visual-direction.md`](2026-11-29-delight-and-visual-direction.md) · [`../pilot/PILOT_KIT.md`](../pilot/PILOT_KIT.md)

## 0. Decisions (Product Owner, `2026-12-05`)

| # | Topic | Decision |
|---|---|---|
| D1 | What to build | **Zajedno** (shared handoff) first, **weekly change card** second |
| D2 | When | **Inside TestFlight Build #1** (accepts a TestFlight slip; sync is a data-layer change → D4 data-safety review) |
| D3 | Price | **Two phones free in v1.0**; Pro (`v1.1`) adds extras: read-only grandparent viewer, more phones, extra styles |
| D4 | Tone | **Cozy facts + human hugs:** hedgehog pose shows the state; app text is factual; warmth/praise only from a person (`Pošalji zagrljaj`) |
| D5 | Partner alerts | **Off by default; partner opts in per event type; quiet delivery; never "X h since…" alerts** |
| D6 | Sparse weeks | **Don't compare, explain on tap** (rules in §5) |
| D7 | Weekly card trigger | **Automatic and rare:** appears by itself, zero taps or chores for the parent; dial down if it ever feels like a drag |
| D8 | `Sledeća / Next` side badge | **Relabel before Build #1** to a fact (`Poslednja: Leva / Last: Left`) — own small Swift PR |
| D9 | Partner role | **Both log, equal**; "who logged it" shown quietly (`Marko · 02:41`) |
| D10 | Simultaneous timers | **Keep earliest start, say so** (`„San je već pokrenut na drugom telefonu u 03:04.“`); nothing lost |
| D11 | Invite | **Apple iCloud share link** via Messages / Viber / WhatsApp; both phones need iCloud |
| D12 | Shared data | **Nickname (if entered) + birth date + all feed / sleep / nappy / tummy history** |
| D13 | Entry notes | **Shared** (feed / sleep / nappy notes); `Dnevna nega` never leaves the phone |
| D14 | `Prestani deliti` | **Both phones keep a full copy;** sharing stops, nothing deleted |
| D15 | Widget freshness | **`Ažurirano u 02:41`;** > 30 min stale → start time only (`Spava od 21:15`) + neutral hedgehog |
| D16 | Delivery | **Spike → PR A → PR B → PR C** (§6); `Sledeća` relabel first |
| D17 | Test phones | **Founder's iPhone + partner's iPhone** (two Apple IDs, TestFlight) |
| D18 | Pilot | **Partners invited too** (≤ 10 of 30 TestFlight seats); sharing off until a family turns it on |
| D19 | Hug delivery | **Quiet, shown on next look** (app or widget), never buzzes |
| D20 | Weekly card placement | **Home card, max 1× / week, 09:00–20:00, only when a real comparison exists;** no notification, no badge; dismissed → stays readable in `Ritam` |
| D21 | Hard weeks | **Neutral both ways:** same tone, no arrows, colors or better/worse |
| D22 | Card + partner | **Both phones** show the same card from shared history |
| D23 | Card content (Build #1) | **Longest recorded sleep stretch** + **evening feed cluster** only; no bottle amounts, no feeds-per-day |
| D24 | Logging-change bias | **±30 % entries-per-day guard computed over both phones together + always show counts;** the pilot tests whether parents still mistake logging changes for baby changes |
| D25 | Execution | **Three parallel sessions, one lane each, own PRs** (§9); autonomous with subagents; Swift merges still need a green GitHub Tier 3 run on the exact head + Product Owner OK in chat (`FD #20`); PR A also needs the D4 data-safety review + explicit PO approval |

## 1. Problem

At night one parent holds the baby; the other wonders "is everything OK, should I get up, when did they last eat?" Today that costs a text, a question, or waking someone. Mali Ritam already has the facts on one phone. Zajedno puts the same facts on the second phone — calmly, without judging anyone. The weekly card then gives both parents the same picture of the week without anyone having to explain it.

**Non-goals:** monitoring or safety alerts, grading the baby or the parents, predictions, Android partners (`v2.0`, `ADR-016`), grandparent viewer (Pro, `v1.1`).

## 2. Zajedno — behavior

### 2.1 Setup and leaving

1. `Podešavanja → Zajedno → Pozovi partnera` opens Apple's iCloud share sheet; the parent sends the link by any messenger.
2. Partner installs from TestFlight / App Store, taps the link, accepts → app opens straight to the shared baby (no welcome flow duplication; partner's own local data, if any, is untouched and stays separate — **spike must confirm merge rules**).
3. Each phone sets its own display name (`Kako da te zovemo?` / `What should we call you?`), used only for "who logged" and hugs.
4. `Prestani deliti` (owner or partner) stops updates; both phones keep everything (D14).
5. Missing iCloud → calm explainer, no error code: `„Za Zajedno su potrebna oba telefona prijavljena na iCloud.“`

### 2.2 What each phone shows

| Surface | Content |
|---|---|
| Home | Same Home on both phones. Last entries carry a quiet author line when two people log: `Marko · 02:41`. |
| Widget (both phones) | Hedgehog pose + state: `Spava · 45 min` / `Hranjenje traje · 12 min` / `Poslednje hranjenje 02:41`; freshness per D15. Sanitized `WidgetProjection` contract unchanged (no name, no notes, no `Dnevna nega`). |
| Running timers | A timer started on one phone appears on the other on next sync, with native `Text(timerInterval:)`. Partner gets a Live Activity only if they open the app while it runs (remote start needs our own server → out of scope). |
| Hugs | `Pošalji zagrljaj 🤍` on Home (Zajedno only). Other phone, next look: hedgehog with a small heart + `„Marko ti šalje zagrljaj · 02:50“`. Fixed content only (no free-text messaging). |
| Alerts (opt-in) | Partner picks from: sleep started, sleep ended, feed ended, nappy logged. Delivered `.passive` (no sound / vibration). Best-effort; never framed as safety. |

### 2.3 Copy (sr-Latn / en)

| Key | Srpski | English |
|---|---|---|
| Feature name | Zajedno | Together |
| Invite | Pozovi partnera | Invite your partner |
| Invite subtitle | Oboje vidite iste zapise. Dnevna nega ostaje samo na ovom telefonu. | You both see the same records. Daily care notes stay on this phone only. |
| Author line | Marko · 02:41 | Marko · 02:41 |
| Timer conflict | San je već pokrenut na drugom telefonu u 03:04. | Sleep was already started on the other phone at 03:04. |
| Hug button | Pošalji zagrljaj | Send a hug |
| Hug received | Marko ti šalje zagrljaj · 02:50 | Marko sent you a hug · 02:50 |
| Freshness | Ažurirano u 02:41 | Updated at 02:41 |
| Alert: sleep start | San je počeo u 21:15. 🦔 | Sleep started at 21:15. 🦔 |
| Alert: sleep end | San je završen u 23:40 · 2 h 25 min. | Sleep ended at 23:40 · 2 h 25 min. |
| Alert: feed end | Hranjenje je završeno u 02:55. | Feed ended at 02:55. |
| Alert: nappy | Pelena zabeležena u 03:10. | Nappy logged at 03:10. |
| Stop sharing | Prestani deliti · Oba telefona zadržavaju sve dosadašnje zapise. | Stop sharing · Both phones keep everything recorded so far. |

**Rules:** inherit `AGENTS.md` #6. No `dobro / odlično / mnogo / malo`; no gendered baby or parent forms in generated copy (`mama`, `tata`, `spavao/spavala`); names only as typed by the person for themselves; no "wake / feed now"; no elapsed-time alerts.

## 3. Zajedno — technical shape (confirm in spike)

- **Transport:** Apple `CloudKit` only; zero third-party SDK, zero own server. Owner's private-database custom zone shared with a zone-wide `CKShare`; partner uses the shared database. `CKSyncEngine` (iOS 17+, matches deployment target) drives send/fetch; engine state serialized in `sync_metadata`.
- **Field privacy:** all payload fields in `CKRecord.encryptedValues`.
- **Schema: target zero DDL.** SQLite `v3` already has `outbox_ops` (every event / draft / care mutation enqueues an op), `sync_metadata`, `revision`, `origin_device_id`, `updated_at_utc`, `deleted_at_utc` tombstones. If the spike proves a column is needed, that becomes a `v3 → v4` expand-only migration with `pre-v3.bak` snapshot (`ADR-020`) and is called out in PR A.
- **Allow-list sender:** only `baby` (nickname, birth date), `event` (feed / sleep / diaper / tummy incl. note), `active_sleep_draft`, `active_feed_draft`, `hug`, `participant_name`. Care entries also enqueue outbox ops today → **filtered by allow-list, with a test that a `Dnevna nega` mutation never produces a `CKRecord`.**
- **Merge:** last-writer-wins on `updated_at_utc`, tie-break `revision` then `origin_device_id`; deletes are tombstones, never hard deletes; duplicate running drafts → keep earliest start (D10). A remote change may never delete a local row.
- **Widget / alerts:** CloudKit push wakes the app → rebuild `WidgetProjection.json` → `WidgetCenter` reload → optional `.passive` local notification. iOS throttles background pushes; freshness line covers the gap.
- **Kill switch:** `Zajedno` stays fully dormant (no CloudKit calls at all) until a user turns it on — single-phone users keep today's exact behavior and zero network traffic.
- **Logging:** `os.Logger` sync diagnostics with every ID, count and timestamp `privacy: .private`; no names, no notes.
- **Platform setup (Product Owner, iPad Safari, once Apple Developer is approved):** iCloud container in Certificates/Identifiers, iCloud + Push capability on the app ID, CloudKit schema deployed to Production before the TestFlight build (TestFlight uses Production).

### Compliance to re-check in PR A

- `Data Not Collected` — developer has no access to users' CloudKit data; privacy policy + App Review notes get a Zajedno paragraph.
- Guideline `5.1.3(ii)` — routine feed/sleep/nappy/tummy records only (per `ADR-022` reading); every Privacy-Vault domain physically excluded.
- Age-rating questionnaire — hugs are fixed content (not messaging); shared entry notes are visible only to an invited family member → confirm the "user-generated content" answer before submission.

## 4. Weekly change card — behavior

- **Where / when (D20):** Home card, at most once per calendar week, shown only 09:00–20:00, only when ≥ 1 observation qualifies. No notification, no badge, never "you missed it". Dismiss → gone until next week; always readable in `Ritam → Ova nedelja`.
- **Both phones (D22)** compute it independently from the same shared history.
- **One tap** opens the underlying nights/evenings for both weeks (mini rings with the counted stretch highlighted).
- **Max 2 observations**, from these two types only (D23):

| Type | Qualifies when | Example (sr-Latn) | Example (en) |
|---|---|---|---|
| Longest recorded sleep | Night = ≥ 1 sleep entry starting 18:00–02:00; ≥ 4 such nights in **each** week | U 4 od 5 noći sa zabeleženim snom, najduži zabeleženi san je počeo pre ponoći. Prošle nedelje: 1 od 5. | On 4 of 5 nights with sleep logged, the longest recorded stretch started before midnight. The week before: 1 of 5. |
| | (length variant) | Najduži zabeleženi san ove nedelje: 3 h 10 min. Prošle nedelje: 4 h 05 min. | Longest recorded sleep this week: 3 h 10 min. The week before: 4 h 05 min. |
| Evening feed cluster | Evening = ≥ 1 feed logged 18:00–22:00; ≥ 4 such evenings in **each** week | U 5 od 6 večeri sa zabeleženim hranjenjima, između 18 i 22 h zabeležena su 3 ili više hranjenja. Prošle nedelje: 2 od 5. | On 5 of 6 evenings with feeds logged, 3 or more feeds were recorded between 18:00 and 22:00. The week before: 2 of 5. |

- **Logging-change guard (D6):** if entries per qualifying day differ by > 30 % between the two weeks, that observation is not shown; `Ritam → Ova nedelja` says `„Nema dovoljno uporedivih noći za poređenje ove dve nedelje.“` with `Zašto?` → counts.
- **Since First Light (`FD #32` Q14, `FL-R2`, amended `FL-Q3`):** `Ritam → Ova nedelja` shows the two facts as numbers, this week beside the week before, each with its count of logged nights or evenings (the running week counts only the nights or evenings so far; a finished week stays `od 7`). The same rules hide a fact. Then its numbers go, its counts stay, and the reason stands in their place: the sentence above for too few nights (or its twin for evenings), or the short 30 % line without rates. `Zašto?` opens the rule of four with the same counts and, when the 30 % guard fires, both logging rates. The Home card keeps its sentences.
- **Gaps are never wakings or skipped feeds.** Always show denominators. Neutral in both directions (D21). No arrows, colors, scores, streaks or targets.
- **Footer:** `Prikazano je samo ono što je zabeleženo.` / `Showing only what's been recorded.`
- **Pure, Linux-testable evaluator** in `RhythmDomain` (fixtures: sparse weeks, DST week, midnight-bridged sleeps, partner-logged entries, guard trip).

## 5. Delivery plan (D16)

| Step | Scope | Done when |
|---|---|---|
| 0 | `Sledeća` → `Poslednja: Leva` relabel (D8) | Copy lint + tests green; GitHub Tier 3 on exact head; PO merge OK |
| Spike | Minimal CloudKit share between founder's + partner's iPhone in TestFlight (throwaway branch) | Invite accepted; an event logged on A appears on B and vice versa; widget refresh latency observed; no local row lost on `Prestani deliti` |
| PR A | Sync engine, allow-list, merge, kill switch, `sync_metadata` state | **D4 data-safety checklist + independent review**; Linux tests for mapping/merge/allow-list/tombstones; Darwin adapter tests; restore drill; PO approval in chat |
| PR B | Invite flow, display names, author line, hugs, timer-conflict note, `Prestani deliti` | UI tests for invite/leave states; copy lint; AX5 |
| PR C | Partner widget freshness + hedgehog states, opt-in `.passive` alerts | Widget sanitization tests still pass; alerts off by default |
| PR D | Weekly change card + `Ritam → Ova nedelja` | Evaluator fixtures green; copy lint; card never shown 20:00–09:00 |

Every Swift PR: `./scripts/check.sh` green, one manual GitHub Tier 3 run on the exact head (Codemagic billing off), PO merge call (`FD #20`). Device checks are `BLOCKED (needs TestFlight on iPhone)` until Build #1 is installed.

## 6. Pilot additions (Wave 1, 5 families + partners, 14 days)

- **No analytics SDK.** Evening one-question Viber check-in (optional): *"Danas, da li si otvorio/la aplikaciju da nešto pogledaš, a ne da zabeležiš? Šta si tražio/la? Da li si našao/la?"* — assistant may send the gender-matched form to each tester.
- **Pass:** ≥ 3 of 5 families with Zajedno on report it replaced a text, a question or waking someone at least twice a week; ≥ 3 of 5 recall a weekly card and did something with it; **0 sync data-loss incidents (hard stop)**; **0 of 5** read any screen as "wait / wake / feed now".
- **Fail → redesign:** any misreading of a gap as "nothing happened"; ≥ 2 say the weekly card made logging feel like a duty or a grade; ≥ 2 partners turn alerts off because they feel noisy.
- **Fictional-case check (day 0 and day 14):** crying soon after a feed; sleeping newborn with a clinician's feeding plan; a feed the partner forgot to log; two weeks with uneven sleep logs. Ask: *"What does this tell you? What doesn't it tell you? What would you do next?"*
- **Interview (day 14):** (1) the last time you opened the app not to log — what was going on? (2) what happened after you saw the weekly card? (3) anything that seemed off or hard to believe? (4) how did logging fit this week vs. the first? (5) if the app disappeared tomorrow, what would you do instead?

## 7. Risks

| Risk | Mitigation |
|---|---|
| Sync bug loses or duplicates entries in real families | Tombstones only, remote never hard-deletes, D4 review, restore drill, kill switch, founder 2-phone nights before Wave 1 |
| TestFlight slips while Apple approval is pending | Spike + PR A can be built and Linux-tested now; device proof waits for approval |
| Widget looks "live" but is stale | D15 freshness rule |
| Weekly card reads as a grade | D21 neutral copy, guard, denominators, max 1×/week, pilot fail signal |
| Partner alerts wake the resting parent | Off by default, `.passive`, hugs never buzz |
| Change in logging mistaken for change in baby | ±30 % guard; open question below |

## 8. Parallel build lanes (D25)

Three sessions run at the same time, each on its own branch and PRs. **Merge order:** Lane 3 PR 0 → Lane 3 PR D → Lane 1 PR A → Lane 2 PR B/C. Every later PR rebases on `main` before its Tier 3 run.

| Lane | Account | PRs | Owns (create / edit) | Must not touch |
|---|---|---|---|---|
| **1 · Sync core** | B (Storage/Core) | **PR A** | `RhythmDomain/ZajednoContract.swift` (byte-identical copy of §8.1), `RhythmDomain/Zajedno*` merge/allow-list models, `RhythmStorage/ZajednoSync*`, `LittleRhythmApp/Sync/*` (CloudKit adapter, `CKSyncEngine`, share acceptance, remote-notification wiring), `AppStore+ZajednoSync.swift`, `LittleRhythmApp.swift` (delegate adaptor only), entitlements, `ios/project.yml`, `ios/Config/*.xcconfig` (`LR_ICLOUD_CONTAINER_ID`), `ios/PRIVACY_AND_APP_STORE_PACK.md`, `ios/QA_DEVICE_RUNBOOK.md` §1 (iCloud container + CloudKit Production schema steps) | Views, widgets, L10n files of other lanes, weekly-card files |
| **2 · Zajedno experience** | A (UI/a11y) | **PR B** (invite, names, author line, hugs, conflict note, `Prestani deliti`) + **PR C** (partner widget freshness + hedgehog states, opt-in `.passive` alerts) | `RhythmDomain/ZajednoContract.swift` (same byte-identical copy), `RhythmDomain/ZajednoAlertPolicy.swift`, `RhythmDomain/ZajednoFake*.swift` (in-memory fake for previews/tests), `LittleRhythmApp/Views/Zajedno/*`, `AppStore+ZajednoUI.swift`, `L10n+Zajedno.swift`, widget projection/presentation fields for freshness, widget views | Sync engine, storage, entitlements, `project.yml` |
| **3 · Weekly card + relabel** | C (Governance/Review → product lane this time) | **PR 0** (`Sledeća` → `Poslednja: Leva`) then **PR D** (weekly card + `Ritam → Ova nedelja`) | `L10n+CaptureAndCare.swift` (relabel lines only), feed side badge views, `RhythmDomain/WeeklyChange*.swift`, `LittleRhythmApp/Views/Home/WeeklyChangeCard*.swift`, `LittleRhythmApp/Views/Ritam/WeekCompare*.swift`, `L10n+WeeklyChange.swift` | Zajedno files, storage, widgets |

**Shared hot spots:** `HomeView` (Lane 2 adds a hug strip + author line, Lane 3 adds one weekly-card slot — each as a separate view inserted with one line), the preferences model (each lane adds its own nested struct, decoded with `decodeIfPresent` defaults; expect one trivial rebase conflict) and `ios/CHANGELOG.md` `[Unreleased]` (one line per PR). **Use `L10n` `pick()` in the lane's own file; do not edit `Localizable.xcstrings`** (one JSON file → guaranteed conflicts). Living docs (`PROJECT_STATE`, `HANDOFF`, `TASK_BOARD`, `GLAVNI_KOMPAS`) are updated only by the **last** lane to merge (Lane 2), after all four PRs are on `main`.

### 8.1 Frozen Zajedno contract (`RhythmDomain/ZajednoContract.swift`)

Both Lane 1 and Lane 2 add this file **byte-for-byte** as below (identical additions merge cleanly). Changing it needs Product Owner approval; anything extra goes in a lane-owned file. Platform-neutral (compiles on Linux); CloudKit types live only in Lane 1's app-target adapter.

```swift
import Foundation

/// Frozen Zajedno contract shared by the sync lane and the experience lane.
/// Spec: docs/design/2026-12-05-zajedno-handoff-and-weekly-change-spec.md §8.1. Change only with Product Owner approval.
public enum ZajednoUnavailableReason: String, Equatable, Sendable {
    case noICloudAccount
    case restricted
    case temporarilyUnavailable
}

public struct ZajednoParticipant: Equatable, Hashable, Identifiable, Sendable {
    /// Equals the participant's `installDeviceId`, which new events store as `origin_device_id`.
    public let id: String
    public let displayName: String
    public let isCurrentDevice: Bool

    public init(id: String, displayName: String, isCurrentDevice: Bool) {
        self.id = id
        self.displayName = displayName
        self.isCurrentDevice = isCurrentDevice
    }
}

public struct ZajednoShareSummary: Equatable, Sendable {
    public let participants: [ZajednoParticipant]
    public let isOwner: Bool
    public let lastSyncedAtUtc: Date?

    public init(participants: [ZajednoParticipant], isOwner: Bool, lastSyncedAtUtc: Date?) {
        self.participants = participants
        self.isOwner = isOwner
        self.lastSyncedAtUtc = lastSyncedAtUtc
    }
}

public enum ZajednoState: Equatable, Sendable {
    /// Dormant: zero CloudKit calls (default for every install).
    case off
    case unavailable(ZajednoUnavailableReason)
    /// Enabled, no partner has accepted yet.
    case waitingForPartner
    case sharing(ZajednoShareSummary)
}

public struct ZajednoHug: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let fromParticipantId: String
    public let sentAtUtc: Date
    public let seenAtUtc: Date?

    public init(id: UUID, fromParticipantId: String, sentAtUtc: Date, seenAtUtc: Date?) {
        self.id = id
        self.fromParticipantId = fromParticipantId
        self.sentAtUtc = sentAtUtc
        self.seenAtUtc = seenAtUtc
    }
}

/// A change that arrived from the other phone and is already saved locally.
public enum ZajednoRemoteChange: Equatable, Sendable {
    case sleepStarted(startedAtUtc: Date, byParticipantId: String?)
    case sleepEnded(endedAtUtc: Date, durationSec: Int, byParticipantId: String?)
    case feedEnded(endedAtUtc: Date, byParticipantId: String?)
    case diaperLogged(occurredAtUtc: Date, byParticipantId: String?)
    case hugReceived(ZajednoHug)
    /// D10: two running timers of the same kind merged; the earliest start was kept.
    case timerMerged(kind: ZajednoTimerKind, keptStartedAtUtc: Date)
    /// Any other history change (edits, deletes, tummy time): refresh views, never alert.
    case historyChanged
}

public enum ZajednoTimerKind: String, Equatable, Sendable {
    case sleep
    case feed
}

public protocol ZajednoSyncing: Sendable {
    func currentState() async -> ZajednoState
    func stateUpdates() -> AsyncStream<ZajednoState>
    func remoteChanges() -> AsyncStream<ZajednoRemoteChange>
    /// Turns sharing on for this phone (owner side). Never called automatically.
    func enable() async throws
    func setDisplayName(_ name: String) async throws
    func sendHug() async throws
    func unseenHugs() async -> [ZajednoHug]
    func markHugsSeen(through: Date) async throws
    /// D14: stops sharing; never deletes a local row on either phone.
    func stopSharing() async throws
}
```

The invite sheet needs `CKShare` + `CKContainer`: Lane 1 exposes them from the app target as `@MainActor protocol ZajednoShareProviding { func prepareShare() async throws -> ZajednoPreparedShare }` in `LittleRhythmApp/Sync/ZajednoShareProviding.swift`, where `ZajednoPreparedShare` wraps the share and container. Lane 2 builds the invite UI against an in-memory fake and wires the real provider after rebasing on PR A.

## 9. Open question

**How will we — and the parent — tell a change in the baby from a change in how the family logs (especially now that two people log), and what should the app say when it can't tell?** The ±30 % guard is a first answer; the pilot should test whether it is enough.
