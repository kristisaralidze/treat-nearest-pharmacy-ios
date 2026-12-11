import Foundation
import CoreLocation

/// Live pharmacy data from OpenStreetMap via the Overpass API.
/// Races several mirrors so one slow/rate-limited instance never blocks a
/// result, normalises elements to `Pharmacy`, de-dupes and sorts by distance.
protocol PharmacyProviding {
    func nearby(_ center: CLLocationCoordinate2D, radiusMeters: Double) async throws -> [Pharmacy]
}

struct OverpassError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

final class OverpassClient: PharmacyProviding {
    private let endpoints: [URL]
    private let session: URLSession

    init(session: URLSession = .shared,
         endpoints: [URL] = [
            URL(string: "https://overpass-api.de/api/interpreter")!,
            URL(string: "https://overpass.kumi.systems/api/interpreter")!,
            URL(string: "https://maps.mail.ru/osm/tools/overpass/api/interpreter")!,
         ]) {
        self.session = session
        self.endpoints = endpoints
    }

    func nearby(_ center: CLLocationCoordinate2D, radiusMeters: Double) async throws -> [Pharmacy] {
        let query = Self.buildQuery(center: center, radius: radiusMeters)
        let body = "data=\(query.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? query)"
            .data(using: .utf8)!

        // Race every mirror in parallel and take the first that answers — Overpass
        // instances vary a lot in latency. The task group cancels the losers as
        // soon as one succeeds.
        return try await withThrowingTaskGroup(of: [OverpassElement].self) { group in
            for endpoint in endpoints {
                group.addTask { [session] in
                    var req = URLRequest(url: endpoint)
                    req.httpMethod = "POST"
                    req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
                    req.httpBody = body
                    req.timeoutInterval = 20
                    let (data, response) = try await session.data(for: req)
                    guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                        throw OverpassError(message: "Overpass error \((response as? HTTPURLResponse)?.statusCode ?? 0)")
                    }
                    return try JSONDecoder().decode(OverpassResponse.self, from: data).elements
                }
            }
            var lastError: Error?
            // Return the first non-throwing result; remember the last error otherwise.
            while !group.isEmpty {
                do {
                    if let elements = try await group.next() {
                        group.cancelAll()
                        return normalise(elements, user: center)
                    }
                } catch is CancellationError {
                    throw CancellationError()
                } catch {
                    lastError = error
                }
            }
            throw OverpassError(message: lastError?.localizedDescription ?? "All Overpass endpoints failed")
        }
    }

    private func normalise(_ elements: [OverpassElement], user: CLLocationCoordinate2D) -> [Pharmacy] {
        var result: [Pharmacy] = []
        for el in elements {
            guard let lat = el.lat ?? el.center?.lat, let lon = el.lon ?? el.center?.lon else { continue }
            let coord = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            let tags = el.tags ?? [:]
            let address = [
                [tags["addr:street"], tags["addr:housenumber"]].compactMap { $0 }.joined(separator: " "),
                tags["addr:postcode"], tags["addr:city"],
            ].filter { !($0?.isEmpty ?? true) }.compactMap { $0 }.joined(separator: ", ")

            // De-dupe: Overpass may return the same place as node + way.
            if result.contains(where: { $0.name == (tags["name"] ?? "") && Distance.meters(from: $0.coordinate, to: coord) < 25 }) {
                continue
            }
            result.append(Pharmacy(
                id: "\(el.type)/\(el.id)",
                name: tags["name"] ?? tags["brand"] ?? "Pharmacy",
                coordinate: coord,
                distanceMeters: Distance.meters(from: user, to: coord),
                address: address.isEmpty ? nil : address,
                phone: tags["phone"] ?? tags["contact:phone"],
                website: (tags["website"] ?? tags["contact:website"]).flatMap(URL.init(string:)),
                openingHoursRaw: tags["opening_hours"],
                isDispensing: tags["dispensing"] == "yes" || tags["opening_hours"] == "24/7",
                wheelchair: tags["wheelchair"].flatMap(Pharmacy.Wheelchair.init(rawValue:))
            ))
        }
        return result.sorted { $0.distanceMeters < $1.distanceMeters }
    }

    static func buildQuery(center: CLLocationCoordinate2D, radius: Double) -> String {
        let r = Int(radius.rounded())
        let lat = center.latitude, lon = center.longitude
        return """
        [out:json][timeout:25];
        (
          node["amenity"="pharmacy"](around:\(r),\(lat),\(lon));
          way["amenity"="pharmacy"](around:\(r),\(lat),\(lon));
          relation["amenity"="pharmacy"](around:\(r),\(lat),\(lon));
        );
        out center tags;
        """
    }
}

// MARK: - Overpass JSON

struct OverpassResponse: Decodable { let elements: [OverpassElement] }

struct OverpassElement: Decodable {
    let type: String
    let id: Int
    let lat: Double?
    let lon: Double?
    let center: Center?
    let tags: [String: String]?
    struct Center: Decodable { let lat: Double; let lon: Double }
}
