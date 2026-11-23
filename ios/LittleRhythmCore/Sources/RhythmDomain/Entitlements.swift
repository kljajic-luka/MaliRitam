import Foundation

/// Release 1.1+ Pro feature identifiers; all Release 1.0 core functionality remains permanently free.
public enum ProFeature: String, CaseIterable, Codable, Sendable {
    case longRangeRhythm
    case checkupPDF
    case multiBabyAndHandoffLayouts
    case extraCraftThemes
    case appleWatchCompanion
    case hostedCrossPlatformSync
}

public struct EntitlementSnapshot: Equatable, Codable, Sendable {
    public let isProUnlocked: Bool
    public let isSyncPassActive: Bool
    public let lastVerifiedAtUtc: Date?

    public init(
        isProUnlocked: Bool = false,
        isSyncPassActive: Bool = false,
        lastVerifiedAtUtc: Date? = nil
    ) {
        self.isProUnlocked = isProUnlocked
        self.isSyncPassActive = isSyncPassActive
        self.lastVerifiedAtUtc = lastVerifiedAtUtc
    }

    public static let freeCore = EntitlementSnapshot()
}

public protocol EntitlementProviding: Sendable {
    func currentSnapshot() async -> EntitlementSnapshot
    func isUnlocked(_ feature: ProFeature) async -> Bool
    func refresh() async
}

/// Release 1.0 free-core implementation with zero StoreKit or billing UI dependencies.
public struct FreeCoreEntitlementService: EntitlementProviding, Sendable {
    public init() {}

    public func currentSnapshot() async -> EntitlementSnapshot {
        .freeCore
    }

    public func isUnlocked(_ feature: ProFeature) async -> Bool {
        false
    }

    public func refresh() async {}
}
