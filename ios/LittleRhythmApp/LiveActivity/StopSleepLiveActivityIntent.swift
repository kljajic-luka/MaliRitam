import AppIntents
import Foundation

#if LR_WIDGET_EXTENSION
import RhythmSharedBridge
#else
import LittleRhythmCore
#endif

/// Interactive 1-tap Lock Screen & Dynamic Island Live Activity intent to stop the active sleep timer.
/// Enforces `.requiresAuthentication` so `FileProtectionType.complete` on SQLite is never weakened,
/// and durably spools to Class C `PendingIntentOps.jsonl` if Class A keys are unavailable.
#if os(iOS)
public struct StopSleepLiveActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Zaustavi spavanje"
    public static let description = IntentDescription("Zaustavlja i čuva aktivno spavanje sa zaključanog ekrana.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await Self.executeStopSleep()
        return .result()
    }
}
#else
public struct StopSleepLiveActivityIntent: AppIntent {
    public static let title: LocalizedStringResource = "Zaustavi spavanje"
    public static let description = IntentDescription("Zaustavlja i čuva aktivno spavanje sa zaključanog ekrana.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await Self.executeStopSleep()
        return .result()
    }
}
#endif

extension StopSleepLiveActivityIntent {
    static func executeStopSleep() async throws {
        #if !LR_WIDGET_EXTENSION
        _ = try await IntentExecutionBridge.executeOrSpool(kind: .stopSleep) { context in
            do {
                _ = try await context.service.stopSleepTimer()
            } catch let error as StorageError where error == .noActiveSleepDraft {
                // Already stopped in unlocked SQLite; safe to dismiss stale Live Activity.
                // Also refresh a stale widget still showing "Spava …" (`ADR-036`).
                try? await context.service.syncWidgetProjection()
            }
        }

        // Only reached when durably committed in SQLite OR durably fsynced into PendingIntentOps.jsonl.
        await IntentExecutionBridge.endAllSleepLiveActivities()
        await IntentExecutionBridge.reloadWidgetsAndNotifyStore()
        #endif
    }
}
