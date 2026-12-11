import Foundation
import CoreLocation

/// Wraps CLLocationManager as an async, `@Observable` state machine. A single
/// `requestLocation()` call either returns a coordinate or throws a typed error
/// the UI can message precisely (denied vs unavailable).
@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {
    enum LocationError: LocalizedError {
        case denied, unavailable
        var errorDescription: String? {
            switch self {
            case .denied: return L10n.t("errorGeoDenied")
            case .unavailable: return L10n.t("errorGeoUnavailable")
            }
        }
    }

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocationCoordinate2D, Error>?

    private(set) var isRequesting = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    /// Request a one-shot fix. Prompts for permission if needed.
    @MainActor
    func requestLocation() async throws -> CLLocationCoordinate2D {
        isRequesting = true
        defer { isRequesting = false }
        let status = manager.authorizationStatus
        if status == .denied || status == .restricted { throw LocationError.denied }
        if status == .notDetermined { manager.requestWhenInUseAuthorization() }
        return try await withCheckedThrowingContinuation { cont in
            self.continuation = cont
            self.manager.requestLocation()
        }
    }

    // MARK: CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coord = locations.last?.coordinate else {
            finish(.failure(LocationError.unavailable)); return
        }
        finish(.success(coord))
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if let clError = error as? CLError, clError.code == .denied {
            finish(.failure(LocationError.denied))
        } else {
            finish(.failure(LocationError.unavailable))
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // When the user responds to the prompt, kick off the actual fix.
        let status = manager.authorizationStatus
        if continuation != nil {
            switch status {
            case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
            case .denied, .restricted: finish(.failure(LocationError.denied))
            default: break
            }
        }
    }

    private func finish(_ result: Result<CLLocationCoordinate2D, Error>) {
        continuation?.resume(with: result)
        continuation = nil
    }
}
