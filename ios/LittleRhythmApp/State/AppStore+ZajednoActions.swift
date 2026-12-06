import Foundation
import LittleRhythmCore

extension AppStore {
    @discardableResult
    public func saveZajednoDisplayName(_ rawName: String) async -> Bool {
        let model = zajedno
        let sanitized = ZajednoDisplayName.sanitized(rawName)
        guard !sanitized.isEmpty, !model.isWorking else { return false }
        model.isWorking = true
        model.errorMessage = nil
        defer { model.isWorking = false }

        let sync = activeZajednoSync
        do {
            try await sync.setDisplayName(sanitized)
            _ = await updatePreferences { $0.optionalCaregiverName = sanitized }
            await refreshZajedno()
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            postAccessibilityAnnouncement(l10n.zajednoDisplayNameSaved, delayMilliseconds: 150)
            return true
        } catch {
            model.errorMessage = l10n.zajednoErrorMessage(for: ZajednoSyncErrorClassifier.classify(error))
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
            try await activeZajednoSync.sendHug()
            guard case .sharing = model.state else { return }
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
            model.errorMessage = l10n.zajednoErrorMessage(for: ZajednoSyncErrorClassifier.classify(error))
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
        let sync = activeZajednoSync
        do {
            try await sync.markHugsSeen(through: latest.hug.sentAtUtc)
            model.unseenHugs = await sync.unseenHugs()
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            postAccessibilityAnnouncement(l10n.zajednoHugAcknowledgedAnnouncement, delayMilliseconds: 150)
        } catch {
            model.errorMessage = l10n.zajednoErrorMessage(for: ZajednoSyncErrorClassifier.classify(error))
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
            try await activeZajednoSync.stopSharing()
            clearTransientZajednoUIState(model)
            await refreshZajedno()
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            postAccessibilityAnnouncement(l10n.zajednoStopSharingAnnouncement, delayMilliseconds: 150)
        } catch {
            model.errorMessage = l10n.zajednoErrorMessage(for: ZajednoSyncErrorClassifier.classify(error))
        }
    }

    public func resetZajednoUIAfterErase() async {
        let model = zajedno
        clearTransientZajednoUIState(model)
        model.errorMessage = nil
        await refreshZajedno()
    }

    public func zajednoAuthorLine(for event: BabyEvent, in timeZone: TimeZone) -> String? {
        ZajednoPresentation.authorLine(for: event, state: zajedno.state, timeZone: timeZone)
    }

    func presentZajednoInviteUI(model: ZajednoUIModel) async throws {
        if model.isUsingFakeSync || model.overrideSync != nil {
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            model.isShareSheetPresented = true
            return
        }
        if let shareProvider = zajednoShareProvider,
            let session = try await makeZajednoCloudShareSession(using: shareProvider)
        {
            haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
            model.activeCloudShareSession = session
            return
        }
        haptics.playSoftTick(enabled: preferences.hapticsEnabled, clock: clock)
        model.isShareSheetPresented = true
    }

    func handleZajednoActionError(_ error: any Error, model: ZajednoUIModel) async {
        if let reason = zajednoRuntime?.unavailableReason(from: error) {
            model.state = .unavailable(reason)
            model.errorMessage = nil
        } else {
            await refreshZajedno()
            model.errorMessage = l10n.zajednoErrorMessage(for: ZajednoSyncErrorClassifier.classify(error))
        }
    }

    func applyObservedZajednoState(_ nextState: ZajednoState) {
        let model = zajedno
        if nextState == .off {
            clearTransientZajednoUIState(model)
        }
        model.state = nextState
    }

    func clearTransientZajednoUIState(_ model: ZajednoUIModel) {
        model.hugConfirmationTask?.cancel()
        model.hugConfirmationTask = nil
        model.activeTimerConflict = nil
        model.unseenHugs = []
        model.hugSentConfirmation = false
        model.isShareSheetPresented = false
        model.activeCloudShareSession = nil
    }

    func handleZajednoRemoteChange(_ change: ZajednoRemoteChange) async {
        switch change {
        case .timerMerged(let kind, let keptStartedAtUtc):
            zajedno.activeTimerConflict = ZajednoTimerConflictNotice(
                kind: kind,
                keptStartedAtUtc: keptStartedAtUtc
            )
            await reloadAllFromZajednoRemote()
        case .hugReceived:
            zajedno.unseenHugs = await activeZajednoSync.unseenHugs()
        case .sleepStarted, .sleepEnded, .feedEnded, .diaperLogged, .historyChanged:
            await reloadAllFromZajednoRemote()
        }
    }
}
