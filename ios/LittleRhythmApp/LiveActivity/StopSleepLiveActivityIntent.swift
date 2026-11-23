import AppIntents
import Foundation
#if LR_WIDGET_EXTENSION
import RhythmSharedBridge
#else
import LittleRhythmCore
#endif

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

#if canImport(WidgetKit) && os(iOS)
import WidgetKit
#endif

/// Interactive 1-tap Lock Screen & Dynamic Island Live Activity intent to stop the active sleep timer.
/// Enforces `.requiresAuthentication` so `FileProtectionType.complete` is never weakened.
#if os(iOS)
public struct StopSleepLiveActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Zaustavi spavanje"
    public static let description = IntentDescription("Zaustavlja i čuva aktivno spavanje sa zaključanog ekrana.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let openAppWhenRun: Bool = false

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
    public static let openAppWhenRun: Bool = false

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
        let dbURL = try DatabaseLocator.defaultDatabaseURL()
        let repository = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(
            repository: repository,
            clock: SystemClock(),
            widgetProjectionStore: WidgetProjectionStore()
        )
        _ = try? await service.stopSleepTimer()

        #if canImport(ActivityKit) && os(iOS)
        for activity in Activity<SleepActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif

        #if canImport(WidgetKit) && os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif

        await MainActor.run {
            NotificationCenter.default.post(name: .littleRhythmStoreDidMutate, object: nil)
        }
        #endif
    }
}
