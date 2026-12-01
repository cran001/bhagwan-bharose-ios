import Foundation

/// Computes on-device Vaishnava Panchang events (Ekadashi, Parana, Amavasya/Purnima highlights)
/// and maintains cached live calendar days in shared App Group UserDefaults.
public actor LiveCalendarDataSource {

    private let preferencesStore: UserPreferencesStore
    private let calculator = DrikPanchangaCalculator()

    public init(preferencesStore: UserPreferencesStore) {
        self.preferencesStore = preferencesStore
    }

    /// Generates computed Ekadashi and Parana events across +/- 6 months from today for the active location.
    public func generateOnDeviceEvents(location overrideLocation: Location? = nil) async -> [VaishnavaEventData] {
        let location = await resolveEffectiveLocation(overrideLocation: overrideLocation)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: location.timezone) ?? .current

        let now = Date()
        var events: [VaishnavaEventData] = []
        var nextId: Int64 = 10_000

        for monthOffset in -2...9 {
            guard let targetDate = calendar.date(byAdding: .month, value: monthOffset, to: now) else { continue }
            let comps = calendar.dateComponents([.year, .month], from: targetDate)
            guard let year = comps.year, let month = comps.month else { continue }

            let monthEvents = calculator.calculateMonth(year: year, month: month, location: location)
            for event in monthEvents {
                var assigned = event
                if assigned.id <= 0 {
                    assigned.id = nextId
                    nextId += 1
                }
                events.append(assigned)
            }
        }
        return events.sorted { $0.dateMillis < $1.dateMillis }
    }

    /// Loads cached remote `LiveCalendarDay` records stored in shared UserDefaults, if any.
    public func loadCachedRemoteDays() -> [LiveCalendarDay] {
        let defaults = UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier) ?? .standard
        guard let jsonString = defaults.string(forKey: UserPreferencesKeys.calendarCacheJson),
              let data = jsonString.data(using: .utf8) else {
            return []
        }
        return (try? JSONDecoder().decode([LiveCalendarDay].self, from: data)) ?? []
    }

    public func convertRemoteDaysToEvents(_ days: [LiveCalendarDay]) -> [VaishnavaEventData] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"

        var result: [VaishnavaEventData] = []
        var nextId: Int64 = 50_000

        for day in days {
            guard let date = formatter.date(from: day.date) else { continue }
            let millis = Int64(date.timeIntervalSince1970 * 1000)

            for item in day.events {
                let lower = item.title.lowercased()
                let eventType: String
                if lower.contains("ekadasi") || lower.contains("ekadashi") || lower.contains("fasting") {
                    eventType = "Ekadashi"
                } else if lower.contains("parana") || lower.contains("break fast") {
                    eventType = "Parana"
                } else if lower.contains("appearance") {
                    eventType = "Appearance"
                } else if lower.contains("disappearance") {
                    eventType = "Disappearance"
                } else {
                    eventType = "Festival"
                }

                result.append(VaishnavaEventData(
                    id: nextId,
                    dateMillis: millis,
                    eventName: item.title,
                    eventType: eventType,
                    description: "\(item.title)\(day.tithi.isEmpty ? "" : " — Tithi: \(day.tithi)")",
                    fastingGuidelines: eventType == "Ekadashi" ? "Observe Ekadashi fasting from grains and beans." : nil,
                    paranaStartTimeMillis: nil,
                    paranaEndTimeMillis: nil,
                    detailsUrl: item.link ?? day.link,
                    timeSlot: nil,
                    isMajorEvent: eventType == "Ekadashi" || eventType == "Festival"
                ))
                nextId += 1
            }
        }
        return result
    }

    private func resolveEffectiveLocation(overrideLocation: Location?) async -> Location {
        if let overrideLocation { return overrideLocation }
        let (coords, tzId) = await MainActor.run {
            (preferencesStore.getSavedCoordinates(), preferencesStore.calendarUserTimeZone)
        }
        let timezone = tzId ?? TimeZone.current.identifier
        if let coords {
            return Location(latitude: coords.latitude, longitude: coords.longitude, timezone: timezone)
        }
        // Fallback: Vrindavan, India
        return Location(latitude: 27.5806, longitude: 77.6964, timezone: "Asia/Kolkata")
    }
}
