import Foundation

/// Pure factual resolver identifying the last recorded single-side nursing breast (`FD #27` D8).
/// Returns `.left` or `.right` only for single-side history and `nil` when `.both` or unrecorded,
/// so UI badges state a recorded fact rather than guessing a "next" side.
public enum LastRecordedBreastSideResolver {
    public static func singleSide(from lastRecordedSide: BreastSide?) -> BreastSide? {
        switch lastRecordedSide {
        case .left:
            return .left
        case .right:
            return .right
        case .both, nil:
            return nil
        }
    }
}
