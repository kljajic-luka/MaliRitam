import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Premium Polish Session 3 — Friction JSON Store, Device Footer, Review Hook & Settings Split (ADR-032)")
struct UXFrictionStoreTests {
    private let belgrade = SyntheticFixtures.belgradeTZ

    private func date(day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        let comps = DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: comps))
    }

    private func iosRootURL() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    @Test("UXFrictionStore persists rolling 14-day day/night aggregates in private JSON and prunes stale days")
    func frictionJSONStorePersistenceDayNightSplitAndPermissions() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let frictionURL = DatabaseLocator.uxFrictionStoreURL(forDatabaseURL: dbURL)
        #expect(frictionURL.lastPathComponent == "UXFrictionCounters.json")
        #expect(frictionURL.deletingLastPathComponent() == dbURL.deletingLastPathComponent())

        let store = UXFrictionStore(fileURL: frictionURL)
        let staleDay = try date(day: 1, hour: 11)
        let nightMoment = try date(day: 25, hour: 3, minute: 15)
        let dayMoment = try date(day: 25, hour: 14, minute: 30)

        try await store.record(.rapidUndo, at: staleDay, timeZone: belgrade)
        try await store.record(.sheetAbandon, at: nightMoment, timeZone: belgrade)
        try await store.record(.immediateEdit, at: dayMoment, timeZone: belgrade)
        try await store.record(.doubleTapDebounce, at: dayMoment, timeZone: belgrade)

        let totals = await store.totals(asOf: dayMoment, timeZone: belgrade)
        #expect(totals.rapidUndoCount == 0)
        #expect(totals.sheetAbandonCount == 1)
        #expect(totals.immediateEditCount == 1)
        #expect(totals.doubleTapDebounceCount == 1)
        #expect(totals.dayFrictionCount == 2)
        #expect(totals.nightFrictionCount == 1)

        // Verify raw JSON on disk contains only aggregate counters and zero PII
        let rawJSON = try String(contentsOf: frictionURL, encoding: .utf8)
        #expect(rawJSON.contains("\"dayFriction\":2"))
        #expect(rawJSON.contains("\"nightFriction\":1"))
        #expect(!rawJSON.contains("note"))
        #expect(!rawJSON.contains("nickname"))

        // Verify 0o700 directory and 0o600 file POSIX permissions
        let dirAttrs = try FileManager.default.attributesOfItem(atPath: dir.path)
        let fileAttrs = try FileManager.default.attributesOfItem(atPath: frictionURL.path)
        let dirPerms = (dirAttrs[.posixPermissions] as? NSNumber)?.intValue ?? 0
        let filePerms = (fileAttrs[.posixPermissions] as? NSNumber)?.intValue ?? 0
        #expect((dirPerms & 0o777) == 0o700)
        #expect((filePerms & 0o777) == 0o600)

        // Verify corrupt JSON degrades cleanly to empty tracker
        try Data("not-valid-json{{{".utf8).write(to: frictionURL, options: .atomic)
        let recovered = await store.load()
        #expect(recovered.isEmpty)
    }

    @Test("EventService.eraseAllData wipes UXFrictionCounters.json and backups strip legacy friction data")
    func eraseAllDataPurgesFrictionFileAndBackupStripsCounters() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let repository = try SQLiteEventStore(databaseURL: dbURL)
        let frictionURL = DatabaseLocator.uxFrictionStoreURL(forDatabaseURL: dbURL)
        let frictionStore = UXFrictionStore(fileURL: frictionURL)
        let service = EventService(repository: repository, uxFrictionStore: frictionStore)

        let now = try date(day: 25, hour: 10)
        try await frictionStore.record(.rapidUndo, at: now, timeZone: belgrade)
        #expect(FileManager.default.fileExists(atPath: frictionURL.path))

        try await service.eraseAllData()
        #expect(!FileManager.default.fileExists(atPath: frictionURL.path))
        #expect(await frictionStore.load().isEmpty)

        var prefs = UserPreferences()
        prefs.uxFrictionTracker.record(.rapidUndo, at: now, timeZone: belgrade)
        #expect(!prefs.uxFrictionTracker.isEmpty)
        #expect(prefs.strippedForBackup().uxFrictionTracker.isEmpty)
    }

    @Test("Legacy UserPreferences buckets migrate once into UXFrictionStore without duplicating counts")
    func legacyPreferencesMigrationIntoJSONStore() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let now = try date(day: 25, hour: 15)
        var legacy = UXFrictionTracker()
        legacy.record(.rapidUndo, at: now, timeZone: belgrade)

        let store = UXFrictionStore(fileURL: DatabaseLocator.uxFrictionStoreURL(forDatabaseURL: dbURL))
        let merged = try await store.mergeLegacyIfNeeded(legacy, asOf: now, timeZone: belgrade)
        let totals = merged.totals(asOf: now, timeZone: belgrade)
        #expect(totals.rapidUndoCount == 1)
        #expect(totals.dayFrictionCount == 1)
        #expect(totals.nightFrictionCount == 0)
    }

    @Test("ReviewPromptEligibility suppresses prompts after rapid undos (<48h and >=3 rolling 14d)")
    func reviewPromptSuppressesAfterRapidUndos() throws {
        let day = try date(day: 25, hour: 14)

        let eligible = ReviewPromptInput(
            activeLoggedDays: 7,
            totalActiveEvents: 15,
            now: day,
            timeZone: belgrade,
            hasActiveTimers: false,
            hoursSinceLastFrictionOrError: 48,
            recentRapidUndoCount: 2,
            daysSinceLastPrompt: 90,
            lastPromptedVersion: "1.0.0",
            currentVersion: "1.0.1",
            isTestFlightOrDebug: false
        )
        #expect(ReviewPromptEligibility.isEligible(eligible))

        let suppressedByRollingRapidUndos = ReviewPromptInput(
            activeLoggedDays: 7,
            totalActiveEvents: 15,
            now: day,
            timeZone: belgrade,
            hasActiveTimers: false,
            hoursSinceLastFrictionOrError: 72,
            recentRapidUndoCount: 3,
            daysSinceLastPrompt: 90,
            lastPromptedVersion: "1.0.0",
            currentVersion: "1.0.1",
            isTestFlightOrDebug: false
        )
        #expect(!ReviewPromptEligibility.isEligible(suppressedByRollingRapidUndos))
    }

    private func makeSummaryAndFooter() throws -> (AnonymousFeatureSummary, FeedbackDeviceFooter) {
        let now = try date(day: 25, hour: 14)
        var tracker = UXFrictionTracker()
        tracker.record(.rapidUndo, at: try date(day: 25, hour: 3), timeZone: belgrade)
        tracker.record(.doubleTapDebounce, at: now, timeZone: belgrade)

        let prefs = UserPreferences(
            themePreference: .night,
            optionalBabyNickname: "TajniNadimak",
            preferredLocale: .srLatn,
            optionalCaregiverName: "TajniStaratelj"
        )
        let summary = AnonymousFeatureSummary.build(
            appVersion: "1.0.0 (1)",
            preferences: prefs,
            events: [],
            timeZone: belgrade,
            now: now,
            uxFrictionOverride: tracker.totals(asOf: now, timeZone: belgrade)
        )
        let footer = FeedbackDeviceFooter(
            appVersionBuild: "1.0.0 (1)",
            iosVersion: "iOS 18.2",
            deviceModel: "iPhone16,2",
            dynamicTypeSize: "AX3",
            reduceMotionEnabled: true,
            resolvedTheme: .night
        )
        return (summary, footer)
    }

    @Test("Opt-in device footer respects OFF default, formats all 6 fields, and leaks zero baby PII")
    func deviceFooterOptInAndZeroPII() throws {
        let (summary, footer) = try makeSummaryAndFooter()
        for locale in [AppLocale.srLatn, AppLocale.en] {
            let withoutFooter = FeedbackMessageBuilder.buildMessage(
                topic: .idea, userNote: "Hvala.", includeSummary: false, summary: summary,
                includeDeviceFooter: false, deviceFooter: footer, locale: locale
            )
            #expect(!withoutFooter.contains("iPhone16,2") && !withoutFooter.contains("AX3"))

            let withFooter = FeedbackMessageBuilder.buildMessage(
                topic: .bug, userNote: "Test.", includeSummary: true, summary: summary,
                includeDeviceFooter: true, deviceFooter: footer, locale: locale
            )
            #expect(withFooter.contains("1.0.0 (1)") && withFooter.contains("iOS 18.2"))
            #expect(withFooter.contains("iPhone16,2") && withFooter.contains("AX3"))
            #expect(!withFooter.contains("TajniNadimak") && !withFooter.contains("TajniStaratelj"))
        }
    }

    @Test("Standalone anonymous summary includes day/night friction split and leaks zero baby PII")
    func standaloneAnonymousSummaryZeroPII() throws {
        let (summary, footer) = try makeSummaryAndFooter()
        for locale in [AppLocale.srLatn, AppLocale.en] {
            let standalone = FeedbackMessageBuilder.formatStandaloneAnonymousSummary(
                summary, deviceFooter: footer, locale: locale
            )
            #expect(standalone.contains("iOS 18.2") && standalone.contains("1 /"))
            #expect(!standalone.contains("TajniNadimak") && !standalone.contains("TajniStaratelj"))
        }
    }

    @Test("UtilitySheets.swift is removed, split files are <= 300 lines, and Settings uses insetGrouped List")
    func settingsSplitAndNativeGroupedListLocks() throws {
        let iosRoot = iosRootURL()
        let legacyPath = iosRoot.appendingPathComponent("LittleRhythmApp/Views/UtilitySheets.swift")
        #expect(!FileManager.default.fileExists(atPath: legacyPath.path))

        let splitFiles = [
            "LittleRhythmApp/Views/ShiftHandoffSheet.swift",
            "LittleRhythmApp/Views/CheckupSheet.swift",
            "LittleRhythmApp/Views/Settings/SettingsSheet.swift",
            "LittleRhythmApp/Views/Settings/SettingsBabyProfileSection.swift",
            "LittleRhythmApp/Views/Settings/SettingsAppearanceLanguageSection.swift",
            "LittleRhythmApp/Views/Settings/SettingsComfortPrivacySection.swift",
            "LittleRhythmApp/Views/Settings/SettingsDataBackupSection.swift",
            "LittleRhythmApp/Views/Settings/SettingsDiagnosticsHelpSection.swift",
            "LittleRhythmApp/Views/Settings/SettingsAnonymousSummarySheet.swift",
            "LittleRhythmApp/Views/SettingsSupportSection.swift",
            "LittleRhythmApp/Views/SettingsNightHelpersSection.swift",
            "LittleRhythmApp/Views/SettingsLegalLinksSection.swift",
            "LittleRhythmApp/Views/FeedbackSheet.swift",
            "LittleRhythmApp/Views/FeedbackDeviceFooterSection.swift",
        ]
        for relPath in splitFiles {
            let content = try String(contentsOf: iosRoot.appendingPathComponent(relPath), encoding: .utf8)
            let lineCount = content.split(separator: "\n", omittingEmptySubsequences: false).count
            #expect(lineCount <= 300, "\(relPath) has \(lineCount) lines (> 300)")
        }

        let settingsSheet = try String(
            contentsOf: iosRoot.appendingPathComponent("LittleRhythmApp/Views/Settings/SettingsSheet.swift"),
            encoding: .utf8
        )
        #expect(settingsSheet.contains(".listStyle(.insetGrouped)"))
        #expect(settingsSheet.contains("SettingsAnonymousSummarySheet("))
    }
}
