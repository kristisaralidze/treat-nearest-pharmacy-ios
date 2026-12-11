import XCTest
@testable import NearestPharmacy

final class OpeningHoursParserTests: XCTestCase {
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        var c = DateComponents(); c.year = y; c.month = m; c.day = d; c.hour = h; c.minute = min
        return Calendar(identifier: .gregorian).date(from: c)!
    }

    func testParses247AsAlwaysOpen() {
        let wed = date(2026, 1, 7, 3, 0)
        XCTAssertEqual(OpeningHoursParser.status("24/7", now: wed).state, .open)
    }

    func testOpenInsideWeekdaySpan() {
        let wed1400 = date(2026, 1, 7, 14, 0)
        let s = OpeningHoursParser.status("Mo-Fr 08:00-20:00", now: wed1400)
        XCTAssertEqual(s.state, .open)
        XCTAssertEqual(s.note, "closes 20:00")
        XCTAssertEqual(s.minutesUntilChange, 360)
    }

    func testClosedOutsideSpanFindsNextOpening() {
        let wed2200 = date(2026, 1, 7, 22, 0)
        let s = OpeningHoursParser.status("Mo-Fr 08:00-20:00", now: wed2200)
        XCTAssertEqual(s.state, .closed)
        XCTAssertEqual(s.note, "opens 08:00")
    }

    func testMultiRuleWeekendHours() {
        let spec = "Mo-Fr 08:00-20:00; Sa 09:00-18:00; Su off"
        XCTAssertEqual(OpeningHoursParser.status(spec, now: date(2026, 1, 11, 10, 0)).state, .closed) // Sunday
        XCTAssertEqual(OpeningHoursParser.status(spec, now: date(2026, 1, 10, 10, 0)).state, .open)   // Saturday
    }

    func testOvernightSpanCrossingMidnight() {
        let thu0100 = date(2026, 1, 8, 1, 0)
        XCTAssertEqual(OpeningHoursParser.status("Mo-Su 22:00-02:00", now: thu0100).state, .open)
    }

    func testUnknownForUnparseableOrMissing() {
        XCTAssertEqual(OpeningHoursParser.status(nil).state, .unknown)
        XCTAssertEqual(OpeningHoursParser.status("by appointment").state, .unknown)
    }
}
