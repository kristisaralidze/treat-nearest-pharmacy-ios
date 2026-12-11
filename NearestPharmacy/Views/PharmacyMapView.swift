import SwiftUI
import MapKit

/// Map of nearby pharmacies with a user marker. Selecting a marker drives the
/// shared `selectedID`; the camera follows the selection and the result set.
struct PharmacyMapView: View {
    let pharmacies: [Pharmacy]
    let userCoordinate: CLLocationCoordinate2D?
    @Binding var selectedID: String?

    @State private var camera: MapCameraPosition = .automatic

    var body: some View {
        Map(position: $camera, selection: $selectedID) {
            if let user = userCoordinate {
                Annotation(L10n.t("useMyLocation"), coordinate: user) {
                    Circle().fill(Color.brandGreen)
                        .frame(width: 16, height: 16)
                        .overlay(Circle().stroke(.white, lineWidth: 3))
                        .accessibilityLabel(L10n.t("useMyLocation"))
                }
            }
            ForEach(pharmacies) { pharmacy in
                Marker(pharmacy.name, systemImage: "cross.fill", coordinate: pharmacy.coordinate)
                    .tint(pharmacy.id == selectedID ? .closedRed : .brandGreen)
                    .tag(pharmacy.id)
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
        .onChange(of: pharmacies) { _, _ in frameContent() }
        .onChange(of: selectedID) { _, id in focus(id) }
        .onAppear { frameContent() }
    }

    private func focus(_ id: String?) {
        guard let id, let p = pharmacies.first(where: { $0.id == id }) else { return }
        withAnimation {
            camera = .region(MKCoordinateRegion(
                center: p.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)))
        }
    }

    private func frameContent() {
        var coords = pharmacies.map(\.coordinate)
        if let user = userCoordinate { coords.append(user) }
        guard !coords.isEmpty else { return }
        if coords.count == 1 {
            camera = .region(MKCoordinateRegion(center: coords[0],
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)))
            return
        }
        let lats = coords.map(\.latitude), lons = coords.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude: (lats.min()! + lats.max()!) / 2,
            longitude: (lons.min()! + lons.max()!) / 2)
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.01, (lats.max()! - lats.min()!) * 1.4),
            longitudeDelta: max(0.01, (lons.max()! - lons.min()!) * 1.4))
        withAnimation { camera = .region(MKCoordinateRegion(center: center, span: span)) }
    }
}
