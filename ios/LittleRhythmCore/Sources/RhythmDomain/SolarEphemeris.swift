import Foundation

public enum SolarDayKind: String, Equatable, Sendable {
    case normal
    case polarDay
    case polarNight
}

/// Local minute-of-day (`0...1440`) solar twilight boundaries for a single calendar day.
public struct SolarDaylightWindow: Equatable, Sendable {
    public let civilDawnMinute: Double
    public let sunriseMinute: Double
    public let sunsetMinute: Double
    public let civilDuskMinute: Double
    public let kind: SolarDayKind

    public init(
        civilDawnMinute: Double,
        sunriseMinute: Double,
        sunsetMinute: Double,
        civilDuskMinute: Double,
        kind: SolarDayKind
    ) {
        self.civilDawnMinute = civilDawnMinute
        self.sunriseMinute = sunriseMinute
        self.sunsetMinute = sunsetMinute
        self.civilDuskMinute = civilDuskMinute
        self.kind = kind
    }
}

/// Pure Swift NOAA / Jean Meeus solar ephemeris solver (`±1–5 min` accuracy, zero location prompts,
/// zero moon phase). Cached per `(dateKey, timeZone.identifier)` for `O(1)` Canvas redraws.
public enum SolarEphemeris {
    private static let sunriseZenithDeg = 90.833
    private static let civilTwilightZenithDeg = 96.0

    public static func compute(date: Date, timeZone: TimeZone) -> SolarDaylightWindow? {
        guard let coordinate = SolarTimezoneCoordinates.coordinate(for: timeZone) else {
            return nil
        }
        return compute(
            date: date,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            timeZone: timeZone
        )
    }

    public static func compute(
        date: Date,
        latitude: Double,
        longitude: Double,
        timeZone: TimeZone
    ) -> SolarDaylightWindow {
        let params = solarNoonAndDeclination(date: date, longitude: longitude, timeZone: timeZone)
        let latRad = deg2rad(latitude)

        let sunCosHA = cosHourAngle(latRad: latRad, sunDeclin: params.declination, zenithDeg: sunriseZenithDeg)
        if sunCosHA > 1.0 {
            return SolarDaylightWindow(
                civilDawnMinute: 720.0,
                sunriseMinute: 720.0,
                sunsetMinute: 720.0,
                civilDuskMinute: 720.0,
                kind: .polarNight
            )
        }
        if sunCosHA < -1.0 {
            return SolarDaylightWindow(
                civilDawnMinute: 0.0,
                sunriseMinute: 0.0,
                sunsetMinute: 1_440.0,
                civilDuskMinute: 1_440.0,
                kind: .polarDay
            )
        }

        let sunHA = rad2deg(acos(max(-1.0, min(1.0, sunCosHA))))
        let sunrise = clampMinute(params.noonMinutes - 4.0 * sunHA)
        let sunset = clampMinute(params.noonMinutes + 4.0 * sunHA)

        let civilCosHA = cosHourAngle(latRad: latRad, sunDeclin: params.declination, zenithDeg: civilTwilightZenithDeg)
        let civilDawn: Double
        let civilDusk: Double
        if civilCosHA < -1.0 {
            civilDawn = 0.0
            civilDusk = 1_440.0
        } else if civilCosHA > 1.0 {
            civilDawn = sunrise
            civilDusk = sunset
        } else {
            let civilHA = rad2deg(acos(max(-1.0, min(1.0, civilCosHA))))
            civilDawn = min(sunrise, clampMinute(params.noonMinutes - 4.0 * civilHA))
            civilDusk = max(sunset, clampMinute(params.noonMinutes + 4.0 * civilHA))
        }

        return SolarDaylightWindow(
            civilDawnMinute: civilDawn,
            sunriseMinute: sunrise,
            sunsetMinute: sunset,
            civilDuskMinute: civilDusk,
            kind: .normal
        )
    }

    private static func solarNoonAndDeclination(
        date: Date,
        longitude: Double,
        timeZone: TimeZone
    ) -> (noonMinutes: Double, declination: Double) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let dayComps = calendar.dateComponents([.year, .month, .day], from: date)
        var noonComps = DateComponents()
        noonComps.timeZone = timeZone
        noonComps.year = dayComps.year
        noonComps.month = dayComps.month
        noonComps.day = dayComps.day
        noonComps.hour = 12
        noonComps.minute = 0
        noonComps.second = 0

