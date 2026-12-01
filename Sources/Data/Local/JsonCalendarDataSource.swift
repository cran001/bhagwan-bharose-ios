import Foundation

/// Reads static Vaishnava calendar events from bundled JSON assets as offline baseline data.
public actor JsonCalendarDataSource {

    private let preferencesStore: UserPreferencesStore

    public init(preferencesStore: UserPreferencesStore) {
        self.preferencesStore = preferencesStore
    }

    public func loadBundledEvents() async -> [VaishnavaEventData] {
        let timeZoneId = await MainActor.run {
            preferencesStore.calendarUserTimeZone
        }
        let zone = timeZoneId.flatMap { TimeZone(identifier: $0) } ?? TimeZone(identifier: "UTC")!

        let filename = BundleAssetLoader.resolveURL(named: "calendar_events_updated.json") != nil
            ? "calendar_events_updated.json"
            : "calendar_events.json"

        guard let raw = try? BundleAssetLoader.decodeJSON([JsonVaishnavaEvent].self, named: filename) else {
            return []
        }
        return Self.mapEvents(raw, timeZone: zone)
    }

    public static func mapEvents(_ raw: [JsonVaishnavaEvent], timeZone: TimeZone) -> [VaishnavaEventData] {
        let dayFormatter = DateFormatter()
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.calendar = Calendar(identifier: .gregorian)
        dayFormatter.timeZone = TimeZone(identifier: "UTC")
        dayFormatter.dateFormat = "yyyy-MM-dd"

        let dateTimeFormatter = DateFormatter()
        dateTimeFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateTimeFormatter.calendar = Calendar(identifier: .gregorian)
        dateTimeFormatter.timeZone = timeZone
        dateTimeFormatter.dateFormat = "yyyy-MM-dd HH:mm"

        return raw.enumerated().compactMap { index, item in
            guard let utcDate = dayFormatter.date(from: item.date) else { return nil }
            let dateMillis = Int64(utcDate.timeIntervalSince1970 * 1000)

            var paranaStartMillis: Int64?
            var paranaEndMillis: Int64?

            let baseParanaDateStr = (item.paranaDate?.isEmpty == false ? item.paranaDate : nil) ?? item.date
            if let startStr = item.paranaStartTime, !startStr.isEmpty,
               let startDate = dateTimeFormatter.date(from: "\(baseParanaDateStr) \(startStr)") {
                paranaStartMillis = Int64(startDate.timeIntervalSince1970 * 1000)
            }
            if let endStr = item.paranaEndTime, !endStr.isEmpty,
               let endDate = dateTimeFormatter.date(from: "\(baseParanaDateStr) \(endStr)") {
                paranaEndMillis = Int64(endDate.timeIntervalSince1970 * 1000)
            }

            return VaishnavaEventData(
                id: Int64(index + 1),
                dateMillis: dateMillis,
                eventName: item.eventName,
                eventType: item.eventType,
                description: item.description,
                fastingGuidelines: item.fastingGuidelines,
                paranaStartTimeMillis: paranaStartMillis,
                paranaEndTimeMillis: paranaEndMillis,
                detailsUrl: item.detailsUrl,
                timeSlot: item.timeSlot,
                isMajorEvent: item.isMajorEvent
            )
        }
    }
}
