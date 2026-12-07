import AppIntents
import Foundation

#if LR_WIDGET_EXTENSION
import RhythmSharedBridge
#else
import LittleRhythmCore
#endif

// Home Screen widget 1-tap pads (Spec §6.6, `ADR-036`). Like the Lock Screen Stop-sleep button,
// these are `LiveActivityIntent`s, so `perform()` runs in the app process. The primary SQLite
// database never moves to the App Group, and the widget extension never opens it.
// `.requiresAuthentication` keeps `FileProtectionType.complete` intact; if Class A keys are
// unavailable anyway, the write is spooled to `PendingIntentOps.jsonl` (existing kinds only).
// "Završi san" reuses `StopSleepLiveActivityIntent`.

#if os(iOS)
public typealias LedgerWidgetIntentBase = LiveActivityIntent
#else
public typealias LedgerWidgetIntentBase = AppIntent
#endif

/// Widget pad: log a feed now (no method). A repeat within 60 s is skipped (no Undo on a widget).
public struct LedgerLogFeedWidgetIntent: LedgerWidgetIntentBase {
    public static let title: LocalizedStringResource = "Zabeleži hranjenje"
    public static let description = IntentDescription("Dodaje zapis hranjenja sa vidžeta.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let isDiscoverable = false

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    public init() {}

    public func perform() async throws -> some IntentResult {
        #if !LR_WIDGET_EXTENSION
        try await LedgerWidgetIntentRunner.quickLog(.feed, spoolKind: .logFeed)
        #endif
        return .result()
    }
}

/// Widget pad: log a diaper now (no type). A repeat within 60 s is skipped.
public struct LedgerLogDiaperWidgetIntent: LedgerWidgetIntentBase {
    public static let title: LocalizedStringResource = "Zabeleži pelenu"
    public static let description = IntentDescription("Dodaje zapis pelene sa vidžeta.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let isDiscoverable = false

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    public init() {}

    public func perform() async throws -> some IntentResult {
        #if !LR_WIDGET_EXTENSION
        try await LedgerWidgetIntentRunner.quickLog(.diaper, spoolKind: .logDiaper)
        #endif
        return .result()
    }
}

/// Widget pad: start the sleep timer (and its Live Activity). A stale tap while a sleep
/// already runs is a no-op.
public struct LedgerStartSleepWidgetIntent: LedgerWidgetIntentBase {
    public static let title: LocalizedStringResource = "Pokreni spavanje"
    public static let description = IntentDescription("Pokreće tajmer spavanja sa vidžeta.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let isDiscoverable = false

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    public init() {}

    public func perform() async throws -> some IntentResult {
        #if !LR_WIDGET_EXTENSION
        try await LedgerWidgetIntentRunner.run(kind: .startSleep) { context in
            do {
                _ = try await context.service.startSleepTimer()
            } catch let error as StorageError where error == .activeSleepAlreadyRunning {
                // The widget showed a stale state; refresh it so the pad flips to Završi san.
                try? await context.service.syncWidgetProjection()
            }
        }
        #endif
        return .result()
    }
}

#if !LR_WIDGET_EXTENSION
enum LedgerWidgetIntentRunner {
    /// Feed / diaper pad: the 60 s repeat check and the write run as one step behind a
    /// process-wide gate, so a fast double tap can never log twice. A spooled (locked-device)
    /// tap is replayed without the check; Home Screen taps are unlocked, so this is rare.
    static func quickLog(
        _ kind: WidgetQuickLogKind,
        spoolKind: PendingIntentOperationKind,
        environment: IntentExecutionBridge.Environment = .live,
        gate: WidgetQuickLogGate = .shared
    ) async throws {
        try await run(kind: spoolKind, environment: environment) { context in
            let outcome = try await gate.run {
                try await context.service.widgetQuickLog(kind)
            }
            if outcome == .skippedRepeat {
                DiagnosticsManager.shared.timers.info(
                    "Widget quick-log skipped as repeat kind=\(kind.rawValue, privacy: .public)"
                )
            }
        }
    }

    /// Commits (or durably spools) one widget write, then refreshes Live Activities, widgets and Home.
    static func run(
        kind: PendingIntentOperationKind,
        environment: IntentExecutionBridge.Environment = .live,
        commit: @escaping @Sendable (IntentExecutionBridge.StorageContext) async throws -> Void
    ) async throws {
        let outcome = try await IntentExecutionBridge.executeOrSpool(kind: kind, environment: environment) { context in
            try await commit(context)
            await environment.notifyMutationAndSyncLiveActivity(context.service)
        }
        if case .spooled = outcome {
            await environment.reloadWidgetsAndNotifyStore()
        }
    }
}
#endif
