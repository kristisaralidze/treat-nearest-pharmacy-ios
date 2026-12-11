import Foundation
import CoreLocation

/// Deterministic provider for previews and tests — no network.
struct MockPharmacyProvider: PharmacyProviding {
    var pharmacies: [Pharmacy]
    func nearby(_ center: CLLocationCoordinate2D, radiusMeters: Double) async throws -> [Pharmacy] {
        pharmacies
            .map { var p = $0; p.distanceMeters = Distance.meters(from: center, to: p.coordinate); return p }
            .sorted { $0.distanceMeters < $1.distanceMeters }
    }

    static let sample = MockPharmacyProvider(pharmacies: [
        Pharmacy(id: "node/1", name: "Yliopiston Apteekki", coordinate: .init(latitude: 60.1699, longitude: 24.9410),
                 distanceMeters: 0, address: "Mannerheimintie 5, Helsinki", phone: "+358 300 20200",
                 website: URL(string: "https://www.yliopistonapteekki.fi"), openingHoursRaw: "Mo-Fr 07:00-24:00; Sa-Su 09:00-24:00",
                 isDispensing: true, wheelchair: .yes),
        Pharmacy(id: "node/2", name: "Kampin Apteekki", coordinate: .init(latitude: 60.1690, longitude: 24.9320),
                 distanceMeters: 0, address: "Urho Kekkosen katu 1, Helsinki", openingHoursRaw: "Mo-Fr 09:00-20:00; Sa 10:00-18:00",
                 isDispensing: false, wheelchair: .yes),
        Pharmacy(id: "node/3", name: "24h Päivystävä Apteekki", coordinate: .init(latitude: 60.1720, longitude: 24.9450),
                 distanceMeters: 0, address: "Helsinki", openingHoursRaw: "24/7", isDispensing: true, wheelchair: nil),
    ])
}
