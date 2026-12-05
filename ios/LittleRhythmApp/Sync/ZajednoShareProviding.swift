import Foundation

#if canImport(CloudKit)
import CloudKit

/// CloudKit share and container pair presented by the sharing sheet (`spec §8.1`).
public struct ZajednoPreparedShare: @unchecked Sendable {
    public let share: CKShare
    public let container: CKContainer

    public init(share: CKShare, container: CKContainer) {
        self.share = share
        self.container = container
    }
}
#endif

@MainActor
public protocol ZajednoShareProviding {
    #if canImport(CloudKit)
    func prepareShare() async throws -> ZajednoPreparedShare
    #endif
}
