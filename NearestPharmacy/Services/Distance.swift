import Foundation
import CoreLocation

enum Distance {
    /// Great-circle distance in metres (haversine). CoreLocation could do this,
    /// but keeping it explicit makes it unit-testable without a CLLocation.
    static func meters(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D) -> CLLocationDistance {
        let earth = 6_371_000.0
        let dLat = (b.latitude - a.latitude) * .pi / 180
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let lat1 = a.latitude * .pi / 180
        let lat2 = b.latitude * .pi / 180
        let h = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * earth * asin(min(1, sqrt(h)))
    }

    /// Localised, compact distance string ("240 m", "1.5 km", "23 km").
    static func format(_ meters: CLLocationDistance, locale: Locale = .current) -> String {
        let fmt = MeasurementFormatter()
        fmt.locale = locale
        fmt.unitOptions = .naturalScale
        fmt.numberFormatter.maximumFractionDigits = meters < 10_000 ? 1 : 0
        if meters < 1000 {
            let rounded = (meters / 10).rounded() * 10
            return fmt.string(from: Measurement(value: rounded, unit: UnitLength.meters))
        }
        return fmt.string(from: Measurement(value: meters, unit: UnitLength.meters))
    }

    /// Rough walking time at ~1.35 m/s, min 1 minute. Never presented as routed.
    static func walkingMinutes(_ meters: CLLocationDistance) -> Int {
        max(1, Int((meters / 1.35 / 60).rounded(.up)))
    }
}
