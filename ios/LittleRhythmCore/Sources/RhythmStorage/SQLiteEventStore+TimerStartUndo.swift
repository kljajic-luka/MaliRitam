import Foundation
import RhythmDomain

/// The id check and the delete share one transaction, so a partner's timer that arrives at the same moment is
/// never the one removed (`ADR-042` decision 4). A refused undo changes nothing and queues nothing for the partner.
extension SQLiteEventStore {
    public func discardActiveSleepDraft(ifId draftId: UUID, at now: Date) async throws -> Bool {
        let isDiscarded = try withTransaction { () -> Bool in
            guard let draft = try fetchActiveSleepDraftSync(), draft.id == draftId else { return false }
            try executeRaw("DELETE FROM active_sleep_draft WHERE singleton_id = 1;")
            try enqueueClearedSleepDraftOutboxSync(draft: draft, at: now)
            return true
        }
        try reapplySidecarSecurityIfFileBacked()
        return isDiscarded
    }

    public func discardActiveFeedDraft(ifId draftId: UUID, at now: Date) async throws -> Bool {
        let isDiscarded = try withTransaction { () -> Bool in
            guard let draft = try fetchActiveFeedDraftSync(), draft.id == draftId else { return false }
            try executeRaw("DELETE FROM active_feed_draft WHERE singleton_id = 1;")
            try enqueueClearedFeedDraftOutboxSync(draft: draft, at: now)
            return true
        }
        try reapplySidecarSecurityIfFileBacked()
        return isDiscarded
    }
}
