import Foundation

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

/// Sleep-safe monotonic clock reading paired with the host's anonymous boot-session UUID.
///
/// The boot-session UUID changes on every device reboot while remaining constant across app
/// restarts and screen lock/sleep cycles, allowing active timers to detect reboots and fall
/// back cleanly to wall-clock `startedAtUtc` without ever logging or storing user PII.
public struct MonotonicSample: Equatable, Hashable, Codable, Sendable {
    public let bootSessionId: String
    public let continuousSeconds: Double

    public init(bootSessionId: String, continuousSeconds: Double) {
        self.bootSessionId = bootSessionId
        self.continuousSeconds = continuousSeconds
    }
}

/// Reads the OS sleep-safe monotonic clock and kernel boot-session UUID.
public enum SystemMonotonicClock: Sendable {
    /// Captures a sleep-safe monotonic sample paired with the current boot session.
    /// Returns `nil` if either OS primitive is unavailable so callers fall back to wall-clock time.
    public static func currentSample() -> MonotonicSample? {
        guard let bootSessionId = currentBootSessionId(),
            let continuousSeconds = currentContinuousSeconds(),
            continuousSeconds.isFinite,
            continuousSeconds >= 0
        else {
            return nil
        }
        return MonotonicSample(
            bootSessionId: bootSessionId,
            continuousSeconds: continuousSeconds
        )
    }

    /// Sleep-safe monotonic seconds since boot (`CLOCK_MONOTONIC_RAW` on Darwin,
    /// `CLOCK_BOOTTIME` with `CLOCK_MONOTONIC_RAW` fallback on Linux).
    public static func currentContinuousSeconds() -> Double? {
        #if canImport(Darwin)
        var timeSpec = timespec()
        guard clock_gettime(CLOCK_MONOTONIC_RAW, &timeSpec) == 0 else {
            return nil
        }
        return Double(timeSpec.tv_sec) + Double(timeSpec.tv_nsec) / 1_000_000_000.0
        #elseif canImport(Glibc) || canImport(Musl)
        var timeSpec = timespec()
        if clock_gettime(clockid_t(CLOCK_BOOTTIME), &timeSpec) == 0 {
            return Double(timeSpec.tv_sec) + Double(timeSpec.tv_nsec) / 1_000_000_000.0
        }
        guard clock_gettime(clockid_t(CLOCK_MONOTONIC_RAW), &timeSpec) == 0 else {
            return nil
        }
        return Double(timeSpec.tv_sec) + Double(timeSpec.tv_nsec) / 1_000_000_000.0
        #else
        return nil
        #endif
    }

    /// Kernel-generated anonymous boot-session UUID (`kern.bootsessionuuid` on Darwin,
    /// `/proc/sys/kernel/random/boot_id` on Linux).
    public static func currentBootSessionId() -> String? {
        #if canImport(Darwin)
        var size: Int = 0
        guard sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0) == 0, size > 1 else {
            return nil
        }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("kern.bootsessionuuid", &buffer, &size, nil, 0) == 0 else {
            return nil
        }
        let raw = String(decoding: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
        #elseif os(Linux)
        guard let raw = try? String(contentsOfFile: "/proc/sys/kernel/random/boot_id", encoding: .utf8) else {
            return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
        #else
        return nil
        #endif
    }
}
