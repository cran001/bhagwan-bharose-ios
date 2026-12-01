import Foundation

/// Aggregates real Japa, Scripture reading, Purana story, and Sadhana completion activity
/// into `SadhanaStats` and keeps Ekadashi streak grace synchronized with `UserPreferencesStore`.
public actor SadhanaStatsUseCase {

    private let persistence: PersistenceController
    private let preferencesStore: UserPreferencesStore

    public init(persistence: PersistenceController, preferencesStore: UserPreferencesStore) {
        self.persistence = persistence
        self.preferencesStore = preferencesStore
    }

    public func computeStats(now: Date = Date(), timeZone: TimeZone = .current) async -> SadhanaStats {
        let japaSessions = (try? await persistence.database.getAllJapaSessions()) ?? []
        let readingSessions = (try? await persistence.database.getAllReadingSessions()) ?? []
        let stories = (try? await persistence.database.getAllPuranaStories()) ?? []
        let tasks = (try? await persistence.database.getAllSadhanaTasks()) ?? []
        let completedDateStrings = (try? await persistence.database.getAllCompletedDateStrings(tasks: tasks)) ?? []
        let gitaReadCount = ((try? await persistence.database.getAllGitaVerses()) ?? []).filter(\.isRead).count
        let scriptureReadCount = (try? await persistence.database.getReadVerseCount()) ?? 0

        var scriptureTimestamps: [Int64] = []
        if let gitaSample = try? await persistence.database.getVersesForScripture("bhagavad_gita") {
            scriptureTimestamps.append(contentsOf: gitaSample.compactMap(\.lastReadAt))
        }
        if let sbSample = try? await persistence.database.getVersesForScripture("srimad_bhagavatam") {
            scriptureTimestamps.append(contentsOf: sbSample.compactMap(\.lastReadAt))
        }

        let storyTimestamps = stories.compactMap(\.lastReadAt)
        let storiesReadCount = stories.filter(\.isRead).count

        let dayFormatter = DateFormatter()
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.calendar = Calendar(identifier: .gregorian)
        dayFormatter.timeZone = timeZone
        dayFormatter.dateFormat = "yyyy-MM-dd"

        let sadhanaEpochDays: [Int64] = completedDateStrings.compactMap { dateStr in
            guard let parsed = dayFormatter.date(from: dateStr) else { return nil }
            return DateTimeUtils.epochDay(for: parsed, in: timeZone)
        }

        let todayEpochDay = DateTimeUtils.epochDay(for: now, in: timeZone)
        let stats = SadhanaStatsCalculator.aggregateActivity(
            japaSessions: japaSessions,
            scriptureReadingTimestamps: scriptureTimestamps,
            storyTimestamps: storyTimestamps,
            sadhanaDays: sadhanaEpochDays,
            readingSessions: readingSessions,
            timeZone: timeZone,
            todayEpochDay: todayEpochDay,
            storiesReadCount: storiesReadCount + gitaReadCount + (scriptureReadCount > 0 ? 0 : 0)
        )

        let todayStr = dayFormatter.string(from: now)
        await MainActor.run {
            let storedGrace = preferencesStore.ekadashiGraceRemaining
            preferencesStore.updateStreakData(
                days: stats.currentStreak,
                lastDate: stats.currentStreak > 0 ? todayStr : preferencesStore.lastStreakDate,
                graceRemaining: storedGrace
            )
        }

        return stats
    }
}
