import Foundation
import LittleRhythmCore
import Testing

@testable import LittleRhythmApp

final class MutableTestClock: Clock, @unchecked Sendable {
    private let lock = NSLock()
    private var (storedNow, storedMonotonic) = (Date(timeIntervalSince1970: 1_765_070_400), 1000.0)
    let timeZone = TimeZone(identifier: "Europe/Belgrade") ?? .gmt
    var now: Date { lock.withLock { storedNow } }
    func monotonicSample() -> MonotonicSample? {
        lock.withLock { MonotonicSample(bootSessionId: "b1", continuousSeconds: storedMonotonic) }
    }
    func advance(by seconds: TimeInterval) {
        lock.withLock {
            storedNow += seconds
            storedMonotonic += seconds
        }
    }
}

private struct IsolatedEnv {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("LRAppT-\(UUID().uuidString)")
    init() { try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true) }
    func url(_ name: String) -> URL { root.appendingPathComponent(name) }
    func cleanup() { try? FileManager.default.removeItem(at: root) }
    var proj: WidgetProjectionStore { .init(fileURL: url("P.json")) }
    var spool: PendingIntentSpool { .init(fileURL: url("Spool.jsonl")) }
    func makeSvc(_ clock: MutableTestClock) throws -> (SQLiteEventStore, EventService) {
        let repo = try SQLiteEventStore(
            databaseURL: url("db.sqlite"), applyFileProtection: false, excludeFromBackup: true)
        let svc = EventService(repository: repo, clock: clock, widgetProjectionStore: proj, intentSpool: spool)
        return (repo, svc)
    }
    @MainActor
    func makeStore(_ clock: MutableTestClock) throws -> AppStore {
        let (repo, svc) = try makeSvc(clock)
        return AppStore(
            service: svc, careService: CareTherapyService(repository: repo, eventRepository: repo, clock: clock),
            repository: repo, clock: clock, widgetProjectionStore: proj,
            protectedDataAvailable: { true }, databaseURLProvider: { url("db.sqlite") },
            widgetTimelineReloader: {}, isIsolatedTestStore: true)
    }
}

@Suite("PR 1a: Host Isolation, AppStore, IntentBridge & Diagnostics")
struct AppStoreIntentsDiagnosticsTests {
    @Test("Debug host skips live store and isolated AppStore keeps default DB untouched")
    @MainActor
    func isolatedAppStoreAndRestoreSync() async throws {
        #expect(AppStore.isRunningInXCTestHost == true)
        let liveDB = URL.applicationSupportDirectory.appending(path: "LittleRhythm/little-rhythm.sqlite")
        func mtime() -> Date? {
            try? FileManager.default.attributesOfItem(atPath: liveDB.path)[.modificationDate] as? Date
        }
        let modBefore = mtime()
        let (env, clock) = (IsolatedEnv(), MutableTestClock())
        defer { env.cleanup() }
        let store = try env.makeStore(clock)
        await store.reloadAll()
        let logged = await store.logDiaper(offset: .now, details: DiaperDetails(diaperType: .wet))
        let slept = await store.startSleep()
        #expect(store.canPersistUserWrites && logged && store.undoBanner != nil && slept)
        clock.advance(by: 600)
        let repo = try #require(store.repository)
        let data = try await JSONBackupCodec.exportBackup(from: repo, appVersion: "1.0", now: clock.now)
        let preview = try store.previewJSONBackup(data: data, passphrase: nil, mode: .replaceAll)
        #expect(await store.restoreJSONBackup(preview, mode: .replaceAll)?.restoredEvents == 1)
        #expect(mtime() == modBefore)
    }

    @Test("IntentExecutionBridge spools locked ops and DiagnosticsManager uses isolated dir")
    func intentSpoolAndIsolatedDiagnostics() async throws {
        let (env, clock) = (IsolatedEnv(), MutableTestClock())
        defer { env.cleanup() }
        let bridgeEnv = IntentExecutionBridge.Environment(
            isProtectedDataAvailable: { false }, makeSpool: { env.spool },
            makeContext: {
                let (repo, svc) = try env.makeSvc(clock)
                return .init(repository: repo, service: svc, spool: env.spool, clock: clock)
            },
            makeClock: { clock }, widgetProjectionStore: { env.proj },
            notifyMutationAndSyncLiveActivity: { _ in }, reloadWidgetsAndNotifyStore: {})
        let out = try await IntentExecutionBridge.executeOrSpool(
            kind: .logDiaper, diaperType: .wet, environment: bridgeEnv
        ) { ctx in try await ctx.service.logDiaper(offset: .now, details: DiaperDetails(diaperType: .wet)) }
        let isSpooled = if case .spooled = out { true } else { false }
        let replayed = try await env.makeSvc(clock).1.replayPendingIntentSpool()
        #expect(isSpooled && replayed == 1)
        let diag = DiagnosticsManager(diagnosticsDirectoryURL: { env.url("Diagnostics") }, applyFileProtection: false)
        let raw = Data("{\"appVersion\":\"1.0\",\"crashDiagnostics\":[{\"terminationReason\":\"/Users/x\"}]}".utf8)
        diag.persistMetricKitDiagnosticData(raw, recordedAt: clock.now)
        #expect(diag.loadPersistedMetricKitSummaries().count == 1)
    }
}
