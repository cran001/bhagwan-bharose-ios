import Foundation

public struct SadhanaStats: Sendable, Equatable {
    public let currentStreak: Int
    public let totalJapaRounds: Int
    public let storiesRead: Int
    public let readingSeconds: Int64
    public let activeEpochDays: Set<Int64>

    public init(
        currentStreak: Int = 0,
        totalJapaRounds: Int = 0,
        storiesRead: Int = 0,
        readingSeconds: Int64 = 0,
        activeEpochDays: Set<Int64> = []
    ) {
        self.currentStreak = currentStreak
        self.totalJapaRounds = totalJapaRounds
        self.storiesRead = storiesRead
        self.readingSeconds = readingSeconds
        self.activeEpochDays = activeEpochDays
    }

    public var readingHours: Double {
        Double(readingSeconds) / 3600.0
    }
}

public enum SadhanaStatsCalculator {
    public static func aggregateActivity(
        japaSessions: [JapaSessionData],
        scriptureReadingTimestamps: [Int64],
        storyTimestamps: [Int64],
        sadhanaDays: [Int64],
        readingSessions: [ReadingSessionData],
        timeZone: TimeZone,
        todayEpochDay: Int64,
        storiesReadCount: Int = 0
    ) -> SadhanaStats {
        let completeReadingSessions = readingSessions.filter { $0.durationSeconds > 0 }
        var activeDays = Set<Int64>()

        for session in japaSessions {
            let date = Date(timeIntervalSince1970: Double(session.timestamp) / 1000.0)
            activeDays.insert(DateTimeUtils.epochDay(for: date, in: timeZone))
        }
        for ts in scriptureReadingTimestamps {
            let date = Date(timeIntervalSince1970: Double(ts) / 1000.0)
            activeDays.insert(DateTimeUtils.epochDay(for: date, in: timeZone))
        }
        for session in completeReadingSessions {
            let date = Date(timeIntervalSince1970: Double(session.startTimeMillis) / 1000.0)
            activeDays.insert(DateTimeUtils.epochDay(for: date, in: timeZone))
        }
        for ts in storyTimestamps {
            let date = Date(timeIntervalSince1970: Double(ts) / 1000.0)
            activeDays.insert(DateTimeUtils.epochDay(for: date, in: timeZone))
        }
        for day in sadhanaDays {
            activeDays.insert(day)
        }

        let totalJapa = japaSessions.reduce(0) { $0 + $1.rounds }
        let totalReadingSeconds = completeReadingSessions.reduce(Int64(0)) { $0 + $1.durationSeconds }

        return SadhanaStats(
            currentStreak: computeCurrentStreak(activeEpochDays: activeDays, todayEpochDay: todayEpochDay),
            totalJapaRounds: totalJapa,
            storiesRead: storiesReadCount,
            readingSeconds: totalReadingSeconds,
            activeEpochDays: activeDays
        )
    }

    public static func computeCurrentStreak(activeEpochDays: Set<Int64>, todayEpochDay: Int64) -> Int {
        var day = todayEpochDay
        if !activeEpochDays.contains(day) {
            day -= 1
        }
        var streak = 0
        while activeEpochDays.contains(day) {
            streak += 1
            day -= 1
        }
        return streak
    }
}
