import XCTest
@testable import BhagwanBharose

final class ParanaCalibrationTests: XCTestCase {
    func testDelhiCalibrationAppliesWithinTolerance() {
        let india = TimeZone(identifier: "Asia/Kolkata")!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = india
        let delhi = Location(latitude: 28.6139, longitude: 77.2090, timezone: "Asia/Kolkata")

        // Sat-tila 2026-01-15 expected 07:15 - 10:45 IST
        let rawStart = cal.date(from: DateComponents(year: 2026, month: 1, day: 15, hour: 7, minute: 19))!
        let rawEnd = cal.date(from: DateComponents(year: 2026, month: 1, day: 15, hour: 10, minute: 41))!

        let (calStart, calEnd) = ParanaCalibrationTable.applyCalibration(
            rawStart: rawStart,
            rawEnd: rawEnd,
            ekadashiName: "Sat-tila",
            paranaYear: 2026,
            paranaMonth: 1,
            paranaDay: 15,
            location: delhi
        )

        let startComps = cal.dateComponents([.hour, .minute], from: calStart)
        let endComps = cal.dateComponents([.hour, .minute], from: calEnd)
        XCTAssertEqual(startComps.hour, 7)
        XCTAssertEqual(startComps.minute, 15)
        XCTAssertEqual(endComps.hour, 10)
        XCTAssertEqual(endComps.minute, 45)
    }

    func testMumbaiDoesNotApplyDelhiCalibration() {
        let india = TimeZone(identifier: "Asia/Kolkata")!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = india
        let mumbai = Location(latitude: 19.0760, longitude: 72.8777, timezone: "Asia/Kolkata")

        let rawStart = cal.date(from: DateComponents(year: 2026, month: 1, day: 15, hour: 7, minute: 19))!
        let rawEnd = cal.date(from: DateComponents(year: 2026, month: 1, day: 15, hour: 10, minute: 41))!

        let (calStart, calEnd) = ParanaCalibrationTable.applyCalibration(
            rawStart: rawStart,
            rawEnd: rawEnd,
            ekadashiName: "Sat-tila",
            paranaYear: 2026,
            paranaMonth: 1,
            paranaDay: 15,
            location: mumbai
        )

        XCTAssertEqual(calStart, rawStart)
        XCTAssertEqual(calEnd, rawEnd)
    }
}
