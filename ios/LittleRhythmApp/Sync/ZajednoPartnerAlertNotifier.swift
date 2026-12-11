import Foundation
import LittleRhythmCore

#if canImport(UserNotifications)
import UserNotifications
#endif

public enum ZajednoNotificationPermissionState: Equatable, Sendable {
    case unknown
    case authorized
    case denied
}

/// Posts quiet `.passive` local notifications for opted-in partner changes (`D5`, Spec §2.2/§2.3).
/// Never requests permission on launch and never plays sound or sets a badge.
@MainActor
public final class ZajednoPartnerAlertNotifier {
    public static let shared = ZajednoPartnerAlertNotifier()

    private var recentIdentifiers: [String] = []
    private var inFlightIdentifiers: Set<String> = []
    private let maxRecentIdentifiers = 64

    private init() {}

    public func authorizationState() async -> ZajednoNotificationPermissionState {
        #if canImport(UserNotifications) && !os(tvOS)
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return .authorized
        case .denied:
            return .denied
        case .notDetermined:
            return .unknown
        @unknown default:
            return .unknown
        }
        #else
        return .unknown
        #endif
    }

    @discardableResult
    public func requestQuietAuthorizationIfNeeded() async -> ZajednoNotificationPermissionState {
        let current = await authorizationState()
        guard current == .unknown else { return current }
        #if canImport(UserNotifications) && !os(tvOS)
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .providesAppNotificationSettings]
        )
        return await authorizationState()
        #else
        return .unknown
        #endif
    }

    public func postIfEligible(
        change: ZajednoRemoteChange,
        preferences: UserPreferences,
        state: ZajednoState,
        currentDeviceId: String?,
        timeZone: TimeZone
    ) async {
        guard
            let decision = ZajednoAlertPolicy.decision(
                for: change,
                preferences: preferences.zajednoAlerts,
                currentDeviceId: currentDeviceId,
                state: state
            )
        else {
            return
        }

        let payload = ZajednoAlertNotificationContent.build(
            for: decision,
            locale: preferences.preferredLocale,
            timeZone: timeZone
        )
        guard !recentIdentifiers.contains(payload.identifier),
            inFlightIdentifiers.insert(payload.identifier).inserted
        else { return }
        defer { inFlightIdentifiers.remove(payload.identifier) }
        guard await authorizationState() == .authorized else { return }

        #if canImport(UserNotifications) && !os(tvOS)
        let content = UNMutableNotificationContent()
        content.title = payload.title
        content.body = payload.body
        content.threadIdentifier = ZajednoAlertNotificationContent.threadIdentifier
        content.sound = nil
        content.badge = nil
        content.interruptionLevel = .passive

        let request = UNNotificationRequest(
            identifier: payload.identifier,
            content: content,
            trigger: nil
        )
        do {
            try await UNUserNotificationCenter.current().add(request)
            rememberIdentifier(payload.identifier)
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: "zajednoPartnerAlert", error: error)
        }
        #endif
    }

    private func rememberIdentifier(_ identifier: String) {
        recentIdentifiers.append(identifier)
        if recentIdentifiers.count > maxRecentIdentifiers {
            recentIdentifiers.removeFirst(recentIdentifiers.count - maxRecentIdentifiers)
        }
    }
}
