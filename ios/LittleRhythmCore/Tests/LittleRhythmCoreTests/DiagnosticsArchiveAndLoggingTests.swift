import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Pilot Diagnostics Archive Rotation, MetricKit Parsing, Log Excerpt & Core Log Seams")
struct DiagnosticsArchiveAndLoggingTests {
    @Test("Archive rotation caps at 10 files and prunes oldest entries first")
    func archiveRotationCapsAtTenFilesOldestFirst() {
        let base = Date(timeIntervalSince1970: 1_764_600_000)
        let entries = (0..<10).map { index in
            DiagnosticsArchiveEntry(
                url: URL(fileURLWithPath: "/tmp/diag-\(index).json"),
                byteCount: 1_024,
                modifiedAtUtc: base.addingTimeInterval(Double(index * 60))
            )
        }

        let plan = DiagnosticsArchivePolicy.rotationPlan(
            existingEntries: entries,
            incomingByteCount: 2_048,
            maxFileCount: 10,
            maxTotalBytes: 2 * 1024 * 1024
        )
        #expect(plan.shouldWriteIncoming == true)
        #expect(plan.urlsToDelete == [entries[0].url])
    }

    @Test("Archive rotation enforces 2 MB byte limit and skips oversized incoming payloads")
    func archiveRotationEnforcesTotalByteCap() {
        let base = Date(timeIntervalSince1970: 1_764_600_000)
        let entries = [
            DiagnosticsArchiveEntry(
                url: URL(fileURLWithPath: "/tmp/old-a.json"),
                byteCount: 900_000,
                modifiedAtUtc: base
            ),
            DiagnosticsArchiveEntry(
                url: URL(fileURLWithPath: "/tmp/old-b.json"),
                byteCount: 900_000,
                modifiedAtUtc: base.addingTimeInterval(60)
            ),
            DiagnosticsArchiveEntry(
                url: URL(fileURLWithPath: "/tmp/new-c.json"),
                byteCount: 200_000,
                modifiedAtUtc: base.addingTimeInterval(120)
            ),
        ]

        let plan = DiagnosticsArchivePolicy.rotationPlan(
            existingEntries: entries,
            incomingByteCount: 500_000,
            maxFileCount: 10,
            maxTotalBytes: 2 * 1024 * 1024
        )
        #expect(plan.shouldWriteIncoming == true)
        #expect(plan.urlsToDelete == [entries[0].url])

        let oversizedPlan = DiagnosticsArchivePolicy.rotationPlan(
            existingEntries: entries,
            incomingByteCount: (2 * 1024 * 1024) + 1,
            maxFileCount: 10,
            maxTotalBytes: 2 * 1024 * 1024
        )
        #expect(oversizedPlan.shouldWriteIncoming == false)

        let zeroPlan = DiagnosticsArchivePolicy.rotationPlan(
            existingEntries: entries,
            incomingByteCount: 0
        )
        #expect(zeroPlan.shouldWriteIncoming == false)
        #expect(zeroPlan.urlsToDelete.isEmpty)
    }

    @Test("DiagnosticsArchiveStore rotates real files on disk under 10-file and byte caps and purges cleanly")
    func archiveStorePersistsRotatesAndPurgesOnDisk() throws {
        let (rootDir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: rootDir) }

        let diagDir = DatabaseLocator.diagnosticsDirectoryURL(forDatabaseURL: dbURL)
        let baseDate = Date(timeIntervalSince1970: 1_764_600_000)
        var writtenURLs: [URL] = []

        for index in 0..<12 {
            let payload = Data("{\"payloadIndex\":\(index)}".utf8)
            let url = try DiagnosticsArchiveStore.persistPayload(
                payload,
                in: diagDir,
                now: baseDate.addingTimeInterval(Double(index * 10)),
                applyFileProtection: false
            )
            writtenURLs.append(try #require(url))
        }

        let survivingAfterCountCap = DiagnosticsArchiveStore.listEntries(in: diagDir)
        #expect(survivingAfterCountCap.count == DiagnosticsArchiveLimits.maxFileCount)
        #expect(
            survivingAfterCountCap.map { $0.url.resolvingSymlinksInPath() }
                == writtenURLs.dropFirst(2).map { $0.resolvingSymlinksInPath() }
        )

