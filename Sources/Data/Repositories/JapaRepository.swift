import Foundation

/// Persists Japa chanting sessions locally in SwiftData and triggers cloud synchronization.
public actor JapaRepository {

    private let persistence: PersistenceController
    private let cloudSync: JapaCloudSyncRepository

    public init(persistence: PersistenceController, cloudSync: JapaCloudSyncRepository) {
        self.persistence = persistence
        self.cloudSync = cloudSync
    }

    public func getAllSessions() async -> [JapaSessionData] {
        (try? await persistence.database.getAllJapaSessions()) ?? []
    }

    public func getTodayRoundsCount() async -> Int {
        let startMillis = DateTimeUtils.todayStartMillis(in: .current)
        let todaySessions = (try? await persistence.database.getJapaSessionsSince(startMillis)) ?? []
        return todaySessions.reduce(0) { $0 + $1.rounds }
    }

    public func getTotalRoundsCount() async -> Int {
        let all = await getAllSessions()
        return all.reduce(0) { $0 + $1.rounds }
    }

    @discardableResult
    public func logSession(
        rounds: Int,
        beadsRemaining: Int = 0,
        durationMillis: Int64 = 0,
        mood: String? = nil
    ) async -> JapaSessionData? {
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
        let totalBeads = max(0, rounds * 108 + beadsRemaining)
        let dto = JapaSessionData(
            id: 0,
            rounds: rounds,
            beadsRemaining: beadsRemaining,
            totalBeadsChanted: totalBeads,
            timestamp: nowMillis,
            durationMillis: durationMillis,
            mood: mood
        )
        guard let saved = try? await persistence.database.insertJapaSession(dto) else {
            return nil
        }
        await cloudSync.pushSession(saved)
        return saved
    }
}
