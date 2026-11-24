import AppIntents
import Foundation

#if LR_WIDGET_EXTENSION
import RhythmSharedBridge
#else
import LittleRhythmCore
#endif

/// Interactive Lock Screen & Dynamic Island intent to switch the active breastfeeding side.
#if os(iOS)
public struct SwitchBreastSideLiveActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Promeni stranu dojenja"
    public static let description = IntentDescription("Prebacuje aktivni tajmer dojenja na drugu stranu.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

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

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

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
        let targetSide = FeedLiveActivityStateBridge.currentDisplayedNextSide()
        let outcome = try await IntentExecutionBridge.executeOrSpool(
            kind: .switchBreastSide,
            breastSide: targetSide
        ) { context -> FeedLiveActivityStateBridge.CommittedFeedState? in
            guard let current = try await context.repository.fetchActiveFeedDraft() else {
                return nil
            }
            let nextSide: BreastSide = (current.activeSide == .right) ? .left : .right
            let updated = try await context.service.switchFeedTimerSide(to: nextSide)
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            return FeedLiveActivityStateBridge.CommittedFeedState(
                draft: updated,
                locale: prefs.preferredLocale,
                timeZone: context.clock.timeZone,
                now: context.clock.now,
                monotonic: context.clock.monotonicSample()
            )
        }

        switch outcome {
        case .committed(let committed):
            if let committed {
                await FeedLiveActivityStateBridge.updateActivities(from: committed)
            } else {
                await IntentExecutionBridge.endAllFeedLiveActivities()
            }
        case .spooled(let operation):
            await FeedLiveActivityStateBridge.applySpooledSwitchSide(
                at: operation.queuedAtUtc,
                targetSide: operation.breastSide
            )
        }
        await IntentExecutionBridge.reloadWidgetsAndNotifyStore()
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

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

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

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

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
        let outcome = try await IntentExecutionBridge.executeOrSpool(
            kind: .togglePauseFeed
        ) { context -> FeedLiveActivityStateBridge.CommittedFeedState? in
            guard try await context.repository.fetchActiveFeedDraft() != nil else {
                return nil
            }
            let updated = try await context.service.togglePauseFeedTimer()
            let prefs = (try? await context.service.loadPreferences()) ?? UserPreferences()
            return FeedLiveActivityStateBridge.CommittedFeedState(
                draft: updated,
                locale: prefs.preferredLocale,
                timeZone: context.clock.timeZone,
                now: context.clock.now,
                monotonic: context.clock.monotonicSample()
            )
        }

        switch outcome {
        case .committed(let committed):
            if let committed {
                await FeedLiveActivityStateBridge.updateActivities(from: committed)
            } else {
                await IntentExecutionBridge.endAllFeedLiveActivities()
            }
        case .spooled(let operation):
            await FeedLiveActivityStateBridge.applySpooledTogglePause(at: operation.queuedAtUtc)
        }
        await IntentExecutionBridge.reloadWidgetsAndNotifyStore()
        #endif
    }
}

/// Interactive Lock Screen & Dynamic Island intent to stop and save the active breastfeeding timer.
#if os(iOS)
public struct StopFeedLiveActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Sačuvaj podoj"
    public static let description = IntentDescription("Zaustavlja i čuva aktivno dojenje sa zaključanog ekrana.")
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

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

    #if compiler(>=6.2)
    @available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, visionOS 26.0, *)
    public static var supportedModes: IntentModes { .background }
    #endif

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
        _ = try await IntentExecutionBridge.executeOrSpool(kind: .stopFeed) { context in
            do {
                _ = try await context.service.stopFeedTimer()
            } catch let error as StorageError where error == .noActiveFeedDraft {
                // Already stopped in unlocked SQLite; safe to dismiss stale Live Activity.
            }
        }

        // Only reached when durably committed in SQLite OR durably fsynced into PendingIntentOps.jsonl.
        await IntentExecutionBridge.endAllFeedLiveActivities()
        await IntentExecutionBridge.reloadWidgetsAndNotifyStore()
        #endif
    }
}
