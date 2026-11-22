import AppIntents
import Foundation
import LittleRhythmCore

#if canImport(WidgetKit) && os(iOS)
import WidgetKit
#endif

public enum FeedMethodAppEnum: String, AppEnum, Sendable {
    case breast
    case bottle

    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Način hranjenja"

    public static let caseDisplayRepresentations: [FeedMethodAppEnum: DisplayRepresentation] = [
        .breast: "Dojenje",
        .bottle: "Flašica"
    ]

    public var coreValue: FeedMethod {
        switch self {
        case .breast: return .breast
        case .bottle: return .bottle
        }
    }
}

public enum DiaperTypeAppEnum: String, AppEnum, Sendable {
    case wet
    case dirty
    case both

    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Stanje pelene"

    public static let caseDisplayRepresentations: [DiaperTypeAppEnum: DisplayRepresentation] = [
        .wet: "Mokra",
        .dirty: "Prljava",
        .both: "Oba"
    ]

    public var coreValue: DiaperType {
        switch self {
        case .wet: return .wet
        case .dirty: return .dirty
        case .both: return .both
        }
    }
}

public enum BreastSideAppEnum: String, AppEnum, Sendable {
    case left
    case right

    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Strana dojenja"

    public static let caseDisplayRepresentations: [BreastSideAppEnum: DisplayRepresentation] = [
        .left: "Leva",
        .right: "Desna"
    ]

    public var coreValue: BreastSide {
        switch self {
        case .left: return .left
        case .right: return .right
        }
    }
}

private enum IntentStorageBridge {
    static func makeService() throws -> EventService {
        let dbURL = try DatabaseLocator.defaultDatabaseURL()
        let repo = try SQLiteEventStore(databaseURL: dbURL)
        return EventService(
            repository: repo,
            clock: SystemClock(),
            widgetProjectionStore: WidgetProjectionStore()
        )
    }

    @MainActor
    static func notifyMutationAndSyncLiveActivity(using service: EventService) async {
        if let prefs = try? await service.loadPreferences(),
           let home = try? await service.homeSnapshot() {
            let tz = TimeZone.current
            await SleepLiveActivityController().sync(
                activeSleep: home.activeSleep,
                preferences: prefs,
                timeZone: tz
            )
            await FeedLiveActivityController().sync(
                activeFeed: home.activeFeed,
                preferences: prefs,
                timeZone: tz
            )
        }
        #if canImport(WidgetKit) && os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        NotificationCenter.default.post(name: .littleRhythmStoreDidMutate, object: nil)
    }
}

