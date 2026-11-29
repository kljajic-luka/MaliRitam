import Foundation

/// Opt-in, strictly zero-PII technical device footer previewed in full before sending feedback (`16.11`).
/// Never includes personal device names, baby names, timestamps, notes, or private care records.
public struct FeedbackDeviceFooter: Equatable, Sendable {
    public let appVersionBuild: String
    public let iosVersion: String
    public let deviceModel: String
    public let dynamicTypeSize: String
    public let reduceMotionEnabled: Bool
    public let resolvedTheme: ResolvedTheme

    public init(
        appVersionBuild: String,
        iosVersion: String,
        deviceModel: String,
        dynamicTypeSize: String,
        reduceMotionEnabled: Bool,
        resolvedTheme: ResolvedTheme
    ) {
        self.appVersionBuild = appVersionBuild
        self.iosVersion = iosVersion
        self.deviceModel = deviceModel
        self.dynamicTypeSize = dynamicTypeSize
        self.reduceMotionEnabled = reduceMotionEnabled
        self.resolvedTheme = resolvedTheme
    }
}
