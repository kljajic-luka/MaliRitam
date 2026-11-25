import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("CareTherapyService & Privacy Isolation")
struct CareTherapyServiceTests {
    @Test("Template drafts, custom items, pin ordering, and archive preservation")
    func templateAndCustomItemCRUD() async throws {
        let startTime = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 8, minute: 0)
        let clock = TestClock(now: startTime)
        let store = try SQLiteEventStore(inMemory: true)
        let care = CareTherapyService(repository: store, eventRepository: store, clock: clock)

        let vitDTemplate = CareTherapyService.templateDraft(for: .vitaminD, locale: .srLatn)
        #expect(vitDTemplate.name == "Vitamin D")
        #expect(vitDTemplate.category == .supplement)
        #expect(vitDTemplate.actionVerb == .giving)

        let item1 = try await care.createItem(
            name: vitDTemplate.name,
            category: vitDTemplate.category,
            actionVerb: vitDTemplate.actionVerb,
            pediatricianNote: "Po preporuci",
            isPinned: true,
            templateKey: .vitaminD
        )
        clock.advance(by: 10)
        let item2 = try await care.createItem(
            name: "Pelenska krema",
            category: .skinCare,
            actionVerb: .applying,
            pediatricianNote: nil,
            isPinned: false,
            templateKey: .diaperCream
        )

        let activeItems = try await care.fetchItems(includeArchived: false)
        #expect(activeItems.count == 2)
        #expect(activeItems.first?.id == item1.id)

        _ = try await care.logEntry(itemId: item2.id)
        _ = try await care.setArchived(item2.id, isArchived: true)

        let unarchived = try await care.fetchItems(includeArchived: false)
        #expect(unarchived.map(\.id) == [item1.id])

        let entries = try await care.fetchEntries(itemId: item2.id)
        #expect(entries.count == 1)
    }

    @Test("30-minute duplicate guard blocks unconfirmed double log and allows bypass or >30m")
    func duplicateGuardAndBypass() async throws {
        let startTime = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 9, minute: 0)
        let clock = TestClock(now: startTime)
        let store = try SQLiteEventStore(inMemory: true)
        let care = CareTherapyService(repository: store, eventRepository: store, clock: clock)

        let vitD = try await care.createItem(name: "Vitamin D", category: .supplement, actionVerb: .giving)
        let drops = try await care.createItem(name: "Fiziološki za nos", category: .drops, actionVerb: .applying)

        let firstEntry = try await care.logEntry(itemId: vitD.id, loggedByName: "Ana")
        clock.advance(by: 15 * 60)

        // Same item within 30 min throws
        await #expect(
            throws: CareValidationError.recentDuplicateEntry(
                itemId: vitD.id, lastRecordedAtUtc: firstEntry.recordedAtUtc)
        ) {
            _ = try await care.logEntry(itemId: vitD.id)
        }

        // Different item within 30 min succeeds
        _ = try await care.logEntry(itemId: drops.id)

        // Bypass succeeds
        _ = try await care.logEntry(itemId: vitD.id, bypassDuplicateGuard: true)

        // > 30 min after latest succeeds
        clock.advance(by: 31 * 60)
        _ = try await care.logEntry(itemId: vitD.id)

        let vitDEntries = try await care.fetchEntries(itemId: vitD.id)
        #expect(vitDEntries.count == 3)
    }

    @Test("Duplicate idempotencyKey is rejected without creating double entry")
    func idempotencyKeyUniqueness() async throws {
        let startTime = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
        let clock = TestClock(now: startTime)
        let store = try SQLiteEventStore(inMemory: true)
        let care = CareTherapyService(repository: store, eventRepository: store, clock: clock)

        let item = try await care.createItem(name: "Vitamin D", category: .supplement, actionVerb: .giving)
        _ = try await care.logEntry(itemId: item.id, idempotencyKey: "fixed-key-1")

        await #expect(throws: StorageError.duplicateCareIdempotencyKey("fixed-key-1")) {
            _ = try await care.logEntry(itemId: item.id, bypassDuplicateGuard: true, idempotencyKey: "fixed-key-1")
        }
    }

    @Test("Hard Privacy Isolation: Dnevna nega never leaks into Shift Handoff, Postcard, Checkup, or Widget")
    func hardPrivacyIsolationAcrossAllSharedSurfaces() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }

        let startTime = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
        let clock = TestClock(now: startTime)
        let store = try SQLiteEventStore(inMemory: true)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let eventService = EventService(repository: store, clock: clock, widgetProjectionStore: widgetStore)
        let careService = CareTherapyService(repository: store, eventRepository: store, clock: clock)

        try await eventService.savePreferences(UserPreferences(homeWidgetEnabled: true))
        _ = try await eventService.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))

        let secretItem = try await careService.createItem(
            name: "SecretRxItem99",
            category: .medication,
            actionVerb: .giving,
            pediatricianNote: "SecretDrNote88"
        )
        _ = try await careService.logEntry(
            itemId: secretItem.id,
            loggedByName: "SecretCaregiver77",
            note: "SecretCareNote66"
        )

        let handoff = try await eventService.shiftHandoffSnapshot()
        let handoffText = SerbianFormatter.formatShiftHandoffText(
            handoff, displayTimeZone: SyntheticFixtures.belgradeTZ)
        let postcardSnap = try await eventService.familyPostcardSnapshot()
        let postcardText = FamilyPostcardFormatter.format(snapshot: postcardSnap)
        let checkup = try await eventService.checkupSnapshot(range: .last24Hours)
        let csv = try await eventService.exportCSV()
        let widgetRaw = try String(contentsOf: widgetURL, encoding: .utf8)

        let allSharedText = [handoffText, postcardText, csv.content, widgetRaw].joined(separator: "\n")
        for secret in ["SecretRxItem99", "SecretDrNote88", "SecretCaregiver77", "SecretCareNote66"] {
            #expect(!allSharedText.contains(secret))
        }
        #expect(checkup.totalRecordedCount == 1)
    }

    @Test(
        "Backwards-compatible CareCategory.medication raw value persists in SQLite while UI strings lock to Dnevna nega"
    )
    func medicationRawEnumCompatibilityAndLexicalScrubLock() async throws {
        #expect(CareCategory.medication.rawValue == "medication")
        #expect(CareCategory(rawValue: "medication") == .medication)

        let store = try SQLiteEventStore(inMemory: true)
        let careService = CareTherapyService(repository: store, eventRepository: store)
        let saved = try await careService.createItem(
            name: "Lična stavka",
            category: .medication,
            actionVerb: .giving
        )
        let reloaded = try await careService.fetchItems(includeArchived: true)
        #expect(reloaded.first(where: { $0.id == saved.id })?.category == .medication)

        let iosRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let catalogURL = iosRoot.appendingPathComponent("LittleRhythmApp/Resources/Localizable.xcstrings")
        let catalogText = try String(contentsOf: catalogURL, encoding: .utf8)
        let lowerCatalog = catalogText.lowercased()
        #expect(catalogText.contains("\"Dnevna nega\""))
        #expect(catalogText.contains("\"Daily care notes\""))
        #expect(!lowerCatalog.contains("nega i terapija"))
        #expect(!lowerCatalog.contains("care & therapy"))
        #expect(!lowerCatalog.contains("pre manje od 30 minuta"))
        #expect(!lowerCatalog.contains("u poslednjih 30 minuta"))
        #expect(!lowerCatalog.contains("within the last 30 minutes"))
    }
}
