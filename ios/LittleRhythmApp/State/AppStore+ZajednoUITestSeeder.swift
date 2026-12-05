#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
import Foundation
import LittleRhythmCore

extension AppStore {
    func simulateFakePartnerJoinForUITest() async {
        guard let fake = zajedno.overrideSync as? ZajednoFakeSync else { return }
        await fake.simulatePartnerJoined(id: "partner-device-1", displayName: "Marko", at: clock.now)
        await tagSeededEventsForZajednoUITestIfNeeded()
        await refreshZajedno()
    }

    func configureUITestZajednoSyncIfRequested() async {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "-UITestZajednoMode"), idx + 1 < args.count else {
            return
        }
        let mode = args[idx + 1]
        let now = clock.now
        let sharingSummary = Self.makeUITestSharingSummary(now: now)
        guard let fake = Self.makeUITestFakeSync(mode: mode, sharingSummary: sharingSummary, now: now) else {
            return
        }

        if mode == "sharing" || mode == "hug" || mode == "conflict" {
            await tagSeededEventsForZajednoUITestIfNeeded()
        }
        if mode == "conflict" {
            zajedno.activeTimerConflict = ZajednoTimerConflictNotice(
                kind: .sleep,
                keptStartedAtUtc: now.addingTimeInterval(-25 * 60)
            )
        }
        zajedno.overrideSync = fake
    }

    private static func makeUITestSharingSummary(now: Date) -> ZajednoShareSummary {
        let participants = [
            ZajednoParticipant(id: "local-device-1", displayName: "Ana", isCurrentDevice: true),
            ZajednoParticipant(id: "partner-device-1", displayName: "Marko", isCurrentDevice: false),
        ]
        return ZajednoShareSummary(
            participants: participants,
            isOwner: true,
            lastSyncedAtUtc: now.addingTimeInterval(-120)
        )
    }

    private static func makeUITestFakeSync(
        mode: String,
        sharingSummary: ZajednoShareSummary,
        now: Date
    ) -> ZajednoFakeSync? {
        switch mode {
        case "off":
            return ZajednoFakeSync(
                initialState: .off,
                currentDeviceId: "local-device-1",
                currentDisplayName: "Ana"
            )
        case "waiting":
            return ZajednoFakeSync(
                initialState: .waitingForPartner,
                currentDeviceId: "local-device-1",
                currentDisplayName: "Ana"
            )
        case "unavailable":
            return ZajednoFakeSync(
                initialState: .unavailable(.noICloudAccount),
                currentDeviceId: "local-device-1",
                currentDisplayName: ""
            )
        case "sharing", "conflict":
            return ZajednoFakeSync(
                initialState: .sharing(sharingSummary),
                currentDeviceId: "local-device-1",
                currentDisplayName: "Ana"
            )
        case "hug":
            let hug = ZajednoHug(
                id: UUID(),
                fromParticipantId: "partner-device-1",
                sentAtUtc: now.addingTimeInterval(-180),
                seenAtUtc: nil
            )
            return ZajednoFakeSync(
                initialState: .sharing(sharingSummary),
                initialHugs: [hug],
                currentDeviceId: "local-device-1",
                currentDisplayName: "Ana"
            )
        default:
            return nil
        }
    }

    private func tagSeededEventsForZajednoUITestIfNeeded() async {
        guard let repository else { return }
        let active = history.filter { !$0.isDeleted }
        guard !active.isEmpty, active.allSatisfy({ $0.originDeviceId == nil }) else { return }
        for (index, event) in active.prefix(3).enumerated() {
            var copy = event
            copy.originDeviceId = index == 0 ? "partner-device-1" : "local-device-1"
            _ = try? await repository.updateEvent(copy)
        }
        await reloadAll()
    }
}
#endif
