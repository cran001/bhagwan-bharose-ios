import XCTest
@testable import BhagwanBharose

final class CalendarEventDateResolverTests: XCTestCase {
    func testParanaStartResolvesToSelectedCalendarDateAcrossTimezones() {
        let zoneIds = ["Asia/Kolkata", "UTC", "America/Los_Angeles"]
        for id in zoneIds {
            let zone = TimeZone(identifier: id)!
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = zone
            let date = cal.date(from: DateComponents(year: 2026, month: 9, day: 1, hour: 6, minute: 30))!
            let event = makeEventWithParana(startDate: date, id: 1)

            let resolved = CalendarEventDateResolver.earliestCompleteParanaForDate(
                events: [event],
                date: date,
                calendarZone: zone
            )
            XCTAssertEqual(resolved?.id, event.id)
        }
    }

    func testEarliestCompleteParanaWindowSelected() {
        let zone = TimeZone(identifier: "Asia/Kolkata")!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let lateDate = cal.date(from: DateComponents(year: 2026, month: 9, day: 1, hour: 8, minute: 0))!
        let earlyDate = cal.date(from: DateComponents(year: 2026, month: 9, day: 1, hour: 6, minute: 0))!

        let late = makeEventWithParana(startDate: lateDate, id: 2)
        let early = makeEventWithParana(startDate: earlyDate, id: 1)

        let resolved = CalendarEventDateResolver.earliestCompleteParanaForDate(
            events: [late, early],
            date: earlyDate,
            calendarZone: zone
        )
        XCTAssertEqual(resolved?.id, early.id)
    }

    func testTodayFastWithTomorrowParanaIsNotBreakFastToday() {
        let zone = TimeZone(identifier: "Asia/Kolkata")!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let today = cal.date(from: DateComponents(year: 2026, month: 9, day: 1, hour: 6, minute: 0))!
        let tomorrow = cal.date(from: DateComponents(year: 2026, month: 9, day: 2, hour: 6, minute: 0))!

        let event = makeEventWithParana(startDate: tomorrow, id: 1)
        let resolved = CalendarEventDateResolver.earliestCompleteParanaForDate(
            events: [event],
            date: today,
            calendarZone: zone
        )
        XCTAssertNil(resolved)
    }

    private func makeEventWithParana(startDate: Date, id: Int64) -> VaishnavaEventData {
        let startMillis = Int64(startDate.timeIntervalSince1970 * 1000.0)
        return VaishnavaEventData(
            id: id,
            dateMillis: startMillis - 86_400_000,
            eventName: "Ekadashi",
            eventType: "Fasting",
            description: "",
            paranaStartTimeMillis: startMillis,
            paranaEndTimeMillis: startMillis + 3_600_000
        )
    }
}