        let resolvedDiagDir = diagDir.resolvingSymlinksInPath()
        let dirPerms =
            try FileManager.default.attributesOfItem(atPath: resolvedDiagDir.path)[.posixPermissions] as? NSNumber
        #expect((dirPerms?.intValue ?? 0) & 0o777 == 0o700)
        #if canImport(Darwin)
        let excludedDir = try resolvedDiagDir.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
        #expect(excludedDir == true)
        let newestFile = try #require(survivingAfterCountCap.last?.url)
        let excludedFile = try newestFile.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
        #expect(excludedFile == true)
        #endif

        let byteCapDir = rootDir.appendingPathComponent("ByteCapDiagnostics", isDirectory: true)
        for index in 0..<5 {
            let chunk = Data(repeating: 65, count: 700)
            _ = try DiagnosticsArchiveStore.persistPayload(
                chunk,
                in: byteCapDir,
                now: baseDate.addingTimeInterval(Double(index * 10)),
                applyFileProtection: false,
                maxFileCount: 10,
                maxTotalBytes: 1_600
            )
        }
        let byteCapSurviving = DiagnosticsArchiveStore.listEntries(in: byteCapDir)
        let totalBytes = byteCapSurviving.reduce(0) { $0 + $1.byteCount }
        #expect(totalBytes <= 1_600)
        #expect(byteCapSurviving.count == 2)

