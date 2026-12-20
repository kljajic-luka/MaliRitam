import Foundation

/// What the pill's Poništi does for a summary (bedside spec §5).
public enum BedsideUndoScope: Equatable, Hashable, Sendable {
    /// Deletes the saved entry (today's undo).
    case deleteEntry
    /// Silently discards a timer that was just started; no second pill.
    case discardTimer
    /// The pill has no Poništi.
    case none
}

/// Copy-free model of what the pill names after a bedside action (`ADR-042` decision 4, spec §5).
///
/// It is built from what the store actually saved or started, never from what the tap intended,
/// so the pill can only confirm a write that happened. Copy and plurals live in app L10n.
public enum BedsidePillSummary: Equatable, Hashable, Sendable {
    case diaper(DiaperType)
    case bottle(volumeMl: Int)
    case nursingStarted(BreastSide)
    case feedEnded(durationSeconds: Int)
    case sleepStarted(startedAtUtc: Date)
    case sleepEnded(durationSeconds: Int)
    /// A correction was saved. The pill shows no buttons, so a correction is never undone from here.
    case editSaved

    public var undoScope: BedsideUndoScope {
        switch self {
        case .diaper, .bottle, .feedEnded, .sleepEnded: return .deleteEntry
        case .nursingStarted, .sleepStarted: return .discardTimer
        case .editSaved: return .none
        }
    }

    /// Whether the pill offers Izmeni.
    public var offersEdit: Bool { self != .editSaved }
}

extension BedsidePillSummary {
    /// Summary of a saved entry, or `nil` when the entry is not a bedside outcome
    /// (deleted, tummy time, or missing the detail the pill would name).
    public init?(savedEvent event: BabyEvent) {
        guard event.deletedAtUtc == nil else { return nil }
        switch event.payload {
        case .diaper(let details):
            guard let type = details.diaperType else { return nil }
            self = .diaper(type)
        case .feed(let details):
            guard let summary = Self.feedSummary(details, occurredAtUtc: event.occurredAtUtc) else { return nil }
            self = summary
        case .sleep(let details):
            self = .sleepEnded(durationSeconds: Self.seconds(from: event.occurredAtUtc, to: details.endedAtUtc))
        case .tummyTime:
            return nil
        }
    }

    /// Summary of a sleep timer that was just started.
    public init(startedSleep draft: ActiveSleepDraft) {
        self = .sleepStarted(startedAtUtc: draft.startedAtUtc)
    }

    /// Summary of a nursing timer that was just started (a draft's side is always left or right).
    public init(startedFeed draft: ActiveFeedDraft) {
        self = .nursingStarted(draft.activeSide)
    }

    private static func feedSummary(_ details: FeedDetails, occurredAtUtc: Date) -> BedsidePillSummary? {
        if details.method == .bottle {
            guard let volume = details.volumeMl, volume > 0 else { return nil }
            return .bottle(volumeMl: volume)
        }
        let left = max(0, details.leftDurationSeconds ?? 0)
        let right = max(0, details.rightDurationSeconds ?? 0)
        if left + right > 0 { return .feedEnded(durationSeconds: left + right) }
        guard let endedAtUtc = details.endedAtUtc else { return nil }
        return .feedEnded(durationSeconds: seconds(from: occurredAtUtc, to: endedAtUtc))
    }

    private static func seconds(from start: Date, to end: Date) -> Int {
        let raw = end.timeIntervalSince(start)
        guard raw.isFinite, raw > 0 else { return 0 }
        return Int(raw.rounded(.down))
    }
}
