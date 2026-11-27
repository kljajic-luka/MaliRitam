import Foundation

/// Geographic coordinate pair (degrees; north positive, east positive) mapped from a
/// canonical IANA timezone identifier without requesting device location permissions.
public struct SolarCoordinate: Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

/// Static offline lookup table (~90 canonical IANA timezones -> representative city coordinates).
/// Unrecognized or fixed-offset timezones (`GMT+2`, `UTC`) return `nil` so the astronomical rim
/// hides gracefully without guessing location.
public enum SolarTimezoneCoordinates {
    public static func coordinate(for timeZone: TimeZone) -> SolarCoordinate? {
        table[timeZone.identifier]
    }

    public static func coordinate(forIdentifier identifier: String) -> SolarCoordinate? {
        table[identifier]
    }

    private static let table: [String: SolarCoordinate] = [
        // Balkans & Central / Western Europe
        "Europe/Belgrade": SolarCoordinate(latitude: 44.7866, longitude: 20.4489),
        "Europe/Zagreb": SolarCoordinate(latitude: 45.8150, longitude: 15.9819),
        "Europe/Sarajevo": SolarCoordinate(latitude: 43.8563, longitude: 18.4131),
        "Europe/Podgorica": SolarCoordinate(latitude: 42.4304, longitude: 19.2594),
        "Europe/Skopje": SolarCoordinate(latitude: 41.9981, longitude: 21.4254),
        "Europe/Ljubljana": SolarCoordinate(latitude: 46.0569, longitude: 14.5058),
        "Europe/Vienna": SolarCoordinate(latitude: 48.2082, longitude: 16.3738),
        "Europe/Zurich": SolarCoordinate(latitude: 47.3769, longitude: 8.5417),
        "Europe/Berlin": SolarCoordinate(latitude: 52.5200, longitude: 13.4050),
        "Europe/Munich": SolarCoordinate(latitude: 48.1351, longitude: 11.5820),
        "Europe/Budapest": SolarCoordinate(latitude: 47.4979, longitude: 19.0402),
        "Europe/Prague": SolarCoordinate(latitude: 50.0755, longitude: 14.4378),
        "Europe/Bratislava": SolarCoordinate(latitude: 48.1486, longitude: 17.1077),
        "Europe/Bucharest": SolarCoordinate(latitude: 44.4268, longitude: 26.1025),
        "Europe/Sofia": SolarCoordinate(latitude: 42.6977, longitude: 23.3219),
        "Europe/Athens": SolarCoordinate(latitude: 37.9838, longitude: 23.7275),
        "Europe/Rome": SolarCoordinate(latitude: 41.9028, longitude: 12.4964),
        "Europe/Madrid": SolarCoordinate(latitude: 40.4168, longitude: -3.7038),
        "Europe/Lisbon": SolarCoordinate(latitude: 38.7223, longitude: -9.1393),
        "Europe/Paris": SolarCoordinate(latitude: 48.8566, longitude: 2.3522),
        "Europe/Brussels": SolarCoordinate(latitude: 50.8503, longitude: 4.3517),
        "Europe/Amsterdam": SolarCoordinate(latitude: 52.3676, longitude: 4.9041),
        "Europe/London": SolarCoordinate(latitude: 51.5072, longitude: -0.1276),
        "Europe/Dublin": SolarCoordinate(latitude: 53.3498, longitude: -6.2603),
        "Europe/Warsaw": SolarCoordinate(latitude: 52.2297, longitude: 21.0122),
        "Europe/Kiev": SolarCoordinate(latitude: 50.4501, longitude: 30.5234),
        "Europe/Kyiv": SolarCoordinate(latitude: 50.4501, longitude: 30.5234),
        "Europe/Istanbul": SolarCoordinate(latitude: 41.0082, longitude: 28.9784),
        "Europe/Moscow": SolarCoordinate(latitude: 55.7558, longitude: 37.6173),
        "Europe/Copenhagen": SolarCoordinate(latitude: 55.6761, longitude: 12.5683),
        "Europe/Stockholm": SolarCoordinate(latitude: 59.3293, longitude: 18.0686),
        "Europe/Oslo": SolarCoordinate(latitude: 59.9139, longitude: 10.7522),
        "Europe/Helsinki": SolarCoordinate(latitude: 60.1699, longitude: 24.9384),
        "Europe/Riga": SolarCoordinate(latitude: 56.9496, longitude: 24.1052),
        "Europe/Tallinn": SolarCoordinate(latitude: 59.4370, longitude: 24.7536),
        "Europe/Vilnius": SolarCoordinate(latitude: 54.6872, longitude: 25.2797),
        "Atlantic/Reykjavik": SolarCoordinate(latitude: 64.1466, longitude: -21.9426),
        "Arctic/Longyearbyen": SolarCoordinate(latitude: 78.2232, longitude: 15.6267),

        // Americas
        "America/New_York": SolarCoordinate(latitude: 40.7128, longitude: -74.0060),
        "America/Chicago": SolarCoordinate(latitude: 41.8781, longitude: -87.6298),
        "America/Denver": SolarCoordinate(latitude: 39.7392, longitude: -104.9903),
        "America/Phoenix": SolarCoordinate(latitude: 33.4484, longitude: -112.0740),
        "America/Los_Angeles": SolarCoordinate(latitude: 34.0522, longitude: -118.2437),
        "America/Anchorage": SolarCoordinate(latitude: 61.2181, longitude: -149.9003),
        "Pacific/Honolulu": SolarCoordinate(latitude: 21.3069, longitude: -157.8583),
        "America/Toronto": SolarCoordinate(latitude: 43.6532, longitude: -79.3832),
        "America/Vancouver": SolarCoordinate(latitude: 49.2827, longitude: -123.1207),
        "America/Montreal": SolarCoordinate(latitude: 45.5017, longitude: -73.5673),
        "America/Halifax": SolarCoordinate(latitude: 44.6488, longitude: -63.5752),
        "America/St_Johns": SolarCoordinate(latitude: 47.5615, longitude: -52.7126),
        "America/Mexico_City": SolarCoordinate(latitude: 19.4326, longitude: -99.1332),
        "America/Bogota": SolarCoordinate(latitude: 4.7110, longitude: -74.0721),
        "America/Lima": SolarCoordinate(latitude: -12.0464, longitude: -77.0428),
        "America/Santiago": SolarCoordinate(latitude: -33.4489, longitude: -70.6693),
        "America/Sao_Paulo": SolarCoordinate(latitude: -23.5505, longitude: -46.6333),
        "America/Argentina/Buenos_Aires": SolarCoordinate(latitude: -34.6037, longitude: -58.3816),

        // Oceania
        "Australia/Sydney": SolarCoordinate(latitude: -33.8688, longitude: 151.2093),
        "Australia/Melbourne": SolarCoordinate(latitude: -37.8136, longitude: 144.9631),
        "Australia/Brisbane": SolarCoordinate(latitude: -27.4698, longitude: 153.0251),
        "Australia/Perth": SolarCoordinate(latitude: -31.9505, longitude: 115.8605),
        "Australia/Adelaide": SolarCoordinate(latitude: -34.9285, longitude: 138.6007),
        "Pacific/Auckland": SolarCoordinate(latitude: -36.8485, longitude: 174.7633),

        // Asia, Middle East & Africa
        "Asia/Dubai": SolarCoordinate(latitude: 25.2048, longitude: 55.2708),
        "Asia/Riyadh": SolarCoordinate(latitude: 24.7136, longitude: 46.6753),
        "Asia/Jerusalem": SolarCoordinate(latitude: 31.7683, longitude: 35.2137),
        "Asia/Beirut": SolarCoordinate(latitude: 33.8938, longitude: 35.5018),
        "Asia/Qatar": SolarCoordinate(latitude: 25.2854, longitude: 51.5310),
        "Asia/Tehran": SolarCoordinate(latitude: 35.6892, longitude: 51.3890),
        "Asia/Kolkata": SolarCoordinate(latitude: 28.6139, longitude: 77.2090),
        "Asia/Calcutta": SolarCoordinate(latitude: 22.5726, longitude: 88.3639),
        "Asia/Dhaka": SolarCoordinate(latitude: 23.8103, longitude: 90.4125),
        "Asia/Bangkok": SolarCoordinate(latitude: 13.7563, longitude: 100.5018),
        "Asia/Jakarta": SolarCoordinate(latitude: -6.2088, longitude: 106.8456),
        "Asia/Singapore": SolarCoordinate(latitude: 1.3521, longitude: 103.8198),
        "Asia/Kuala_Lumpur": SolarCoordinate(latitude: 3.1390, longitude: 101.6869),
        "Asia/Manila": SolarCoordinate(latitude: 14.5995, longitude: 120.9842),
        "Asia/Hong_Kong": SolarCoordinate(latitude: 22.3193, longitude: 114.1694),
        "Asia/Shanghai": SolarCoordinate(latitude: 31.2304, longitude: 121.4737),
        "Asia/Taipei": SolarCoordinate(latitude: 25.0330, longitude: 121.5654),
        "Asia/Seoul": SolarCoordinate(latitude: 37.5665, longitude: 126.9780),
        "Asia/Tokyo": SolarCoordinate(latitude: 35.6762, longitude: 139.6503),
        "Africa/Cairo": SolarCoordinate(latitude: 30.0444, longitude: 31.2357),
        "Africa/Casablanca": SolarCoordinate(latitude: 33.5731, longitude: -7.5898),
        "Africa/Tunis": SolarCoordinate(latitude: 36.8065, longitude: 10.1815),
        "Africa/Lagos": SolarCoordinate(latitude: 6.5244, longitude: 3.3792),
        "Africa/Nairobi": SolarCoordinate(latitude: -1.2921, longitude: 36.8219),
        "Africa/Johannesburg": SolarCoordinate(latitude: -26.2041, longitude: 28.0473),
    ]
}
