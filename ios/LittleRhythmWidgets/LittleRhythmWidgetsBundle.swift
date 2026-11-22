import SwiftUI
import WidgetKit

@main
public struct LittleRhythmWidgetsBundle: WidgetBundle {
    public init() {}

    public var body: some Widget {
        #if canImport(ActivityKit) && os(iOS)
        SleepLiveActivityWidget()
        FeedLiveActivityWidget()
        #endif
        LatestLedgerWidget()
    }
}
