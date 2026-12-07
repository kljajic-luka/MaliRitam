import Foundation
import RhythmDomain

/// Formatted quiet `.passive` partner alert content (`D5`, Spec §2.3), zero names or clinical text.
public struct ZajednoAlertNotificationContent: Equatable, Sendable {
    public static let threadIdentifier = "zajedno.partner.alerts"

    public let identifier: String
    public let title: String
    public let body: String

    public init(identifier: String, title: String, body: String) {
        self.identifier = identifier
        self.title = title
        self.body = body
    }

    public static func build(
        for decision: ZajednoAlertDecision,
        locale: AppLocale,
        timeZone: TimeZone
    ) -> ZajednoAlertNotificationContent {
        let clock = ZajednoPresentation.formatClock24(decision.occurredAtUtc, in: timeZone)
        let title = locale == .srLatn ? "Zajedno" : "Together"
        let body: String
        switch decision.kind {
        case .sleepStarted:
            body =
                locale == .srLatn
                ? "San je počeo u \(clock). 🦔"
                : "Sleep started at \(clock). 🦔"
        case .sleepEnded:
            let duration = SerbianFormatter.formatCompactDuration(
                seconds: TimeInterval(max(0, decision.durationSeconds ?? 0))
            )
            body =
                locale == .srLatn
                ? "San je završen u \(clock) · \(duration)."
                : "Sleep ended at \(clock) · \(duration)."
        case .feedEnded:
            body =
                locale == .srLatn
                ? "Hranjenje je završeno u \(clock)."
                : "Feed ended at \(clock)."
        case .diaperLogged:
            body =
                locale == .srLatn
                ? "Pelena zabeležena u \(clock)."
                : "Nappy logged at \(clock)."
        }

        let epoch = Int(decision.occurredAtUtc.timeIntervalSince1970)
        let identifier = "zajedno.alert.\(decision.kind.rawValue).\(epoch)"
        return ZajednoAlertNotificationContent(identifier: identifier, title: title, body: body)
    }
}
