import AppIntents
import Foundation
import LittleRhythmCore

public enum FeedMethodAppEnum: String, AppEnum, Sendable {
    case breast
    case bottle

    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Način hranjenja"

    public static let caseDisplayRepresentations: [FeedMethodAppEnum: DisplayRepresentation] = [
        .breast: "Dojenje",
        .bottle: "Flašica",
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
        .both: "Oba",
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
        .right: "Desna",
    ]

    public var coreValue: BreastSide {
        switch self {
        case .left: return .left
        case .right: return .right
        }
    }
}

/// Siri & Action Button intent to log a feeding observation (spooled safely if Class A DB is locked).
public struct LogFeedIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zabeleži hranjenje"
    public static let description = IntentDescription("Dodaje zapis hranjenja u Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    @Parameter(title: "Način")
    public var method: FeedMethodAppEnum?

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let feedMethod = method?.coreValue
        let outcome = try await IntentExecutionBridge.executeOrSpool(
            kind: .logFeed,
            feedMethod: feedMethod
        ) { context -> String in
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            _ = try await context.service.logFeed(offset: .now, details: FeedDetails(method: feedMethod))
            await IntentExecutionBridge.notifyMutationAndSyncLiveActivity(using: context.service)
            return prefs.preferredLocale == .srLatn ? "Hranjenje je zabeleženo." : "Feed recorded."
        }
        let dialog = await Self.dialogMessage(from: outcome, kind: .logFeed)
        return .result(dialog: dialog)
    }

    fileprivate static func dialogMessage(
        from outcome: PendingIntentOutcome<String>,
        kind: PendingIntentOperationKind
    ) async -> IntentDialog {
        switch outcome {
        case .committed(let message):
            return IntentDialog(stringLiteral: message)
        case .spooled:
            let locale = await IntentExecutionBridge.fallbackLocale()
            let text = IntentExecutionBridge.spooledDialogMessage(for: kind, locale: locale)
            return IntentDialog(stringLiteral: text)
        }
    }
}

/// Siri & Action Button intent to log a diaper observation (spooled safely if Class A DB is locked).
public struct LogDiaperIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zabeleži pelenu"
    public static let description = IntentDescription("Dodaje zapis pelene u Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    @Parameter(title: "Stanje")
    public var diaperType: DiaperTypeAppEnum?

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let selectedType = diaperType?.coreValue
        let outcome = try await IntentExecutionBridge.executeOrSpool(
            kind: .logDiaper,
            diaperType: selectedType
        ) { context -> String in
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            _ = try await context.service.logDiaper(offset: .now, details: DiaperDetails(diaperType: selectedType))
            await IntentExecutionBridge.notifyMutationAndSyncLiveActivity(using: context.service)
            return prefs.preferredLocale == .srLatn ? "Pelena je zabeležena." : "Diaper recorded."
        }
        return .result(dialog: await LogFeedIntent.dialogMessage(from: outcome, kind: .logDiaper))
    }
}

/// Siri & Action Button intent to start the persistent local sleep timer.
public struct StartSleepIntent: AppIntent {
    public static let title: LocalizedStringResource = "Pokreni spavanje"
    public static let description = IntentDescription("Pokreće lokalni tajmer spavanja u aplikaciji Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await IntentExecutionBridge.executeOrSpool(kind: .startSleep) { context -> String in
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            let l10n = L10n(locale: prefs.preferredLocale)
            do {
                _ = try await context.service.startSleepTimer()
                await IntentExecutionBridge.notifyMutationAndSyncLiveActivity(using: context.service)
                return prefs.preferredLocale == .srLatn ? "Tajmer spavanja je pokrenut." : "Sleep timer started."
            } catch let error as StorageError where error == .activeSleepAlreadyRunning {
                return l10n.errorMessage(for: error)
            }
        }
        return .result(dialog: await LogFeedIntent.dialogMessage(from: outcome, kind: .startSleep))
    }
}

