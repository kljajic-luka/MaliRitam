import Foundation
import LittleRhythmCore
import Observation

@MainActor
@Observable
public final class ZajednoUIModel {
    public internal(set) var state: ZajednoState = .off
    public internal(set) var unseenHugs: [ZajednoHug] = []
    public internal(set) var activeTimerConflict: ZajednoTimerConflictNotice?
    public internal(set) var isWorking: Bool = false
    public internal(set) var isSendingHug: Bool = false
    public internal(set) var hugSentConfirmation: Bool = false
    public internal(set) var errorMessage: String?
    public var isShareSheetPresented: Bool = false

    var sync: any ZajednoSyncing = ZajednoDormantSync()
    var hasStartedObservation: Bool = false
    var stateTask: Task<Void, Never>?
    var changesTask: Task<Void, Never>?
    var hugConfirmationTask: Task<Void, Never>?

    var isUsingFakeSync: Bool {
        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
        return sync is ZajednoFakeSync
        #else
        return false
        #endif
    }

    init() {}
}

@MainActor
private enum ZajednoUIModelRegistry {
    static let models = NSMapTable<AppStore, ZajednoUIModel>.weakToStrongObjects()

    static func model(for store: AppStore) -> ZajednoUIModel {
        if let existing = models.object(forKey: store) {
            return existing
        }
        let created = ZajednoUIModel()
        models.setObject(created, forKey: store)
        return created
    }
}

extension AppStore {
    public var zajedno: ZajednoUIModel {
        ZajednoUIModelRegistry.model(for: self)
    }

    public var hasZajednoHomeBanner: Bool {
        let model = zajedno
        if model.activeTimerConflict != nil { return true }
        return ZajednoPresentation.latestUnseenIncomingHug(hugs: model.unseenHugs, state: model.state) != nil
    }

    public var isZajednoSharingWithPartner: Bool {
        guard case .sharing(let summary) = zajedno.state else { return false }
        return summary.participants.count >= 2
    }

    public func configureZajednoSync(_ sync: any ZajednoSyncing) {
        let model = zajedno
        model.stateTask?.cancel()
        model.changesTask?.cancel()
        model.stateTask = nil
        model.changesTask = nil
        model.hasStartedObservation = false
        model.sync = sync
        if isBootstrapped {
            Task { @MainActor [weak self] in
                await self?.startZajednoObservation()
            }
        }
    }

    public func startZajednoObservation() async {
        let model = zajedno
        guard !model.hasStartedObservation else {
            await refreshZajedno()
            return
        }
        model.hasStartedObservation = true

        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
        await configureUITestZajednoSyncIfRequested()
        #endif

        let sync = model.sync
        model.state = await sync.currentState()
        model.unseenHugs = await sync.unseenHugs()

        model.stateTask?.cancel()
        model.stateTask = Task { @MainActor [weak self] in
            for await nextState in sync.stateUpdates() {
                guard let self, !Task.isCancelled else { break }
                self.zajedno.state = nextState
                self.zajedno.unseenHugs = await sync.unseenHugs()
            }
        }

        model.changesTask?.cancel()
        model.changesTask = Task { @MainActor [weak self] in
            for await change in sync.remoteChanges() {
                guard let self, !Task.isCancelled else { break }
                await self.handleZajednoRemoteChange(change)
            }
        }
    }

    public func refreshZajedno() async {
        let model = zajedno
        let sync = model.sync
        model.state = await sync.currentState()
        model.unseenHugs = await sync.unseenHugs()
    }

    public func enableZajednoAndOpenInvite(displayName: String) async {
        let model = zajedno
        guard !model.isWorking else { return }
        model.isWorking = true
        model.errorMessage = nil
        defer { model.isWorking = false }

        let sanitized = ZajednoDisplayName.sanitized(displayName)
        do {
            if !sanitized.isEmpty {
                try await model.sync.setDisplayName(sanitized)
            }
            try await model.sync.enable()
            await refreshZajedno()
            if case .unavailable = model.state { return }
            if !sanitized.isEmpty {
                _ = await updatePreferences { $0.optionalCaregiverName = sanitized }
            }
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            model.isShareSheetPresented = true
        } catch {
            await refreshZajedno()
            model.errorMessage = l10n.zajednoActionError
        }
    }

