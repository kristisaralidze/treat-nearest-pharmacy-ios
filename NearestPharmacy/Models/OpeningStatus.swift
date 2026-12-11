import Foundation

/// Result of evaluating an OSM `opening_hours` string against a moment in time.
struct OpeningStatus: Equatable {
    enum State { case open, closed, unknown }
    var state: State
    /// Minutes until the next open/close transition, when computable.
    var minutesUntilChange: Int?
    /// Human-friendly note, e.g. "closes 20:00" or "opens 08:00".
    var note: String?

    static let unknown = OpeningStatus(state: .unknown, minutesUntilChange: nil, note: nil)
}
