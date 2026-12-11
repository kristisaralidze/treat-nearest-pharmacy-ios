import Foundation
import CoreLocation

/// A normalised pharmacy, independent of the OpenStreetMap payload shape.
struct Pharmacy: Identifiable, Equatable {
    let id: String
    let name: String
    let coordinate: CLLocationCoordinate2D
    /// Straight-line distance from the user, in metres.
    var distanceMeters: CLLocationDistance
    var address: String?
    var phone: String?
    var website: URL?
    var openingHoursRaw: String?
    var isDispensing: Bool
    var wheelchair: Wheelchair?

    enum Wheelchair: String { case yes, limited, no }

    static func == (lhs: Pharmacy, rhs: Pharmacy) -> Bool { lhs.id == rhs.id }
}

extension CLLocationCoordinate2D: @retroactive Equatable {
    public static func == (lhs: CLLocationCoordinate2D, rhs: CLLocationCoordinate2D) -> Bool {
        lhs.latitude == rhs.latitude && lhs.longitude == rhs.longitude
    }
}
