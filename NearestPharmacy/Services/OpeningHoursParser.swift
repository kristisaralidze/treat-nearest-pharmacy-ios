import Foundation

/// A pragmatic parser for the subset of OSM `opening_hours` that appears on
/// pharmacies: weekday ranges with time spans, `24/7`, overnight spans, and
/// multiple `;`-separated rules. Anything it cannot parse yields `.unknown` —
/// we never claim a pharmacy is open when we are not sure.
enum OpeningHoursParser {

    struct Interval: Equatable { let day: Int; let start: Int; let end: Int } // day 0=Sun…6=Sat, minutes from midnight

    private static let dayIndex: [String: Int] = [
        "Su": 0, "Mo": 1, "Tu": 2, "We": 3, "Th": 4, "Fr": 5, "Sa": 6,
    ]

    static func parse(_ raw: String?) -> [Interval]? {
        guard let raw = raw?.trimmingCharacters(in: .whitespaces), !raw.isEmpty else { return nil }
        if raw == "24/7" || raw.hasPrefix("24/7") {
            return (0..<7).map { Interval(day: $0, start: 0, end: 1440) }
        }
        var intervals: [Interval] = []
        for rule in raw.split(separator: ";") {
            let r = rule.trimmingCharacters(in: .whitespaces)
            if r.isEmpty { continue }
            if r.range(of: #"\boff\b|\bclosed\b"#, options: [.regularExpression, .caseInsensitive]) != nil,
               r.range(of: #"\d"#, options: .regularExpression) == nil {
                continue
            }
            guard let spaceRange = firstDayTimeSplit(r) else {
                // Bare time range with no day prefix => every day.
                if let span = parseSpanList(r) {
                    for (s, e) in span { for day in 0..<7 { intervals.append(Interval(day: day, start: s, end: e)) } }
                    continue
                }
                return nil
            }
            let dayPart = String(r[..<spaceRange.lowerBound]).replacingOccurrences(of: " ", with: "")
            let timePart = String(r[spaceRange.upperBound...]).trimmingCharacters(in: .whitespaces)
            if timePart.range(of: #"off|closed"#, options: [.regularExpression, .caseInsensitive]) != nil { continue }
            guard let days = parseDays(dayPart), let spans = parseSpanList(timePart) else { return nil }
            for day in days { for (s, e) in spans { intervals.append(Interval(day: day, start: s, end: e)) } }
        }
        return intervals.isEmpty ? nil : intervals
    }

    /// Finds the boundary between the day token(s) and the time token(s).
    private static func firstDayTimeSplit(_ r: String) -> Range<String.Index>? {
        // Pattern: <letters/commas/dashes/spaces> <digits...>. Split at the first space
        // that is followed by a digit.
        var idx = r.startIndex
        while idx < r.endIndex {
            if r[idx] == " " {
                let after = r.index(after: idx)
                if after < r.endIndex, r[after].isNumber { return idx..<after }
            }
            idx = r.index(after: idx)
        }
        return nil
    }

    private static func parseDays(_ token: String) -> [Int]? {
        var out = Set<Int>()
        for part in token.split(separator: ",") {
            let range = part.split(separator: "-")
            if range.count == 1 {
                guard let d = dayIndex[String(range[0])] else { return nil }
                out.insert(d)
            } else if range.count == 2 {
                guard let a = dayIndex[String(range[0])], let b = dayIndex[String(range[1])] else { return nil }
                var i = a
                while true { out.insert(i); if i == b { break }; i = (i + 1) % 7 }
            } else { return nil }
        }
        return Array(out)
    }

    private static func parseSpanList(_ s: String) -> [(Int, Int)]? {
        var spans: [(Int, Int)] = []
        for span in s.split(separator: ",") {
            guard let parsed = parseSpan(String(span)) else { return nil }
            spans.append(parsed)
        }
        return spans.isEmpty ? nil : spans
    }

    private static func parseSpan(_ span: String) -> (Int, Int)? {
        let parts = span.split(separator: "-")
        guard parts.count == 2, let start = parseTime(String(parts[0])), var end = parseTime(String(parts[1])) else { return nil }
        if end == 0 { end = 1440 }
        if end <= start { end += 1440 } // overnight
        return (start, end)
    }

    private static func parseTime(_ t: String) -> Int? {
        let comps = t.trimmingCharacters(in: .whitespaces).split(separator: ":")
        guard comps.count == 2, let h = Int(comps[0]), let m = Int(comps[1]), h <= 24, m <= 59 else { return nil }
        return h * 60 + m
    }

    /// Evaluate open/closed status for `now`.
    static func status(_ raw: String?, now: Date = Date(), calendar: Calendar = .current) -> OpeningStatus {
        guard let intervals = parse(raw) else { return .unknown }
        let comps = calendar.dateComponents([.weekday, .hour, .minute], from: now)
        let day = (comps.weekday ?? 1) - 1 // Calendar weekday: 1=Sun…7=Sat → 0…6
        let minutes = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)

        for offset in [0, -1] {
            let checkDay = (day + offset + 7) % 7
            for iv in intervals where iv.day == checkDay {
                let start = iv.start + (offset == -1 ? -1440 : 0)
                let end = iv.end + (offset == -1 ? -1440 : 0)
                if minutes >= start && minutes < end {
                    return OpeningStatus(state: .open, minutesUntilChange: end - minutes, note: note("closes", (end % 1440 + 1440) % 1440))
                }
            }
        }
        for ahead in 0..<8 {
            let checkDay = (day + ahead) % 7
            let starts = intervals.filter { $0.day == checkDay }.map(\.start)
                .filter { ahead > 0 || $0 > minutes }.sorted()
            if let start = starts.first {
                return OpeningStatus(state: .closed, minutesUntilChange: ahead * 1440 + start - minutes, note: note("opens", start % 1440))
            }
        }
        return OpeningStatus(state: .closed, minutesUntilChange: nil, note: nil)
    }

    private static func note(_ verb: String, _ minutesOfDay: Int) -> String {
        String(format: "%@ %02d:%02d", verb, (minutesOfDay / 60) % 24, minutesOfDay % 60)
    }
}
