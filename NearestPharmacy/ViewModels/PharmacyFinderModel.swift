import Foundation
import CoreLocation
import Observation

/// Owns the pharmacy query lifecycle: cancels superseded searches, auto-widens
/// the radius once on an empty result, and exposes a single `phase` the views
/// render from.
@Observable
@MainActor
final class PharmacyFinderModel {
    enum Phase: Equatable {
        case idle, loading, loaded, empty, failed(String)
    }

    private(set) var phase: Phase = .idle
    private(set) var pharmacies: [Pharmacy] = []
    private(set) var center: CLLocationCoordinate2D?
    var placeLabel: String = ""
    var openNowOnly: Bool = false
    var selectedID: String?

    private let provider: PharmacyProviding
    private var task: Task<Void, Never>?
    private let defaultRadius: Double = 2_000
    private let maxRadius: Double = 20_000

    init(provider: PharmacyProviding = OverpassClient()) {
        self.provider = provider
    }

    var visible: [Pharmacy] {
        guard openNowOnly else { return pharmacies }
        return pharmacies.filter { OpeningHoursParser.status($0.openingHoursRaw).state == .open }
    }

    func search(around coordinate: CLLocationCoordinate2D, label: String) {
        center = coordinate
        placeLabel = label
        selectedID = nil
        run(coordinate, radius: defaultRadius, autoWidened: false)
    }

    func widen() {
        guard let center else { return }
        run(center, radius: maxRadius, autoWidened: true)
    }

    private func run(_ coordinate: CLLocationCoordinate2D, radius: Double, autoWidened: Bool) {
        task?.cancel()
        phase = .loading
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let found = try await provider.nearby(coordinate, radiusMeters: radius)
                if Task.isCancelled { return }
                if found.isEmpty && !autoWidened && radius < maxRadius {
                    run(coordinate, radius: min(radius * 3, maxRadius), autoWidened: true)
                    return
                }
                pharmacies = found
                phase = found.isEmpty ? .empty : .loaded
            } catch is CancellationError {
                // superseded — ignore
            } catch {
                if !Task.isCancelled { phase = .failed(L10n.t("errorData")) }
            }
        }
    }
}
