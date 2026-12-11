import SwiftUI
import MapKit

struct PharmacyRow: View {
    let pharmacy: Pharmacy
    let isNearest: Bool
    @Environment(\.openURL) private var openURL

    private var status: OpeningStatus { OpeningHoursParser.status(pharmacy.openingHoursRaw) }
    private var distance: String { Distance.format(pharmacy.distanceMeters) }
    private var walk: String { L10n.t("walk", Distance.walkingMinutes(pharmacy.distanceMeters)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        if isNearest {
                            Text(L10n.t("nearest").uppercased())
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.brandGreen.opacity(0.15), in: Capsule())
                                .foregroundStyle(Color.brandGreen)
                        }
                        Text(pharmacy.name).font(.headline)
                    }
                    Text("\(distance) · \(walk)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                OpenBadge(status: status)
            }

            if let address = pharmacy.address {
                Text(address).font(.subheadline).foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                Button {
                    openInMaps()
                } label: { Label(L10n.t("directions"), systemImage: "arrow.triangle.turn.up.right.diamond") }
                    .buttonStyle(.borderedProminent)

                if let phone = pharmacy.phone, let url = URL(string: "tel:\(phone.filter { !$0.isWhitespace })") {
                    Button { openURL(url) } label: { Label(L10n.t("call"), systemImage: "phone") }
                        .buttonStyle(.bordered)
                }
                if let website = pharmacy.website {
                    Button { openURL(website) } label: { Label(L10n.t("website"), systemImage: "safari") }
                        .buttonStyle(.bordered)
                }
            }
            .font(.subheadline)
            .buttonBorderShape(.capsule)

            if pharmacy.wheelchair == .yes {
                Label(L10n.t("wheelchair"), systemImage: "figure.roll")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(pharmacy.name), \(distance), \(walk)")
    }

    private func openInMaps() {
        let placemark = MKPlacemark(coordinate: pharmacy.coordinate)
        let item = MKMapItem(placemark: placemark)
        item.name = pharmacy.name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}
