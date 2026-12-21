import Foundation

/// The three pinned Home log pads (`ADR-042`, bedside spec §2).
public enum BedsidePad: String, CaseIterable, Hashable, Sendable {
    case feed
    case diaper
    case sleep
}

/// One choice in the matte tray above the pads (`ADR-042` decision 2).
/// The rule never marks a choice as selected or suggested.
public enum BedsideTrayChoice: Equatable, Hashable, Sendable {
    /// Saves a diaper of this type.
    case diaper(DiaperType)
    /// Starts the nursing timer on this side (`.left` or `.right` only).
    case nursing(BreastSide)
    /// Saves one bottle with the amount shown under the choice.
    case bottle(volumeMl: Int)
}

/// What a single pad tap does (`ADR-042` decision 1). No action opens a sheet.
public enum BedsidePadAction: Equatable, Hashable, Sendable {
    case startSleep
    case stopSleep
    case stopNursing
    /// Saves one bottle. The amount is the one the pad displays, so the label and the save share one value.
    case saveUsualBottle(volumeMl: Int)
    case openTray([BedsideTrayChoice])

    /// True when the tap itself writes or changes the pad's word, which arms the 1.0 s guard.
    public var commitsOnTap: Bool {
        if case .openTray = self { return false }
        return true
    }
}

/// The running timers that change what a pad means.
public struct BedsideTimerState: Equatable, Hashable, Sendable {
    public var isSleepRunning: Bool
    public var isNursingRunning: Bool

    public init(isSleepRunning: Bool, isNursingRunning: Bool) {
        self.isSleepRunning = isSleepRunning
        self.isNursingRunning = isNursingRunning
    }

    public static let allStates: [BedsideTimerState] = [false, true].flatMap { sleep in
        [false, true].map { BedsideTimerState(isSleepRunning: sleep, isNursingRunning: $0) }
    }
}

/// Pure pad rule for the one-tap bedside Home (`FD #30`, `ADR-042`, spec §2).
///
/// Each pad answers only to its own timer: a running sleep never changes the feed or diaper pad,
/// and a running nursing timer never changes the sleep or diaper pad.
public enum BedsidePadRule {
    public static func action(
        for pad: BedsidePad, timers: BedsideTimerState, feedingMode: FeedingMode, usualBottleVolumeMl: Double
    ) -> BedsidePadAction {
        switch pad {
        case .sleep:
            return timers.isSleepRunning ? .stopSleep : .startSleep
        case .diaper:
            return .openTray([.diaper(.wet), .diaper(.dirty), .diaper(.both)])
        case .feed:
            if timers.isNursingRunning { return .stopNursing }
            let bottle = bottleVolumeMl(usualBottleVolumeMl)
            switch feedingMode {
            case .formula:
                return .saveUsualBottle(volumeMl: bottle)
            case .breastfeeding:
                return .openTray([.nursing(.left), .nursing(.right)])
            case .combo:
                return .openTray([.nursing(.left), .nursing(.right), .bottle(volumeMl: bottle)])
            }
        }
    }

    /// Whole millilitres inside the app's bottle limits; a non-finite value falls back to the default.
    public static func bottleVolumeMl(_ raw: Double) -> Int {
        let safe = raw.isFinite ? raw : UserPreferences.defaultBottleVolumeMl
        return Int(UserPreferences.clampedBottleVolumeMl(safe).rounded())
    }
}

// Scratch: harmless comment to prove the Mac gate builds and tests a Swift PR. Never merged.