/// Siri & Action Button intent to stop the active local sleep timer.
public struct StopSleepIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zaustavi spavanje"
    public static let description = IntentDescription("Zaustavlja i čuva aktivno spavanje u aplikaciji Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await IntentExecutionBridge.executeOrSpool(kind: .stopSleep) { context -> String in
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            let l10n = L10n(locale: prefs.preferredLocale)
            do {
                let event = try await context.service.stopSleepTimer()
                await IntentExecutionBridge.notifyMutationAndSyncLiveActivity(using: context.service)
                let duration = SerbianFormatter.formatDuration(
                    seconds: event.sleepDurationSeconds ?? 0,
                    locale: prefs.preferredLocale
                )
                return prefs.preferredLocale == .srLatn
                    ? "Spavanje je sačuvano (\(duration))."
                    : "Sleep saved (\(duration))."
            } catch let error as StorageError where error == .noActiveSleepDraft {
                return l10n.errorMessage(for: error)
            }
        }
        if case .spooled = outcome {
            await IntentExecutionBridge.endAllSleepLiveActivities()
            await IntentExecutionBridge.reloadWidgetsAndNotifyStore()
        }
        return .result(dialog: await LogFeedIntent.dialogMessage(from: outcome, kind: .stopSleep))
    }
}

/// Siri & Action Button intent to start the persistent local dual-side nursing timer.
public struct StartFeedTimerIntent: AppIntent {
    public static let title: LocalizedStringResource = "Pokreni dojenje"
    public static let description = IntentDescription("Pokreće lokalni tajmer dojenja u aplikaciji Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    @Parameter(title: "Strana")
    public var side: BreastSideAppEnum?

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let selectedSide = side?.coreValue ?? .left
        let outcome = try await IntentExecutionBridge.executeOrSpool(
            kind: .startFeed,
            breastSide: selectedSide
        ) { context -> String in
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            let l10n = L10n(locale: prefs.preferredLocale)
            do {
                _ = try await context.service.startFeedTimer(side: selectedSide)
                await IntentExecutionBridge.notifyMutationAndSyncLiveActivity(using: context.service)
                let sideLabel = l10n.sideName(selectedSide)
                return prefs.preferredLocale == .srLatn
                    ? "Tajmer dojenja je pokrenut (\(sideLabel) strana)."
                    : "Nursing timer started (\(sideLabel) side)."
            } catch let error as StorageError where error == .activeFeedAlreadyRunning {
                return l10n.errorMessage(for: error)
            }
        }
        return .result(dialog: await LogFeedIntent.dialogMessage(from: outcome, kind: .startFeed))
    }
}

/// Siri & Action Button intent to stop and save the active local nursing timer.
public struct StopFeedTimerIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zaustavi dojenje"
    public static let description = IntentDescription(
        "Zaustavlja i čuva aktivni tajmer dojenja u aplikaciji Mali Ritam.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await IntentExecutionBridge.executeOrSpool(kind: .stopFeed) { context -> String in
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            let l10n = L10n(locale: prefs.preferredLocale)
            do {
                let event = try await context.service.stopFeedTimer()
                await IntentExecutionBridge.notifyMutationAndSyncLiveActivity(using: context.service)
                let totalSeconds: TimeInterval
                if case .feed(let details) = event.payload {
                    totalSeconds = TimeInterval(
                        (details.leftDurationSeconds ?? 0) + (details.rightDurationSeconds ?? 0))
                } else {
                    totalSeconds = 0
                }
                let duration = SerbianFormatter.formatDuration(seconds: totalSeconds, locale: prefs.preferredLocale)
                return prefs.preferredLocale == .srLatn
                    ? "Dojenje je sačuvano (\(duration))."
                    : "Nursing saved (\(duration))."
            } catch let error as StorageError where error == .noActiveFeedDraft {
                return l10n.errorMessage(for: error)
            }
        }
        if case .spooled = outcome {
            await IntentExecutionBridge.endAllFeedLiveActivities()
            await IntentExecutionBridge.reloadWidgetsAndNotifyStore()
        }
        return .result(dialog: await LogFeedIntent.dialogMessage(from: outcome, kind: .stopFeed))
    }
}