        let localNoon = calendar.date(from: noonComps) ?? date
        let tzOffsetMinutes = Double(timeZone.secondsFromGMT(for: localNoon)) / 60.0
        let julianDay = (localNoon.timeIntervalSince1970 / 86_400.0) + 2_440_587.5
        let julianCentury = (julianDay - 2_451_545.0) / 36_525.0

        let meanLongDeg = normalizeDegrees(280.46646 + julianCentury * (36_000.76983 + julianCentury * 0.0003032))
        let meanAnomDeg = 357.52911 + julianCentury * (35_999.05029 - 0.0001537 * julianCentury)
        let meanAnomRad = deg2rad(meanAnomDeg)
        let eccent = 0.016708634 - julianCentury * (0.000042037 + 0.0000001267 * julianCentury)

        let eqCenter =
            sin(meanAnomRad) * (1.914602 - julianCentury * (0.004817 + 0.000014 * julianCentury))
            + sin(2.0 * meanAnomRad) * (0.019993 - 0.000101 * julianCentury)
            + sin(3.0 * meanAnomRad) * 0.000289
        let sunTrueLong = meanLongDeg + eqCenter
        let omega = deg2rad(125.04 - 1_934.136 * julianCentury)
        let sunAppLong = deg2rad(sunTrueLong - 0.00569 - 0.00478 * sin(omega))

        let secondsObliq = 21.448 - julianCentury * (46.815 + julianCentury * (0.00059 - julianCentury * 0.001813))
        let meanObliq = 23.0 + (26.0 + secondsObliq / 60.0) / 60.0
        let obliqCorr = deg2rad(meanObliq + 0.00256 * cos(omega))

        let sinDecl = max(-1.0, min(1.0, sin(obliqCorr) * sin(sunAppLong)))
        let sunDeclin = asin(sinDecl)

        let halfObliqTan = tan(obliqCorr / 2.0)
        let varY = halfObliqTan * halfObliqTan
        let meanLongRad = deg2rad(meanLongDeg)
        let eqOfTimeMinutes =
            4.0
            * rad2deg(
                varY * sin(2.0 * meanLongRad)
                    - 2.0 * eccent * sin(meanAnomRad)
                    + 4.0 * eccent * varY * sin(meanAnomRad) * cos(2.0 * meanLongRad)
                    - 0.5 * varY * varY * sin(4.0 * meanLongRad)
                    - 1.25 * eccent * eccent * sin(2.0 * meanAnomRad)
            )

        let solarNoonMinutes = 720.0 - 4.0 * longitude - eqOfTimeMinutes + tzOffsetMinutes
        return (solarNoonMinutes, sunDeclin)
    }

    private static func cosHourAngle(latRad: Double, sunDeclin: Double, zenithDeg: Double) -> Double {
        let denom = cos(latRad) * cos(sunDeclin)
        if abs(denom) < 1e-9 {
            return (latRad * sunDeclin >= 0) ? -2.0 : 2.0
        }
        return (cos(deg2rad(zenithDeg)) / denom) - (tan(latRad) * tan(sunDeclin))
    }

    private static func normalizeDegrees(_ degrees: Double) -> Double {
        let mod = degrees.truncatingRemainder(dividingBy: 360.0)
        return mod >= 0 ? mod : mod + 360.0
    }

    private static func clampMinute(_ minute: Double) -> Double {
        min(1_440.0, max(0.0, minute))
    }

    private static func deg2rad(_ degrees: Double) -> Double {
        degrees * .pi / 180.0
    }

    private static func rad2deg(_ radians: Double) -> Double {
        radians * 180.0 / .pi
    }
}

/// Thread-safe in-memory cache keyed by `(dateKey, timeZone.identifier)` so Canvas
/// redraws never recompute ephemeris on frame ticks.
public final class SolarEphemerisCache: @unchecked Sendable {
    public static let shared = SolarEphemerisCache()

    private let lock = NSLock()
    private var entries: [String: SolarDaylightWindow?] = [:]

    public init() {}

    public func window(for date: Date, dateKey: String, timeZone: TimeZone) -> SolarDaylightWindow? {
        let cacheKey = "\(dateKey)|\(timeZone.identifier)"
        lock.lock()
        if let cached = entries[cacheKey] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        let computed = SolarEphemeris.compute(date: date, timeZone: timeZone)

        lock.lock()
        if entries.count > 64 {
            entries.removeAll(keepingCapacity: true)
        }
        entries[cacheKey] = computed
        lock.unlock()
        return computed
    }

    public func clear() {
        lock.lock()
        entries.removeAll()
        lock.unlock()
    }
}