        DatabaseLocator.purgeDiagnosticsFiles(forDatabaseURL: dbURL)
        #expect(FileManager.default.fileExists(atPath: diagDir.path) == false)
    }

    @Test("MetricKitDiagnosticParser extracts crash/hang signatures and redacts sandbox paths")
    func metricKitParserExtractsSignaturesAndHandlesInvalidInput() throws {
        let payloadData = sampleDiagnosticsMetricKitJSONData()
        let summary = try #require(MetricKitDiagnosticParser.summarize(data: payloadData))
        #expect(summary.crashCount == 1)
        #expect(summary.hangCount == 1)
        #expect(summary.signatures.count == 2)
        #expect(summary.signatures[0].contains("crash ver=1.0.0(1)"))
        #expect(summary.signatures[0].contains("LittleRhythmApp+4096"))
        #expect(summary.signatures[0].contains("/var/mobile") == false)
        #expect(summary.signatures[0].contains("<path>"))
        #expect(summary.signatures[1].contains("hang"))

        let section = MetricKitDiagnosticParser.formatSummariesSection([summary])
        #expect(section.first?.contains("crash=1 hang=1") == true)
        #expect(MetricKitDiagnosticParser.summarize(data: Data("not json".utf8)) == nil)
    }

    @Test("Log excerpt formatter restricts to last 24h, caps at latest 500 lines, and keeps <private>")
    func logExcerptFormatterFiltersWindowCapsAt500AndPreservesPrivate() {
        let now = Date(timeIntervalSince1970: 1_764_600_000)
        var entries: [DiagnosticLogEntry] = [
            DiagnosticLogEntry(
                timestamp: now.addingTimeInterval(-(25 * 60 * 60)),
                level: "info",
                category: "storage",
                message: "stale_before_24h"
            )
        ]
        for index in 0..<520 {
            entries.append(
                DiagnosticLogEntry(
                    timestamp: now.addingTimeInterval(Double(-520 + index)),
                    level: "info",
                    category: "timers",
                    message: "timer_step_\(index) dur_s=<private>\nnextline"
                )
            )
        }

        let lines = DiagnosticsLogExcerptFormatter.format(entries: entries, windowEnd: now)
        #expect(lines.count == 500)
        #expect(lines.contains { $0.contains("stale_before_24h") } == false)
        #expect(lines.first?.contains("timer_step_20") == true)
        #expect(lines.last?.contains("timer_step_519") == true)
        #expect(lines.last?.contains("<private>") == true)
        #expect(lines.last?.contains("\n") == false)
    }

    @Test("FeedbackMessageBuilder appends technical diagnostics only when provided")
    func feedbackMessageBuilderAttachesDiagnosticsConditionally() {
        let summary = AnonymousFeatureSummary(
            appVersion: "1.0.0 (1)", locale: .srLatn, themeMode: .system,
            activeDaysBucket: ActiveDaysBucket.from(activeLoggedDays: 2),
            usedNursingTimer: true, usedSleepTimer: false, usedLiveActivity: false, usedHomeWidget: false,
            usedRitam: false, usedNauka: false, usedHandoff: false, usedCheckup: false, usedBackup: false
        )
        let withoutDiag = FeedbackMessageBuilder.buildMessage(
            topic: .bug, userNote: "Tajmer je stao", includeSummary: false,
            summary: summary, locale: .srLatn, diagnosticsBundle: nil
        )
        #expect(withoutDiag.contains("Tehnička dijagnostika") == false)

        let withDiag = FeedbackMessageBuilder.buildMessage(
            topic: .bug, userNote: "Tajmer je stao", includeSummary: false,
            summary: summary, locale: .en, diagnosticsBundle: "app: LittleRhythm\nlogs_24h_count: 1"
        )
        #expect(withDiag.contains("Technical diagnostics (no personal data):"))
        #expect(withDiag.contains("logs_24h_count: 1"))
    }

    @Test("Core storage, migration, snapshot, spool replay, timer stops, and erase diagnostics run cleanly")
    func coreLoggingPathsExecuteSafelyThroughStorageAndServiceLifecycle() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        _ = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
        let store = try SQLiteEventStore(databaseURL: dbURL, applyFileProtection: false)
        #expect(try await store.schemaVersion() == 3)
        #expect(SQLiteEventStore.listPreMigrationSnapshots(for: dbURL).count == 1)

        let diagDir = DatabaseLocator.diagnosticsDirectoryURL(forDatabaseURL: dbURL)
        _ = try DiagnosticsArchiveStore.persistPayload(
            Data("{\"crashDiagnostics\":[]}".utf8),
            in: diagDir,
            applyFileProtection: false
        )
        #expect(DiagnosticsArchiveStore.listEntries(in: diagDir).count == 1)

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool(fileURL: spoolURL)
        let now = Date()
        let clock = TestClock(now: now, timeZone: SyntheticFixtures.belgradeTZ)
        let service = EventService(repository: store, clock: clock, intentSpool: spool)

        // FrozenV1MigrationFixture seeds an active sleep draft; discard it first to test discard logging.
        _ = try await service.discardSleepTimer()
        _ = try await service.startSleepTimer(startedAtUtc: now.addingTimeInterval(-600))
        let stoppedSleep = try await service.stopSleepTimer()
        #expect(stoppedSleep.kind == .sleep)

        _ = try await service.startFeedTimer(side: .left, startedAtUtc: now.addingTimeInterval(-300))
        let stoppedFeed = try await service.stopFeedTimer()
        #expect(stoppedFeed.kind == .feed)

        try await spool.append(PendingIntentOp(kind: .startSleep, queuedAtUtc: now))
        try await spool.append(PendingIntentOp(kind: .stopSleep, queuedAtUtc: now.addingTimeInterval(120)))
        let replayed = try await service.replayPendingIntentSpool()
        #expect(replayed == 2)

        try await service.eraseAllData()
        #expect(FileManager.default.fileExists(atPath: diagDir.path) == false)
    }
}

private func sampleDiagnosticsMetricKitJSONData() -> Data {
    let jsonString = """
        {
          "timeStampEnd": "2026-12-01 03:17:00 +0000",
          "crashDiagnostics": [
            {
              "diagnosticMetaData": {
                "appVersion": "1.0.0",
                "appBuildVersion": "1",
                "osVersion": "iPhone OS 18.2",
                "exceptionType": 1,
                "signal": 11,
                "terminationReason": "Namespace SIGNAL, path /var/mobile/Containers/Data/Application/123"
              },
              "callStackTree": {
                "callStacks": [
                  {
                    "threadAttributed": true,
                    "callStackRootFrames": [
                      {
                        "binaryName": "SwiftUI",
                        "offsetIntoBinaryTextSegment": 120,
                        "subFrames": [
                          { "binaryName": "LittleRhythmApp", "offsetIntoBinaryTextSegment": 4096 }
                        ]
                      }
                    ]
                  }
                ]
              }
            }
          ],
          "hangDiagnostics": [
            { "diagnosticMetaData": { "appVersion": "1.0.0", "hangDuration": "2.4 sec" } }
          ]
        }
        """
    return Data(jsonString.utf8)
}
