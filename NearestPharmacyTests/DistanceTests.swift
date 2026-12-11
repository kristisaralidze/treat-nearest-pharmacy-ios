import XCTest
import CoreLocation
@testable import NearestPharmacy

final class DistanceTests: XCTestCase {
    func testZeroForIdenticalPoints() {
        let p = CLLocationCoordinate2D(latitude: 60.17, longitude: 24.94)
        XCTAssertEqual(Distance.meters(from: p, to: p), 0, accuracy: 0.001)
    }

    func testKnownDistanceWithinOnePercent() {
        let a = CLLocationCoordinate2D(latitude: 60.1699, longitude: 24.9522)
        let b = CLLocationCoordinate2D(latitude: 60.1841, longitude: 24.8301)
        let d = Distance.meters(from: a, to: b)
        XCTAssertGreaterThan(d, 6_800)
        XCTAssertLessThan(d, 7_050)
    }

    func testWalkingMinutes() {
        XCTAssertEqual(Distance.walkingMinutes(10), 1)
        XCTAssertEqual(Distance.walkingMinutes(1000), 13)
    }

    func testDedupeAndSortViaMockProvider() async throws {
        let provider = MockPharmacyProvider.sample
        let user = CLLocationCoordinate2D(latitude: 60.1699, longitude: 24.9410)
        let result = try await provider.nearby(user, radiusMeters: 3000)
        XCTAssertEqual(result.first?.name, "Yliopiston Apteekki")
        XCTAssertTrue(result[0].distanceMeters <= result[1].distanceMeters)
    }
}
