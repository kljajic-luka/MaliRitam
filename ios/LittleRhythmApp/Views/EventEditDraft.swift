import Foundation
import LittleRhythmCore

struct EventEditDraft {
    var occurredAtUtc: Date
    var feedMethod: FeedMethod?
    var breastSide: BreastSide?
    var leftDurationSeconds: Int?
    var rightDurationSeconds: Int?
    var bottleContent: BottleContent?
    var volumeMl: Int?
    var diaperType: DiaperType?
    var stoolNote: StoolNote?
    var sleepEndedAtUtc: Date
    var sleepTags: Set<SleepTag> = []
    var tummyDurationMinutes: Int = 3
    var noteDraft: String = ""
    let originalFeedEndedAtUtc: Date?

    /// A new bottle with the usual amount.
    init(newBottleMl volumeMl: Int, at now: Date) {
        self.occurredAtUtc = now
        self.sleepEndedAtUtc = now
        self.feedMethod = .bottle
        self.volumeMl = volumeMl
        self.originalFeedEndedAtUtc = nil
    }

    init(event: BabyEvent) {
        self.occurredAtUtc = event.occurredAtUtc
        self.sleepEndedAtUtc = event.occurredAtUtc.addingTimeInterval(3600)

        switch event.payload {
        case .feed(let details):
            self.feedMethod = details.method
            self.breastSide = details.breastSide
            self.leftDurationSeconds = details.leftDurationSeconds
            self.rightDurationSeconds = details.rightDurationSeconds
            self.bottleContent = details.bottleContent
            self.volumeMl = details.volumeMl
            self.noteDraft = details.note ?? ""
            self.originalFeedEndedAtUtc = details.endedAtUtc

        case .diaper(let details):
            self.diaperType = details.diaperType
            self.stoolNote = details.stoolNote
            self.noteDraft = details.note ?? ""
            self.originalFeedEndedAtUtc = nil

        case .sleep(let details):
            self.sleepEndedAtUtc = details.endedAtUtc
            self.sleepTags = Set(details.tags)
            self.noteDraft = details.note ?? ""
            self.originalFeedEndedAtUtc = nil

        case .tummyTime(let details):
            self.tummyDurationMinutes = details.durationMinutes
            self.noteDraft = details.note ?? ""
            self.originalFeedEndedAtUtc = nil
        }
    }

    func buildPayload(for kind: EventKind) -> EventPayload {
        let trimmedNote = noteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalNote: String? = trimmedNote.isEmpty ? nil : trimmedNote

        switch kind {
        case .feed:
            return buildFeedPayload(note: finalNote)
        case .diaper:
            return .diaper(
                DiaperDetails(
                    diaperType: diaperType,
                    stoolNote: (diaperType == .dirty || diaperType == .both) ? stoolNote : nil,
                    note: finalNote
                )
            )
        case .sleep:
            let orderedTags = SleepTag.allCases.filter { sleepTags.contains($0) }
            return .sleep(
                SleepDetails(
                    endedAtUtc: sleepEndedAtUtc,
                    tags: orderedTags,
                    note: finalNote
                )
            )
        case .tummyTime:
            return .tummyTime(
                TummyTimeDetails(
                    durationMinutes: tummyDurationMinutes,
                    note: finalNote
                )
            )
        }
    }

    private func buildFeedPayload(note: String?) -> EventPayload {
        let preservedFeedEndedAtUtc: Date? = {
            guard feedMethod == .breast, let originalEnd = originalFeedEndedAtUtc else {
                return nil
            }
            return originalEnd >= occurredAtUtc ? originalEnd : nil
        }()
        return .feed(
            FeedDetails(
                method: feedMethod,
                breastSide: feedMethod == .breast ? breastSide : nil,
                leftDurationSeconds: feedMethod == .breast ? leftDurationSeconds : nil,
                rightDurationSeconds: feedMethod == .breast ? rightDurationSeconds : nil,
                endedAtUtc: preservedFeedEndedAtUtc,
                bottleContent: feedMethod == .bottle ? bottleContent : nil,
                volumeMl: feedMethod == .bottle ? volumeMl : nil,
                note: note
            )
        )
    }
}
