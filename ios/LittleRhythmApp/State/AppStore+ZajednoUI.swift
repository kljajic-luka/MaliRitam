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
    public internal(set) var notificationPermissionState: ZajednoNotificationPermissionState = .unknown
    public var isShareSheetPresented: Bool = false
    public var activeCloudShareSession: ZajednoCloudShareSession?

    var overrideSync: (any ZajednoSyncing)?
    var hasStartedObservation: Bool = false
    var stateTask: Task<Void, Never>?
    var changesTask: Task<Void, Never>?
    var runtimeAlertTask: Task<Void, Never>?
    var hugConfirmationTask: Task<Void, Never>?
    var pendingRemoteReload: Bool = false

    var isUsingFakeSync: Bool {
        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
        return overrideSync is ZajednoFakeSync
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

    var activeZajednoSync: any ZajednoSyncing {
        zajedno.overrideSync ?? zajednoSync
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
        model.overrideSync = sync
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

        let sync = activeZajednoSync
        let stateStream = sync.stateUpdates()
        let changeStream = sync.remoteChanges()
        applyObservedZajednoState(await sync.currentState())
        model.unseenHugs = await sync.unseenHugs()

        model.stateTask?.cancel()
        model.stateTask = Task { @MainActor [weak self] in
            for await nextState in stateStream {
                guard let self, !Task.isCancelled else { break }
                self.applyObservedZajednoState(nextState)
                self.zajedno.unseenHugs = await sync.unseenHugs()
            }
        }

        model.changesTask?.cancel()
        model.changesTask = Task { @MainActor [weak self] in
            for await change in changeStream {
                guard let self, !Task.isCancelled else { break }
                await self.handleZajednoRemoteChange(change)
            }
        }
    }

    func restartZajednoObservationIfStarted() async {
        let model = zajedno
        guard model.hasStartedObservation, model.overrideSync == nil else { return }
        model.stateTask?.cancel()
        model.changesTask?.cancel()
        model.stateTask = nil
        model.changesTask = nil
        model.hasStartedObservation = false
        await startZajednoObservation()
    }

    public func refreshZajedno() async {
        let model = zajedno
        let sync = activeZajednoSync
        applyObservedZajednoState(await sync.currentState())
        model.unseenHugs = await sync.unseenHugs()
    }

    public func retryZajednoAvailability() async {
        let model = zajedno
        guard !model.isWorking else { return }
        model.isWorking = true
        model.errorMessage = nil
        defer { model.isWorking = false }

        if let runtime = zajednoRuntime, model.overrideSync == nil {
            await runtime.recheckAvailability()
        }
        await refreshZajedno()
    }

    public func enableZajednoAndOpenInvite(displayName: String) async {
        let model = zajedno
        guard !model.isWorking else { return }
        model.isWorking = true
        model.errorMessage = nil
        defer { model.isWorking = false }

        let sync = activeZajednoSync
        let sanitized = ZajednoDisplayName.sanitized(displayName)
        do {
            if !sanitized.isEmpty {
                try await sync.setDisplayName(sanitized)
            }
            try await sync.enable()
            await refreshZajedno()
            if case .unavailable = model.state { return }
            if !sanitized.isEmpty {
                _ = await updatePreferences { $0.optionalCaregiverName = sanitized }
            }
            try await presentZajednoInviteUI(model: model)
        } catch {
            await handleZajednoActionError(error, model: model)
        }
    }

    public func openZajednoInviteSheet() async {
        let model = zajedno
        guard !model.isWorking else { return }
        model.isWorking = true
        model.errorMessage = nil
        defer { model.isWorking = false }

        do {
            try await presentZajednoInviteUI(model: model)
        } catch {
            await handleZajednoActionError(error, model: model)
        }
    }
}