    @discardableResult
    public func saveZajednoDisplayName(_ rawName: String) async -> Bool {
        let model = zajedno
        let sanitized = ZajednoDisplayName.sanitized(rawName)
        guard !sanitized.isEmpty, !model.isWorking else { return false }
        model.isWorking = true
        model.errorMessage = nil
        defer { model.isWorking = false }

        do {
            try await model.sync.setDisplayName(sanitized)
            _ = await updatePreferences { $0.optionalCaregiverName = sanitized }
            await refreshZajedno()
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            postAccessibilityAnnouncement(l10n.zajednoDisplayNameSaved, delayMilliseconds: 150)
            return true
        } catch {
            model.errorMessage = l10n.zajednoActionError
            return false
        }
    }

    public func sendZajednoHug() async {
        let model = zajedno
        guard case .sharing = model.state, !model.isSendingHug, !model.hugSentConfirmation else { return }
        model.isSendingHug = true
        model.errorMessage = nil
        defer { model.isSendingHug = false }

        do {
            try await model.sync.sendHug()
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            model.hugConfirmationTask?.cancel()
            model.hugSentConfirmation = true
            postAccessibilityAnnouncement(l10n.zajednoHugSentConfirmation, delayMilliseconds: 150)
            model.hugConfirmationTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(2.5))
                guard !Task.isCancelled else { return }
                self?.zajedno.hugSentConfirmation = false
            }
        } catch {
            model.errorMessage = l10n.zajednoActionError
        }
    }

    public func acknowledgeIncomingHug() async {
        let model = zajedno
        guard
            let latest = ZajednoPresentation.latestUnseenIncomingHug(
                hugs: model.unseenHugs,
                state: model.state
            )
        else {
            return
        }
        model.errorMessage = nil
        do {
            try await model.sync.markHugsSeen(through: latest.hug.sentAtUtc)
            model.unseenHugs = await model.sync.unseenHugs()
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            postAccessibilityAnnouncement(l10n.zajednoHugAcknowledgedAnnouncement, delayMilliseconds: 150)
        } catch {
            model.errorMessage = l10n.zajednoActionError
        }
    }

    public func dismissZajednoTimerConflict() {
        guard zajedno.activeTimerConflict != nil else { return }
        zajedno.activeTimerConflict = nil
        haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
        postAccessibilityAnnouncement(l10n.zajednoConflictDismissedNote, delayMilliseconds: 150)
    }

    public func stopZajednoSharing() async {
        let model = zajedno
        guard !model.isWorking else { return }
        model.isWorking = true
        model.errorMessage = nil
        defer { model.isWorking = false }

        do {
            try await model.sync.stopSharing()
            model.hugConfirmationTask?.cancel()
            model.hugConfirmationTask = nil
            model.activeTimerConflict = nil
            model.unseenHugs = []
            model.hugSentConfirmation = false
            model.isShareSheetPresented = false
            await refreshZajedno()
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            postAccessibilityAnnouncement(l10n.zajednoStopSharingAnnouncement, delayMilliseconds: 150)
        } catch {
            model.errorMessage = l10n.zajednoActionError
        }
    }

    public func resetZajednoUIAfterErase() async {
        let model = zajedno
        model.hugConfirmationTask?.cancel()
        model.hugConfirmationTask = nil
        model.activeTimerConflict = nil
        model.unseenHugs = []
        model.hugSentConfirmation = false
        model.isShareSheetPresented = false
        model.errorMessage = nil
        await refreshZajedno()
    }

    public func zajednoAuthorLine(for event: BabyEvent, in timeZone: TimeZone) -> String? {
        ZajednoPresentation.authorLine(for: event, state: zajedno.state, timeZone: timeZone)
    }

    private func handleZajednoRemoteChange(_ change: ZajednoRemoteChange) async {
        switch change {
        case .timerMerged(let kind, let keptStartedAtUtc):
            zajedno.activeTimerConflict = ZajednoTimerConflictNotice(
                kind: kind,
                keptStartedAtUtc: keptStartedAtUtc
            )
            await reloadAll()
        case .hugReceived:
            zajedno.unseenHugs = await zajedno.sync.unseenHugs()
        case .sleepStarted, .sleepEnded, .feedEnded, .diaperLogged, .historyChanged:
            await reloadAll()
        }
    }
}
