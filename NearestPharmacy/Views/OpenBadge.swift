import SwiftUI

/// Colour + text badge for open/closed/unknown. Status is conveyed by text as
/// well as colour, and summarised for VoiceOver.
struct OpenBadge: View {
    let status: OpeningStatus

    private var label: String {
        switch status.state {
        case .open: return L10n.t("open")
        case .closed: return L10n.t("closed")
        case .unknown: return L10n.t("hoursUnknown")
        }
    }
    private var color: Color {
        switch status.state {
        case .open: return .openGreen
        case .closed: return .closedRed
        case .unknown: return .secondary
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.subheadline.weight(.semibold)).foregroundStyle(color)
            if let note = status.note {
                Text(note).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label)\(status.note.map { ", \($0)" } ?? "")")
    }
}
