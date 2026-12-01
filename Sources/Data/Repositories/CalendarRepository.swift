import Foundation

/// Combines bundled JSON events, on-device Drik Panchanga computations, cached gaura.space feeds,
/// and Vraja Content Hub dated events into a single source of truth persisted in SwiftData.
public actor CalendarRepository {

    private let persistence: PersistenceController
    private let jsonDataSource: JsonCalendarDataSource
    private let liveDataSource: LiveCalendarDataSource
    private let hubEventsDataSource: ContentHubEventsDataSource

    public init(
        persistence: PersistenceController,
        jsonDataSource: JsonCalendarDataSource,
        liveDataSource: LiveCalendarDataSource,
        hubEventsDataSource: ContentHubEventsDataSource
    ) {
        self.persistence = persistence
        self.jsonDataSource = jsonDataSource
        self.liveDataSource = liveDataSource
        self.hubEventsDataSource = hubEventsDataSource
    }

    public func getAllEvents() async -> [VaishnavaEventData] {
        (try? await persistence.database.getAllEvents()) ?? []
    }

    public func getEventsForDate(_ date: Date, timeZone: TimeZone = .current) async -> [VaishnavaEventData] {
        let dayKey = CalendarEventDateResolver.utcDateKeyMillis(for: date, in: timeZone)
        let all = await getAllEvents()
        return all.filter { $0.dateMillis == dayKey }
    }

    public func getUpcomingEvents(limit: Int = 10) async -> [VaishnavaEventData] {
        let todayUtcKey = CalendarEventDateResolver.utcDateKeyMillis(for: Date(), in: .current)
        return (try? await persistence.database.getUpcomingEvents(fromMillis: todayUtcKey, limit: limit)) ?? []
    }

    public func getEventById(_ id: Int64) async -> VaishnavaEventData? {
        try? await persistence.database.getEventById(id)
    }

    /// Merges remote Vraja Content Hub events + on-device Panchanga Ekadashi/Parana dates into SwiftData.
    public func refreshCalendarDataFromRemote() async {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"

        let now = Date()
        let fromDate = formatter.string(from: Calendar(identifier: .gregorian).date(byAdding: .day, value: -14, to: now) ?? now)
        let toDate = formatter.string(from: Calendar(identifier: .gregorian).date(byAdding: .day, value: 180, to: now) ?? now)

        async let hubTask = hubEventsDataSource.fetchDatedEvents(from: fromDate, to: toDate)
        async let liveTask = liveDataSource.generateOnDeviceEvents()
        async let jsonTask = jsonDataSource.loadBundledEvents()
        async let cachedDays = liveDataSource.loadCachedRemoteDays()

        let hubEvents = await hubTask
        let liveEvents = await liveTask
        let jsonEvents = await jsonTask
        let remoteDayEvents = await liveDataSource.convertRemoteDaysToEvents(cachedDays)

        // Merge preferring higher-priority authoritative sources while deduplicating by (dateMillis, normalizedName)
        var merged: [String: VaishnavaEventData] = [:]
        var orderedKeys: [String] = []

        func insertIfMissing(_ list: [VaishnavaEventData]) {
            for event in list {
                let normalizedName = event.eventName
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .lowercased()
                let key = "\(event.dateMillis)|\(normalizedName)"
                if merged[key] == nil {
                    merged[key] = event
                    orderedKeys.append(key)
                }
            }
        }

        insertIfMissing(hubEvents)
        insertIfMissing(remoteDayEvents)
        insertIfMissing(liveEvents)
        insertIfMissing(jsonEvents)

        let combined = orderedKeys.compactMap { merged[$0] }
            .sorted { $0.dateMillis < $1.dateMillis }

        guard !combined.isEmpty else { return }
        try? await persistence.database.replaceAllEvents(combined)
    }
}
