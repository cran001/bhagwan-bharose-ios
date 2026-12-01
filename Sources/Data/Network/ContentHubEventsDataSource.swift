import Foundation

/// Fetches curated dated Vaishnava events from Vraja Content Hub (`/api/v1/events/dated`)
/// and converts them into `VaishnavaEventData`.
public actor ContentHubEventsDataSource {

    private let contentHubService: ContentHubService
    private let preferencesStore: UserPreferencesStore

    public init(contentHubService: ContentHubService, preferencesStore: UserPreferencesStore) {
        self.contentHubService = contentHubService
        self.preferencesStore = preferencesStore
    }

    public func fetchDatedEvents(from fromDate: String, to toDate: String) async -> [VaishnavaEventData] {
        do {
            let data = try await contentHubService.fetchDatedEventsData(from: fromDate, to: toDate)
            let records = try parseEventRecords(from: data)
            let tzId = await MainActor.run { preferencesStore.calendarUserTimeZone }
            let zone = tzId.flatMap { TimeZone(identifier: $0) } ?? TimeZone(identifier: "UTC")!

            return records.enumerated().compactMap { index, record in
                mapRecord(record, fallbackIndex: index, timeZone: zone)
            }
        } catch {
            return []
        }
    }

    private func parseEventRecords(from data: Data) throws -> [HubEventPayload] {
        let decoder = JSONDecoder()
        if let direct = try? decoder.decode([HubEventPayload].self, from: data) {
            return direct
        }
        if let wrapped = try? decoder.decode(HubEventsWrapper.self, from: data) {
            return wrapped.events ?? wrapped.data ?? []
        }
        return []
    }

    private func mapRecord(
        _ record: HubEventPayload,
        fallbackIndex: Int,
        timeZone: TimeZone
    ) -> VaishnavaEventData? {
        guard let dateStr = record.eventDate ?? record.date, !dateStr.isEmpty else { return nil }
        let dayPrefix = String(dateStr.prefix(10))

        let dayFormatter = DateFormatter()
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.calendar = Calendar(identifier: .gregorian)
        dayFormatter.timeZone = TimeZone(identifier: "UTC")
        dayFormatter.dateFormat = "yyyy-MM-dd"

        guard let date = dayFormatter.date(from: dayPrefix) else { return nil }
        let dateMillis = Int64(date.timeIntervalSince1970 * 1000)

        let dateTimeFormatter = DateFormatter()
        dateTimeFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateTimeFormatter.calendar = Calendar(identifier: .gregorian)
        dateTimeFormatter.timeZone = timeZone
        dateTimeFormatter.dateFormat = "yyyy-MM-dd HH:mm"

        let paranaDatePrefix = record.paranaDate.map { String($0.prefix(10)) } ?? dayPrefix
        let paranaStartMillis = record.paranaStartTime.flatMap {
            dateTimeFormatter.date(from: "\(paranaDatePrefix) \($0)")
        }.map { Int64($0.timeIntervalSince1970 * 1000) }

        let paranaEndMillis = record.paranaEndTime.flatMap {
            dateTimeFormatter.date(from: "\(paranaDatePrefix) \($0)")
        }.map { Int64($0.timeIntervalSince1970 * 1000) }

        let title = record.title ?? record.eventName ?? "Vaishnava Event"
        let stableId: Int64
        if let explicitId = record.numericId {
            stableId = explicitId
        } else {
            stableId = Int64(200_000 + fallbackIndex + abs("\(dayPrefix)|\(title)".hashValue % 50_000))
        }

        return VaishnavaEventData(
            id: stableId,
            dateMillis: dateMillis,
            eventName: title,
            eventType: record.eventType ?? "Festival",
            description: record.description ?? "",
            fastingGuidelines: record.fastingGuidelines,
            paranaStartTimeMillis: paranaStartMillis,
            paranaEndTimeMillis: paranaEndMillis,
            detailsUrl: record.detailsUrl,
            timeSlot: record.timeSlot,
            isMajorEvent: record.isMajorEvent ?? true
        )
    }
}

private struct HubEventsWrapper: Decodable {
    let events: [HubEventPayload]?
    let data: [HubEventPayload]?
}

private struct HubEventPayload: Decodable {
    let numericId: Int64?
    let title: String?
    let eventName: String?
    let eventType: String?
    let date: String?
    let eventDate: String?
    let description: String?
    let fastingGuidelines: String?
    let paranaDate: String?
    let paranaStartTime: String?
    let paranaEndTime: String?
    let detailsUrl: String?
    let timeSlot: String?
    let isMajorEvent: Bool?

    enum CodingKeys: String, CodingKey {
        case numericId
        case title
        case eventName = "event_name"
        case eventType = "event_type"
        case date
        case eventDate = "event_date"
        case description
        case fastingGuidelines = "fasting_guidelines"
        case paranaDate = "parana_date"
        case paranaStartTime = "parana_start_time"
        case paranaEndTime = "parana_end_time"
        case detailsUrl = "details_url"
        case timeSlot = "time_slot"
        case isMajorEvent = "is_major_event"
    }
}
