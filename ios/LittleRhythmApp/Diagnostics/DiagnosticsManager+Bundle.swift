import Foundation
import LittleRhythmCore
import OSLog

#if canImport(UIKit)
import UIKit
#endif

struct DiagnosticSystemSnapshot: Sendable {
    let version: String
    let build: String
    let osVersion: String
    let deviceModelClass: String
    let preferences: UserPreferences
    let schemaVersion: Int?
    let activeEventsCount: Int
    let activeCareItemsCount: Int
    let activeCareEntriesCount: Int
}

extension DiagnosticsManager {
    public nonisolated func readRecentOSLogExcerpt(
        now: Date = Date()
    ) -> (lines: [String], errorNote: String?) {
        if let customOSLogExcerptProvider {
            return customOSLogExcerptProvider(now)
        }
        #if canImport(OSLog)
        do {
            let store = try OSLogStore(scope: .currentProcessIdentifier)
            let cutoff = now.addingTimeInterval(-DiagnosticsArchiveLimits.logWindowSeconds)
            let position = store.position(date: cutoff)
            let predicate = NSPredicate(format: "subsystem == %@", Self.subsystem)
            let entriesSequence = try store.getEntries(with: [], at: position, matching: predicate)

            var entries: [DiagnosticLogEntry] = []
            for rawEntry in entriesSequence {
                guard let logEntry = rawEntry as? OSLogEntryLog else { continue }
                entries.append(
                    DiagnosticLogEntry(
                        timestamp: logEntry.date,
                        level: Self.logLevelLabel(logEntry.level),
                        category: logEntry.category,
                        message: logEntry.composedMessage
                    )
                )
            }
            let formatted = DiagnosticsLogExcerptFormatter.format(
                entries: entries,
                windowEnd: now,
                windowSeconds: DiagnosticsArchiveLimits.logWindowSeconds,
                maxLines: DiagnosticsArchiveLimits.maxLogLines
            )
            return (formatted, nil)
        } catch {
            logError(.lifecycle, operation: "readOSLogExcerpt", error: error)
            return ([], "unavailable")
        }
        #else
        _ = now
        return ([], "unsupported_platform")
        #endif
    }

    @MainActor
    public func buildZeroPIIDiagnosticBundle(
        preferences: UserPreferences,
        schemaVersion: Int?,
        activeEventsCount: Int,
        activeCareItemsCount: Int,
        activeCareEntriesCount: Int,
        now: Date = Date()
    ) -> String {
        let snapshot = makeSnapshot(
            preferences: preferences,
            schemaVersion: schemaVersion,
            activeEventsCount: activeEventsCount,
            activeCareItemsCount: activeCareItemsCount,
            activeCareEntriesCount: activeCareEntriesCount
        )
        return assembleDiagnosticBundle(snapshot: snapshot, includeOSLog: true, now: now)
    }

    @MainActor
    public func buildZeroPIIDiagnosticBundle(
        preferences: UserPreferences,
        repository: (any EventRepository)?,
        activeEventsCount: Int,
        activeCareItemsCount: Int,
        activeCareEntriesCount: Int,
        now: Date = Date()
    ) async -> String {
        let queriedVersion = try? await repository?.schemaVersion()
        return await prepareZeroPIIDiagnosticBundle(
            preferences: preferences,
            schemaVersion: queriedVersion,
            activeEventsCount: activeEventsCount,
            activeCareItemsCount: activeCareItemsCount,
            activeCareEntriesCount: activeCareEntriesCount,
            now: now
        )
    }

    @MainActor
    public func prepareZeroPIIDiagnosticBundle(
        preferences: UserPreferences,
        schemaVersion: Int?,
        activeEventsCount: Int,
        activeCareItemsCount: Int,
        activeCareEntriesCount: Int,
        now: Date = Date()
    ) async -> String {
        let snapshot = makeSnapshot(
            preferences: preferences,
            schemaVersion: schemaVersion,
            activeEventsCount: activeEventsCount,
            activeCareItemsCount: activeCareItemsCount,
            activeCareEntriesCount: activeCareEntriesCount
        )
        return await Task.detached(priority: .utility) {
            self.assembleDiagnosticBundle(snapshot: snapshot, includeOSLog: true, now: now)
        }.value
    }

