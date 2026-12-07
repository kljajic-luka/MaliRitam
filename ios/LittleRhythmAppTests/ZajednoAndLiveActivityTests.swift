import ActivityKit
import CloudKit
import Foundation
import LittleRhythmCore
import Testing

@testable import LittleRhythmApp

@MainActor
private final class FakeSession<Attr: ActivityAttributes>: LiveActivitySession
where Attr: Sendable, Attr.ContentState: Sendable {
    let attributes: Attr
    var lifecycleState: LiveActivityLifecycleState = .active
    var updates: [Attr.ContentState] = []
    var endCount = 0
    init(_ attributes: Attr) { self.attributes = attributes }
    func update(_ content: ActivityContent<Attr.ContentState>) async { updates.append(content.state) }
    func end(_ content: ActivityContent<Attr.ContentState>?, dismissalPolicy: ActivityUIDismissalPolicy) async {
        endCount += 1
        lifecycleState = .ended
    }
}

@MainActor
private final class FakeClient<Attr: ActivityAttributes>: LiveActivityClient
where Attr: Sendable, Attr.ContentState: Sendable {
    var areActivitiesEnabled = true
    var sessions: [FakeSession<Attr>] = []
    var activities: [any LiveActivitySession<Attr>] { sessions }
    func request(attributes: Attr, content: ActivityContent<Attr.ContentState>, pushType: PushType?) throws
        -> any LiveActivitySession<Attr>
    {
        let session = FakeSession(attributes)
        session.updates.append(content.state)
        sessions.append(session)
        return session
    }
}

private actor FakeSyncAdapter: ZajednoShareSyncing {
    var accepted = 0
    func acceptCloudKitShare(_ box: ZajednoUncheckedBox<CKShare.Metadata>) async throws {}
    func recordAccepted() { accepted += 1 }
    func handleRemotePushFetch() async -> Bool { true }
}

@Suite("PR 1a: Zajedno Codec/Coordinator & Live Activity Seams")
struct ZajednoAndLiveActivityTests {
    @Test("ZajednoCloudKitCodec round-trips allow-listed records, rejects care_item, and replays cold invite")
    @MainActor
    func zajednoCodecAndCoordinatorReplay() async throws {
        let (babyId, now) = (UUID(), Date(timeIntervalSince1970: 1_765_070_400))
        let zone = CKRecordZone.ID(zoneName: ZajednoCloudKitCodec.customZoneName, ownerName: CKCurrentUserDefaultName)
        let bName = ZajednoWireRecord.babyRecordName(sharedBabyId: babyId)
        let baby = ZajednoBabyPayload(
            sharedBabyId: babyId, nickname: "M", birthDateIso: nil, createdAtUtc: now, updatedAtUtc: now,
            originDeviceId: "d1")
        let wire = ZajednoWireRecord(recordName: bName, content: .baby(baby))
        let rec = try ZajednoCloudKitCodec.encodeRecord(wire, zoneID: zone)
        #expect(ZajednoCloudKitCodec.decodeRecord(rec)?.recordName == wire.recordName)
        let careId = CKRecord.ID(recordName: "c", zoneID: zone)
        let care = CKRecord(recordType: ZajednoCloudKitCodec.recordType, recordID: careId)
        (care.encryptedValues["entityKind"], care.encryptedValues["payloadJson"]) = ("care_item", Data("{}".utf8))
        #expect(ZajednoCloudKitCodec.decodeRecord(care) == nil)
        let share = CKShare(recordZoneID: zone)
        ZajednoCloudKitCodec.setSharedBabyId(babyId, on: share)
        #expect(ZajednoCloudKitCodec.readSharedBabyId(from: share) == babyId)
        let (coord, fake) = (ZajednoSyncCoordinator(), FakeSyncAdapter())
        coord.acceptShare { sync in await (sync as? FakeSyncAdapter)?.recordAccepted() }
        coord.attach(adapter: fake)
        await coord.lastAcceptanceTask?.value
        #expect(await fake.accepted == 1)
    }

    @Test("Sleep and Feed Live Activity controllers reconcile states and cancel via DI seams")
    @MainActor
    func liveActivityControllersThroughDISeams() async {
        let (sleepClient, feedClient) = (FakeClient<SleepActivityAttributes>(), FakeClient<FeedActivityAttributes>())
        let sleepCtrl = SleepLiveActivityController(client: sleepClient, sleep: { _ in })
        let feedCtrl = FeedLiveActivityController(client: feedClient)
        var prefs = UserPreferences()
        (prefs.sleepLiveActivityEnabled, prefs.feedLiveActivityEnabled) = (true, true)
        let (startAt, tzId) = (Date(timeIntervalSince1970: 1_765_070_400), "GMT")
        let draft = ActiveSleepDraft(
            startedAtUtc: startAt, enteredTimeZoneId: tzId, enteredUtcOffsetSeconds: 0, createdAtUtc: startAt)
        await sleepCtrl.sync(
            activeSleep: draft, preferences: prefs, timeZone: .gmt, now: startAt, scheduleInProcessTransition: false)
        sleepClient.sessions[0].lifecycleState = .pending
        await sleepCtrl.sync(
            activeSleep: draft, preferences: prefs, timeZone: .gmt, now: startAt + 60,
            scheduleInProcessTransition: false)
        await sleepCtrl.endAll()
        let feed = ActiveFeedDraft(
            startedAtUtc: startAt, enteredTimeZoneId: tzId, enteredUtcOffsetSeconds: 0, activeSide: .left,
            createdAtUtc: startAt)
        await feedCtrl.sync(activeFeed: feed, preferences: prefs, timeZone: .gmt, now: startAt)
        await feedCtrl.endAll()
        #expect(sleepClient.sessions[0].updates.count == 2 && sleepClient.sessions[0].endCount == 1)
        #expect(feedClient.sessions[0].endCount == 1)
    }
}
