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

#if !LR_WIDGET_EXTENSION
private enum FeedLiveActivityBridge {
    static func makeContext() throws -> (repository: SQLiteEventStore, service: EventService, clock: SystemClock) {
        let dbURL = try DatabaseLocator.defaultDatabaseURL()
        let repository = try SQLiteEventStore(databaseURL: dbURL)
        let clock = SystemClock()
        let service = EventService(
            repository: repository,
            clock: clock,
            widgetProjectionStore: WidgetProjectionStore()
        )
        return (repository, service, clock)
    }

    static func updateActivities(
        for draft: ActiveFeedDraft,
        locale: AppLocale,
        timeZone: TimeZone,
        now: Date,
        monotonic: MonotonicSample? = nil
    ) async {
        #if canImport(ActivityKit) && os(iOS)
        let state = FeedActivityAttributes.ContentState.make(
            from: draft,
            locale: locale,
            timeZone: timeZone,
            now: now,
            monotonic: monotonic
        )
        let content = ActivityContent(state: state, staleDate: nil)
        for activity in Activity<FeedActivityAttributes>.activities {
            if activity.attributes.draftId == draft.id {
                await activity.update(content)
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        #else
        _ = (draft, locale, timeZone, now, monotonic)
        #endif
    }

    static func endAllActivities() async {
        #if canImport(ActivityKit) && os(iOS)
        for activity in Activity<FeedActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }

    static func postStoreMutation() async {
        await MainActor.run {
            NotificationCenter.default.post(name: .littleRhythmStoreDidMutate, object: nil)
        }
    }
}
#endif

/// Interactive Lock Screen & Dynamic Island intent to switch the active breastfeeding side.
#if os(iOS)
public struct SwitchBreastSideLiveActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Promeni stranu dojenja"
    public static let description = IntentDescription("Prebacuje aktivni tajmer dojenja na drugu stranu.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let openAppWhenRun: Bool = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await Self.executeSwitchSide()
        return .result()
    }
}
#else
public struct SwitchBreastSideLiveActivityIntent: AppIntent {
    public static let title: LocalizedStringResource = "Promeni stranu dojenja"
    public static let description = IntentDescription("Prebacuje aktivni tajmer dojenja na drugu stranu.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let openAppWhenRun: Bool = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await Self.executeSwitchSide()
        return .result()
    }
}
#endif

extension SwitchBreastSideLiveActivityIntent {
    static func executeSwitchSide() async throws {
        #if !LR_WIDGET_EXTENSION
        let context = try FeedLiveActivityBridge.makeContext()
        if let current = try await context.repository.fetchActiveFeedDraft() {
            let nextSide: BreastSide = (current.activeSide == .right) ? .left : .right
            if let updated = try? await context.service.switchFeedTimerSide(to: nextSide) {
                let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
                await FeedLiveActivityBridge.updateActivities(
                    for: updated,
                    locale: prefs.preferredLocale,
                    timeZone: context.clock.timeZone,
                    now: context.clock.now,
                    monotonic: context.clock.monotonicSample()
                )
            }
        } else {
            await FeedLiveActivityBridge.endAllActivities()
        }
        await FeedLiveActivityBridge.postStoreMutation()
        #endif
    }
}

/// Interactive Lock Screen & Dynamic Island intent to pause or resume the active breastfeeding timer.
#if os(iOS)
public struct PauseResumeFeedLiveActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Pauziraj ili nastavi dojenje"
    public static let description = IntentDescription(
        "Pauzira ili nastavlja aktivni tajmer dojenja sa zaključanog ekrana.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let openAppWhenRun: Bool = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await Self.executeTogglePause()
        return .result()
    }
}
#else
public struct PauseResumeFeedLiveActivityIntent: AppIntent {
    public static let title: LocalizedStringResource = "Pauziraj ili nastavi dojenje"
    public static let description = IntentDescription(
        "Pauzira ili nastavlja aktivni tajmer dojenja sa zaključanog ekrana.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let openAppWhenRun: Bool = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await Self.executeTogglePause()
        return .result()
    }
}
#endif

extension PauseResumeFeedLiveActivityIntent {
    static func executeTogglePause() async throws {
        #if !LR_WIDGET_EXTENSION
        let context = try FeedLiveActivityBridge.makeContext()
        if let updated = try? await context.service.togglePauseFeedTimer() {
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            await FeedLiveActivityBridge.updateActivities(
                for: updated,
                locale: prefs.preferredLocale,
                timeZone: context.clock.timeZone,
                now: context.clock.now,
                monotonic: context.clock.monotonicSample()
            )
        } else {
            await FeedLiveActivityBridge.endAllActivities()
        }
        await FeedLiveActivityBridge.postStoreMutation()
        #endif
    }
}

/// Interactive Lock Screen & Dynamic Island intent to stop and save the active breastfeeding timer.
#if os(iOS)
public struct StopFeedLiveActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Sačuvaj podoj"
    public static let description = IntentDescription("Zaustavlja i čuva aktivno dojenje sa zaključanog ekrana.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let openAppWhenRun: Bool = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await Self.executeStopFeed()
        return .result()
    }
}
#else
public struct StopFeedLiveActivityIntent: AppIntent {
    public static let title: LocalizedStringResource = "Sačuvaj podoj"
    public static let description = IntentDescription("Zaustavlja i čuva aktivno dojenje sa zaključanog ekrana.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication
    public static let openAppWhenRun: Bool = false

    public init() {}

    public func perform() async throws -> some IntentResult {
        try await Self.executeStopFeed()
        return .result()
    }
}
#endif

extension StopFeedLiveActivityIntent {
    static func executeStopFeed() async throws {
        #if !LR_WIDGET_EXTENSION
        let context = try FeedLiveActivityBridge.makeContext()
        _ = try? await context.service.stopFeedTimer()
        await FeedLiveActivityBridge.endAllActivities()

        #if canImport(WidgetKit) && os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif

        await FeedLiveActivityBridge.postStoreMutation()
        #endif
    }
}