    @MainActor
    private func makeSnapshot(
        preferences: UserPreferences,
        schemaVersion: Int?,
        activeEventsCount: Int,
        activeCareItemsCount: Int,
        activeCareEntriesCount: Int
    ) -> DiagnosticSystemSnapshot {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        let deviceModelClass: String = {
            #if canImport(UIKit)
            return UIDevice.current.model
            #else
            return "Mac"
            #endif
        }()
        return DiagnosticSystemSnapshot(
            version: version,
            build: build,
            osVersion: osVersion,
            deviceModelClass: deviceModelClass,
            preferences: preferences,
            schemaVersion: schemaVersion,
            activeEventsCount: activeEventsCount,
            activeCareItemsCount: activeCareItemsCount,
            activeCareEntriesCount: activeCareEntriesCount
        )
    }

    private nonisolated func assembleDiagnosticBundle(
        snapshot: DiagnosticSystemSnapshot,
        includeOSLog: Bool,
        now: Date = Date()
    ) -> String {
        let prefs = snapshot.preferences
        let privacyNote =
            prefs.preferredLocale == .srLatn
            ? "Ovaj izveštaj ne sadrži nikakve podatke o bebi ni zabeležene unose."
            : "This report contains no baby data or recorded entries."
        let formattedSchemaVersion = DiagnosticsFormatting.schemaVersionString(snapshot.schemaVersion)

        var lines: [String] = [
            "app: LittleRhythm",
            "version: \(snapshot.version) (\(snapshot.build))",
            "os: \(snapshot.osVersion)",
            "device_model_class: \(snapshot.deviceModelClass)",
            "schema_version: \(formattedSchemaVersion)",
            "wal_mode: enabled",
            "sleep_live_activity: \(prefs.sleepLiveActivityEnabled)",
            "feed_live_activity: \(prefs.feedLiveActivityEnabled)",
            "home_widget: \(prefs.homeWidgetEnabled)",
            "auto_night_hours: \(prefs.autoNightHoursEnabled)",
            "haptics: \(prefs.hapticsEnabled)",
            "brain_insights: \(prefs.brainInsightsEnabled)",
            "mom_notes: \(prefs.momNotesEnabled)",
            "theme: \(prefs.themePreference.rawValue)",
            "locale: \(prefs.preferredLocale.rawValue)",
            "active_events_count: \(snapshot.activeEventsCount)",
            "active_care_items_count: \(snapshot.activeCareItemsCount)",
            "active_care_entries_count: \(snapshot.activeCareEntriesCount)",
        ]

        let metricKitSummaries = loadPersistedMetricKitSummaries()
        lines.append(contentsOf: MetricKitDiagnosticParser.formatSummariesSection(metricKitSummaries))

        if includeOSLog {
            let excerpt = readRecentOSLogExcerpt(now: now)
            let cap = DiagnosticsArchiveLimits.maxLogLines
            if let errorNote = excerpt.errorNote {
                lines.append("logs_24h: \(errorNote) (subsystem=\(Self.subsystem), max=\(cap))")
            } else if excerpt.lines.isEmpty {
                lines.append("logs_24h_count: 0 (subsystem=\(Self.subsystem), max=\(cap))")
            } else {
                lines.append("logs_24h_count: \(excerpt.lines.count) (subsystem=\(Self.subsystem), max=\(cap))")
                lines.append(contentsOf: excerpt.lines)
            }
        }

        lines.append("note: \(privacyNote)")
        return lines.joined(separator: "\n")
    }

    private static func logLevelLabel(_ level: OSLogEntryLog.Level) -> String {
        switch level {
        case .undefined: return "undefined"
        case .debug: return "debug"
        case .info: return "info"
        case .notice: return "notice"
        case .error: return "error"
        case .fault: return "fault"
        @unknown default: return "unknown"
        }
    }
}
