import Foundation

#if canImport(ActivityKit) && os(iOS)
import ActivityKit

public enum LiveActivityLifecycleState: Equatable, Sendable {
    case pending, active, stale, ended, dismissed, unknown
}

@MainActor
protocol LiveActivitySession<Attributes>: AnyObject {
    associatedtype Attributes: ActivityAttributes where Attributes: Sendable, Attributes.ContentState: Sendable
    var attributes: Attributes { get }
    var lifecycleState: LiveActivityLifecycleState { get }
    func update(_ content: ActivityContent<Attributes.ContentState>) async
    func end(_ content: ActivityContent<Attributes.ContentState>?, dismissalPolicy: ActivityUIDismissalPolicy) async
}

@MainActor
protocol LiveActivityClient<Attributes> {
    associatedtype Attributes: ActivityAttributes where Attributes: Sendable, Attributes.ContentState: Sendable
    var areActivitiesEnabled: Bool { get }
    var activities: [any LiveActivitySession<Attributes>] { get }
    @discardableResult
    func request(
        attributes: Attributes, content: ActivityContent<Attributes.ContentState>, pushType: PushType?
    ) throws -> any LiveActivitySession<Attributes>
}

@MainActor
final class SystemLiveActivitySession<Attr: ActivityAttributes>: LiveActivitySession
where Attr: Sendable, Attr.ContentState: Sendable {
    let id: String
    let attributes: Attr
    init(id: String, attributes: Attr) { (self.id, self.attributes) = (id, attributes) }
    var lifecycleState: LiveActivityLifecycleState {
        switch Activity<Attr>.activities.first(where: { $0.id == id })?.activityState {
        case .active: return .active
        case .stale: return .stale
        case .pending: return .pending
        case .ended, .none: return .ended
        case .dismissed: return .dismissed
        @unknown default: return .unknown
        }
    }
    func update(_ content: ActivityContent<Attr.ContentState>) async { await Self.upd(id: id, content: content) }
    func end(_ content: ActivityContent<Attr.ContentState>?, dismissalPolicy: ActivityUIDismissalPolicy) async {
        await Self.end(id: id, content: content, policy: dismissalPolicy)
    }
    private nonisolated static func upd(id: String, content: ActivityContent<Attr.ContentState>) async {
        await Activity<Attr>.activities.first { $0.id == id }?.update(content)
    }
    private nonisolated static func end(
        id: String, content: ActivityContent<Attr.ContentState>?, policy: ActivityUIDismissalPolicy
    ) async { await Activity<Attr>.activities.first { $0.id == id }?.end(content, dismissalPolicy: policy) }
}

@MainActor
struct SystemLiveActivityClient<Attr: ActivityAttributes>: LiveActivityClient
where Attr: Sendable, Attr.ContentState: Sendable {
    var areActivitiesEnabled: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }
    var activities: [any LiveActivitySession<Attr>] {
        Activity<Attr>.activities.map { SystemLiveActivitySession(id: $0.id, attributes: $0.attributes) }
    }
    @discardableResult
    func request(attributes: Attr, content: ActivityContent<Attr.ContentState>, pushType: PushType?) throws
        -> any LiveActivitySession<Attr>
    {
        let created = try Activity.request(attributes: attributes, content: content, pushType: pushType)
        return SystemLiveActivitySession(id: created.id, attributes: created.attributes)
    }
}
#endif
