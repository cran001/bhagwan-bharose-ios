import XCTest
@testable import BhagwanBharose

final class SadhanaStatsUseCaseTests: XCTestCase {
    func testStreakCountsConsecutiveDaysEndingToday() {
        let today: Int64 = 20_000
        let active: Set<Int64> = [today, today - 1, today - 2]
        XCTAssertEqual(SadhanaStatsCalculator.computeCurrentStreak(activeEpochDays: active, todayEpochDay: today), 3)
    }

    func testTodayNotDoneYetDoesNotBreakStreak() {
        let today: Int64 = 20_000
        let active: Set<Int64> = [today - 1, today - 2]
        XCTAssertEqual(SadhanaStatsCalculator.computeCurrentStreak(activeEpochDays: active, todayEpochDay: today), 2)
    }

    func testMissedYesterdayEndsStreakEvenIfTodayActive() {
        let today: Int64 = 20_000
        let active: Set<Int64> = [today, today - 2]
        XCTAssertEqual(SadhanaStatsCalculator.computeCurrentStreak(activeEpochDays: active, todayEpochDay: today), 1)
    }

    func testNoActivityYieldsZero() {
        XCTAssertEqual(SadhanaStatsCalculator.computeCurrentStreak(activeEpochDays: [], todayEpochDay: 20_000), 0)
    }

    func testManualAndTimedReadingSessionsBothContributeToUnifiedStreak() {
        let zone = TimeZone(identifier: "Asia/Kolkata")!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone

        let todayDate = cal.date(from: DateComponents(year: 2026, month: 9, day: 1, hour: 9, minute: 0))!
        let yesterdayDate = cal.date(byAdding: .day, value: -1, to: todayDate)!
        let todayEpochDay = DateTimeUtils.epochDay(for: todayDate, in: zone)

        let sessions = [
            ReadingSessionData(
                id: 1,
                scriptureId: "todo_manual",
                startTimeMillis: Int64(todayDate.timeIntervalSince1970 * 1000.0),
                durationSeconds: 60
            ),
            ReadingSessionData(
                id: 2,
                scriptureId: "bhagavad_gita",
                startTimeMillis: Int64(yesterdayDate.timeIntervalSince1970 * 1000.0),
                durationSeconds: 120
            )
        ]

        let stats = SadhanaStatsCalculator.aggregateActivity(
            japaSessions: [],
            scriptureReadingTimestamps: [],
            storyTimestamps: [],
            sadhanaDays: [],
            readingSessions: sessions,
            timeZone: zone,
            todayEpochDay: todayEpochDay
        )

        XCTAssertEqual(stats.currentStreak, 2)
        XCTAssertEqual(stats.readingSeconds, 180)
        XCTAssertEqual(stats.activeEpochDays, [todayEpochDay, todayEpochDay - 1])
    }
}
