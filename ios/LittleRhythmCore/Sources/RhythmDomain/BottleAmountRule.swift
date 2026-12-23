import Foundation

/// The amounts a parent can pick for one bottle (`FD #32`, Q11): six presets and fine steps beside the number.
/// Milliliters are always the stored value. In ounces the steps start from the rounded number on screen.
public enum BottleAmountRule {
    public static let stepMl = 5
    public static let stepOz = 0.5

    /// 30 to 180 ml, or 1 to 6 oz in milliliters.
    public static func presetsMl(for unit: VolumeUnit) -> [Int] {
        switch unit {
        case .ml: return [30, 60, 90, 120, 150, 180]
        case .oz: return (1...6).map { VolumeUnit.ozToMl(Double($0)) }
        }
    }

    /// One step up or down inside the limits a save accepts. Without an amount it starts from 90 ml or 3 oz.
    /// Returns nil when there is no room left in that direction.
    public static func stepped(_ volumeMl: Int?, up isUp: Bool, unit: VolumeUnit) -> Int? {
        let next: Int
        switch unit {
        case .ml:
            next = (volumeMl ?? 90) + (isUp ? stepMl : -stepMl)
        case .oz:
            let shownOz = volumeMl.map { (VolumeUnit.mlToOz($0) * 10).rounded() / 10 } ?? 3
            next = VolumeUnit.ozToMl(min(16.5, max(0.5, shownOz + (isUp ? stepOz : -stepOz))))
        }
        let clamped = min(EventValidator.maxVolumeMl, max(EventValidator.minVolumeMl, next))
        guard let volumeMl else { return clamped }
        return (isUp ? clamped > volumeMl : clamped < volumeMl) ? clamped : nil
    }
}
