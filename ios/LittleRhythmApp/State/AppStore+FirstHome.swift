import Foundation
import LittleRhythmCore

/// First launch without Welcome steps (`FD #32` FL-D2): the real Home opens as soon as the records have loaded.
extension AppStore {
    /// Records once, without a haptic, that this install has opened its first writable Home. It keeps the meaning of
    /// `hasCompletedOnboarding`, is never derived from an empty journal, and is set again after an erase.
    func markFirstHomeOpened() async {
        guard isBootstrapped, canPersistUserWrites, !preferences.hasCompletedOnboarding else { return }
        _ = await updatePreferences { $0.hasCompletedOnboarding = true }
    }

    /// `Pokušaj ponovo` on the loading screen after the first load failed.
    func retryFirstLoad() async {
        dismissError()
        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
        firstLoadSimulation = nil
        #endif
        await reloadAll()
    }
}

#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
/// `-UITestFirstLoad locked|failed`: holds the first load the way a locked phone or a read error does.
enum FirstLoadSimulation: String {
    case locked, failed

    static var requested: FirstLoadSimulation? {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-UITestFirstLoad"), index + 1 < args.count else { return nil }
        return FirstLoadSimulation(rawValue: args[index + 1])
    }
}
#endif
