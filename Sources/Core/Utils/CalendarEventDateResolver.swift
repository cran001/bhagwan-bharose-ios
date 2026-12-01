import Foundation

public enum CalendarEventDateResolver {
    public static func utcDateKeyMillis(for date: Date, in zone: TimeZone = .current) -> Int64 {
        DateTimeUtils.utcDateKeyMillis(for: date, in: zone)
    }

    public static func utcDateKeyMillis(year: Int, month: Int, day: Int) -> Int64 {
        DateTimeUtils.utcDateKeyMillis(year: year, month: month, day: day)
    }

    public static func paranaLocalDateComponents(
        for event: VaishnavaEventData,
        calendarZone: TimeZone
    ) -> DateComponents? {
        guard let startMillis = event.paranaStartTimeMillis else { return nil }
        let date = Date(timeIntervalSince1970: Double(startMillis) / 1000.0)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = calendarZone
        return cal.dateComponents([.year, .month, .day], from: date)
    }

    public static func earliestCompleteParanaForDate(
        events: [VaishnavaEventData],
        date: Date,
        calendarZone: TimeZone
    ) -> VaishnavaEventData? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = calendarZone
        let target = cal.dateComponents([.year, .month, .day], from: date)

        return events
            .filter { event in
                guard let start = event.paranaStartTimeMillis,
                      let end = event.paranaEndTimeMillis,
                      end >= start else {
                    return false
                }
                guard let paranaYMD = paranaLocalDateComponents(for: event, calendarZone: calendarZone) else {
                    return false
                }
                return paranaYMD.year == target.year
                    && paranaYMD.month == target.month
                    && paranaYMD.day == target.day
            }
            .min { ($0.paranaStartTimeMillis ?? 0) < ($1.paranaStartTimeMillis ?? 0) }
    }
}