/// Siri & Action Button intent to log a feeding observation after device unlock.
public struct LogFeedIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zabeleži hranjenje"
    public static let description = IntentDescription("Dodaje zapis hranjenja u Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @Parameter(title: "Način")
    public var method: FeedMethodAppEnum?

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try IntentStorageBridge.makeService()
        let prefs = (try? await service.loadPreferences()) ?? UserPreferences()
        let details = FeedDetails(method: method?.coreValue)
        _ = try await service.logFeed(offset: .now, details: details)
        await IntentStorageBridge.notifyMutationAndSyncLiveActivity(using: service)

        let message = prefs.preferredLocale == .srLatn
            ? "Hranjenje je zabeleženo."
            : "Feed recorded."
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

/// Siri & Action Button intent to log a diaper observation after device unlock.
public struct LogDiaperIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zabeleži pelenu"
    public static let description = IntentDescription("Dodaje zapis pelene u Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @Parameter(title: "Stanje")
    public var diaperType: DiaperTypeAppEnum?

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try IntentStorageBridge.makeService()
        let prefs = (try? await service.loadPreferences()) ?? UserPreferences()
        let details = DiaperDetails(diaperType: diaperType?.coreValue)
        _ = try await service.logDiaper(offset: .now, details: details)
        await IntentStorageBridge.notifyMutationAndSyncLiveActivity(using: service)

        let message = prefs.preferredLocale == .srLatn
            ? "Pelena je zabeležena."
            : "Diaper recorded."
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

/// Siri & Action Button intent to start the persistent local sleep timer after device unlock.
public struct StartSleepIntent: AppIntent {
    public static let title: LocalizedStringResource = "Pokreni spavanje"
    public static let description = IntentDescription("Pokreće lokalni tajmer spavanja u aplikaciji Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try IntentStorageBridge.makeService()
        let prefs = (try? await service.loadPreferences()) ?? UserPreferences()
        let l10n = L10n(locale: prefs.preferredLocale)

        do {
            _ = try await service.startSleepTimer()
            await IntentStorageBridge.notifyMutationAndSyncLiveActivity(using: service)
            let message = prefs.preferredLocale == .srLatn
                ? "Tajmer spavanja je pokrenut."
                : "Sleep timer started."
            return .result(dialog: IntentDialog(stringLiteral: message))
        } catch let error as StorageError where error == .activeSleepAlreadyRunning {
            return .result(dialog: IntentDialog(stringLiteral: l10n.errorMessage(for: error)))
        }
    }
}

/// Siri & Action Button intent to stop the active local sleep timer after device unlock.
public struct StopSleepIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zaustavi spavanje"
    public static let description = IntentDescription("Zaustavlja i čuva aktivno spavanje u aplikaciji Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try IntentStorageBridge.makeService()
        let prefs = (try? await service.loadPreferences()) ?? UserPreferences()
        let l10n = L10n(locale: prefs.preferredLocale)

        do {
            let event = try await service.stopSleepTimer()
            await IntentStorageBridge.notifyMutationAndSyncLiveActivity(using: service)
            let duration = SerbianFormatter.formatDuration(
                seconds: event.sleepDurationSeconds ?? 0,
                locale: prefs.preferredLocale
            )
            let message = prefs.preferredLocale == .srLatn
                ? "Spavanje je sačuvano (\(duration))."
                : "Sleep saved (\(duration))."
            return .result(dialog: IntentDialog(stringLiteral: message))
        } catch let error as StorageError where error == .noActiveSleepDraft {
            return .result(dialog: IntentDialog(stringLiteral: l10n.errorMessage(for: error)))
        }
    }
}

/// Siri & Action Button intent to start the persistent local dual-side nursing timer after device unlock.
public struct StartFeedTimerIntent: AppIntent {
    public static let title: LocalizedStringResource = "Pokreni dojenje"
    public static let description = IntentDescription("Pokreće lokalni tajmer dojenja u aplikaciji Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @Parameter(title: "Strana")
    public var side: BreastSideAppEnum?

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try IntentStorageBridge.makeService()
        let prefs = (try? await service.loadPreferences()) ?? UserPreferences()
        let l10n = L10n(locale: prefs.preferredLocale)
        let selectedSide = side?.coreValue ?? .left

        do {
            _ = try await service.startFeedTimer(side: selectedSide)
            await IntentStorageBridge.notifyMutationAndSyncLiveActivity(using: service)
            let sideLabel = l10n.sideName(selectedSide)
            let message = prefs.preferredLocale == .srLatn
                ? "Tajmer dojenja je pokrenut (\(sideLabel) strana)."
                : "Nursing timer started (\(sideLabel) side)."
            return .result(dialog: IntentDialog(stringLiteral: message))
        } catch let error as StorageError where error == .activeFeedAlreadyRunning {
            return .result(dialog: IntentDialog(stringLiteral: l10n.errorMessage(for: error)))
        }
    }
}

/// Siri & Action Button intent to stop and save the active local nursing timer after device unlock.
public struct StopFeedTimerIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zaustavi dojenje"
    public static let description = IntentDescription("Zaustavlja i čuva aktivni tajmer dojenja u aplikaciji Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try IntentStorageBridge.makeService()
        let prefs = (try? await service.loadPreferences()) ?? UserPreferences()
        let l10n = L10n(locale: prefs.preferredLocale)

        do {
            let event = try await service.stopFeedTimer()
            await IntentStorageBridge.notifyMutationAndSyncLiveActivity(using: service)
            let totalSeconds: TimeInterval
            if case let .feed(details) = event.payload {
                totalSeconds = TimeInterval((details.leftDurationSeconds ?? 0) + (details.rightDurationSeconds ?? 0))
            } else {
                totalSeconds = 0
            }
            let duration = SerbianFormatter.formatDuration(
                seconds: totalSeconds,
                locale: prefs.preferredLocale
            )
            let message = prefs.preferredLocale == .srLatn
                ? "Dojenje je sačuvano (\(duration))."
                : "Nursing saved (\(duration))."
            return .result(dialog: IntentDialog(stringLiteral: message))
        } catch let error as StorageError where error == .noActiveFeedDraft {
            return .result(dialog: IntentDialog(stringLiteral: l10n.errorMessage(for: error)))
        }
    }
}

public struct LittleRhythmShortcutsProvider: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogFeedIntent(),
            phrases: [
                "Zabeleži hranjenje u \(.applicationName)",
                "Log feed in \(.applicationName)"
            ],
            shortTitle: "Zabeleži hranjenje",
            systemImageName: "drop.fill"
        )
        AppShortcut(
            intent: LogDiaperIntent(),
            phrases: [
                "Zabeleži pelenu u \(.applicationName)",
                "Log diaper in \(.applicationName)"
            ],
            shortTitle: "Zabeleži pelenu",
            systemImageName: "leaf.fill"
        )
        AppShortcut(
            intent: StartSleepIntent(),
            phrases: [
                "Pokreni spavanje u \(.applicationName)",
                "Start sleep in \(.applicationName)"
            ],
            shortTitle: "Pokreni spavanje",
            systemImageName: "moon.zzz.fill"
        )
        AppShortcut(
            intent: StopSleepIntent(),
            phrases: [
                "Zaustavi spavanje u \(.applicationName)",
                "Stop sleep in \(.applicationName)"
            ],
            shortTitle: "Zaustavi spavanje",
            systemImageName: "sunrise.fill"
        )
        AppShortcut(
            intent: StartFeedTimerIntent(),
            phrases: [
                "Pokreni dojenje u \(.applicationName)",
                "Start nursing in \(.applicationName)"
            ],
            shortTitle: "Pokreni dojenje",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: StopFeedTimerIntent(),
            phrases: [
                "Zaustavi dojenje u \(.applicationName)",
                "Stop nursing in \(.applicationName)"
            ],
            shortTitle: "Zaustavi dojenje",
            systemImageName: "checkmark.circle.fill"
        )
    }
}
