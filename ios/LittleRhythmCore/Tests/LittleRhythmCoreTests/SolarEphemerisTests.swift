import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("WOW-001 — NOAA Solar Ephemeris Accuracy, DST, Polar & Cache")
struct SolarEphemerisTests {
    private struct SolarReferenceCase {
        let tzId: String
        let year: Int
        let month: Int
        let day: Int
        let sunriseMin: Double
        let sunsetMin: Double
    }

    private func makeDate(
        in timeZone: TimeZone,
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 12
    ) throws -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return try #require(
            cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: 0))
        )
    }

    private func assertSolarWithin10Min(_ testCase: SolarReferenceCase) throws {
        let timeZone = try #require(TimeZone(identifier: testCase.tzId))
        let date = try makeDate(in: timeZone, year: testCase.year, month: testCase.month, day: testCase.day)
        let window = try #require(SolarEphemeris.compute(date: date, timeZone: timeZone))
        #expect(window.kind == .normal)
        #expect(abs(window.sunriseMinute - testCase.sunriseMin) <= 10.0)
        #expect(abs(window.sunsetMinute - testCase.sunsetMin) <= 10.0)
        #expect(window.civilDawnMinute <= window.sunriseMinute)
        #expect(window.sunriseMinute < window.sunsetMinute)
        #expect(window.sunsetMinute <= window.civilDuskMinute)
        #expect(window.civilDawnMinute >= 0 && window.civilDuskMinute <= 1_440)
    }

    @Test("Belgrade equinox, solstice, and DST transitions match reference sunrise/sunset within ±10 min")
    func belgradeSolsticeEquinoxAndDST() throws {
        let cases = [
            SolarReferenceCase(
                tzId: "Europe/Belgrade", year: 2026, month: 3, day: 20, sunriseMin: 339, sunsetMin: 1_070),
            SolarReferenceCase(
                tzId: "Europe/Belgrade", year: 2026, month: 6, day: 21, sunriseMin: 292, sunsetMin: 1_228),
            SolarReferenceCase(
                tzId: "Europe/Belgrade", year: 2026, month: 9, day: 22, sunriseMin: 385, sunsetMin: 1_114),
            SolarReferenceCase(
                tzId: "Europe/Belgrade", year: 2026, month: 12, day: 21, sunriseMin: 433, sunsetMin: 960),
            // EU Spring Forward Mar 29 (CEST) and Fall Back Oct 25 (CET)
            SolarReferenceCase(
                tzId: "Europe/Belgrade", year: 2026, month: 3, day: 29, sunriseMin: 383, sunsetMin: 1_142),
            SolarReferenceCase(
                tzId: "Europe/Belgrade", year: 2026, month: 10, day: 25, sunriseMin: 365, sunsetMin: 997),
        ]
        for item in cases {
            try assertSolarWithin10Min(item)
        }
    }

    @Test("Užice, Vienna, Zurich, Chicago, and Sydney match reference sunrise/sunset within ±10 min")
    func multiCityAndUziceAccuracy() throws {
        let belgradeTZ = try #require(TimeZone(identifier: "Europe/Belgrade"))
        let junDate = try makeDate(in: belgradeTZ, year: 2026, month: 6, day: 21)
        let uziceJun = SolarEphemeris.compute(
            date: junDate, latitude: 43.8556, longitude: 19.8425, timeZone: belgradeTZ
        )
        let belgradeJun = try #require(SolarEphemeris.compute(date: junDate, timeZone: belgradeTZ))
        #expect(abs(uziceJun.sunriseMinute - belgradeJun.sunriseMinute) <= 10.0)
        #expect(abs(uziceJun.sunsetMinute - belgradeJun.sunsetMinute) <= 10.0)

        let cases = [
            SolarReferenceCase(tzId: "Europe/Vienna", year: 2026, month: 6, day: 21, sunriseMin: 293, sunsetMin: 1_258),
            SolarReferenceCase(tzId: "Europe/Zurich", year: 2026, month: 6, day: 21, sunriseMin: 329, sunsetMin: 1_286),
            SolarReferenceCase(
                tzId: "America/Chicago", year: 2026, month: 6, day: 21, sunriseMin: 316, sunsetMin: 1_229),
            SolarReferenceCase(
                tzId: "America/Chicago", year: 2026, month: 12, day: 21, sunriseMin: 435, sunsetMin: 983),
            SolarReferenceCase(
                tzId: "Australia/Sydney", year: 2026, month: 6, day: 21, sunriseMin: 420, sunsetMin: 1_014),
            SolarReferenceCase(
                tzId: "Australia/Sydney", year: 2026, month: 12, day: 21, sunriseMin: 340, sunsetMin: 1_206),
        ]
        for item in cases {
            try assertSolarWithin10Min(item)
        }
    }

    @Test("Polar latitudes handle midnight sun and polar night without NaN; unknown timezone returns nil")
    func polarLatitudesAndUnknownTimeZone() throws {
        let arcticTZ = try #require(TimeZone(identifier: "Arctic/Longyearbyen"))
        let jun = try makeDate(in: arcticTZ, year: 2026, month: 6, day: 21)
        let dec = try makeDate(in: arcticTZ, year: 2026, month: 12, day: 21)

        let polarDay = try #require(SolarEphemeris.compute(date: jun, timeZone: arcticTZ))
        let polarNight = try #require(SolarEphemeris.compute(date: dec, timeZone: arcticTZ))
        #expect(polarDay.kind == .polarDay)
        #expect(polarNight.kind == .polarNight)
        #expect(polarDay.sunriseMinute.isFinite && polarNight.sunsetMinute.isFinite)

        let osloTZ = try #require(TimeZone(identifier: "Europe/Oslo"))
        let tromsoSummer = SolarEphemeris.compute(date: jun, latitude: 69.6492, longitude: 18.9553, timeZone: osloTZ)
        let tromsoWinter = SolarEphemeris.compute(date: dec, latitude: 69.6492, longitude: 18.9553, timeZone: osloTZ)
        #expect(tromsoSummer.kind == .polarDay)
        #expect(tromsoWinter.kind == .polarNight)

        let fixedOffset = try #require(TimeZone(secondsFromGMT: 7_200))
        #expect(SolarEphemeris.compute(date: jun, timeZone: fixedOffset) == nil)
    }

    @Test("SolarEphemerisCache caches per (dateKey, timeZone) cleanly")
    func solarCacheReturnsConsistentWindow() throws {
        let cache = SolarEphemerisCache()
        let timeZone = try #require(TimeZone(identifier: "Europe/Belgrade"))
        let date = try makeDate(in: timeZone, year: 2026, month: 11, day: 27)
        let first = cache.window(for: date, dateKey: "2026-11-27", timeZone: timeZone)
        let second = cache.window(for: date, dateKey: "2026-11-27", timeZone: timeZone)
        #expect(first != nil)
        #expect(first == second)

        let fixed = try #require(TimeZone(secondsFromGMT: 3_600))
        #expect(cache.window(for: date, dateKey: "2026-11-27", timeZone: fixed) == nil)
    }
}
