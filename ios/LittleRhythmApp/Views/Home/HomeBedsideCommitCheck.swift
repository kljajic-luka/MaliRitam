import LittleRhythmCore
import SwiftUI

/// The soft pad check after a save (`ADR-042` decision 6, bedside spec §4): +120 ms, for one second.
///
/// It follows the store's confirmed result, never the tap, so a refused save, a timer start or an edit shows none.
/// Poništi or a newer result removes it at once, and a new tap cancels one that is still waiting.
@MainActor @Observable
final class HomeBedsideCommitCheck {
    private(set) var pad: BedsidePad?
    @ObservationIgnored private var task: Task<Void, Never>?

    func follow(_ banner: UndoBannerState?) {
        task?.cancel()
        pad = nil
        guard case .created(let event) = banner, let saved = BedsideMoment.checkedPad(for: event.kind) else { return }
        task = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(BedsideMoment.checkDelaySeconds))
            guard !Task.isCancelled else { return }
            self?.pad = saved
            try? await Task.sleep(for: .seconds(BedsideMoment.checkHoldSeconds))
            guard !Task.isCancelled else { return }
            self?.pad = nil
        }
    }

    func cancelPending() {
        if pad == nil { task?.cancel() }
    }
}
