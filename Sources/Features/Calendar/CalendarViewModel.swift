import Foundation
import Observation

@MainActor
@Observable
public final class CalendarViewModel {
    public var displayedMonth: Date = Date()
    public var selectedDate: Date = Date()
    public var monthEvents: [VaishnavaEventData] = []
    public var allEvents: [VaishnavaEventData] = []
    public var panchang: DrikPanchangaCalculator.DailyPanchangSnapshot? = nil
    public var choghadiyas: [DrikPanchangaCalculator.ChoghadiyaPeriod] = []
    public var brahmaMuhurta: BrahmaMuhurtaWindow? = nil
    public var locationTitle: String = "Vrindavan (Default)"
    public var calendarTimeZone: TimeZone = .current
    public var isSearchingCity: Bool = false
    public var citySearchQuery: String = ""
    public var cityErrorMessage: String? = nil

    private let calculator = DrikPanchangaCalculator()
    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public func load() async {
        allEvents = await container.calendarRepository.getAllEvents()
        refreshLocationMetadata()
        await updateForSelectedDate()
    }

    public func refreshRemote() async {
        await container.calendarSyncRepository.syncCalendarData(forceRefresh: true)
        await container.calendarRepository.refreshCalendarDataFromRemote()
        await load()
    }

    public func changeMonth(by delta: Int) async {
        if let next = Calendar(identifier: .gregorian).date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = next
            selectedDate = next
            await updateForSelectedDate()
        }
    }

    public func selectDate(_ date: Date) async {
        selectedDate = date
        await updateForSelectedDate()
    }

    public func switchCity() async {
        let query = citySearchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        isSearchingCity = true
        cityErrorMessage = nil

        let result = await container.locationService.cityToCoordinates(query)
        switch result {
        case .success(let lat, let lon, let name):
            container.preferencesStore.saveCalendarCoordinates(latitude: lat, longitude: lon)
            container.preferencesStore.calendarLocationTitle = name
            container.preferencesStore.calendarUserTimeZone = TimeZone.current.identifier
            _ = await container.calendarSyncRepository.syncCalendarData(forceRefresh: true, overrideCoordinates: (lat, lon))
            await container.calendarRepository.refreshCalendarDataFromRemote()
            citySearchQuery = ""
            await load()
        case .noMatch:
            cityErrorMessage = "No matching city found for \"\(query)\"."
        case .networkError:
            cityErrorMessage = "Network error resolving city coordinates."
        case .unavailable:
            cityErrorMessage = "Geocoding service temporarily unavailable."
        }
        isSearchingCity = false
    }

    public var eventsForSelectedDate: [VaishnavaEventData] {
        let key = CalendarEventDateResolver.utcDateKeyMillis(for: selectedDate, in: calendarTimeZone)
        return allEvents.filter { $0.dateMillis == key }
    }

    public var paranaForSelectedDate: VaishnavaEventData? {
        CalendarEventDateResolver.earliestCompleteParanaForDate(
            events: allEvents,
            date: selectedDate,
            calendarZone: calendarTimeZone
        )
    }

    public func events(onDay dayDate: Date) -> [VaishnavaEventData] {
        let key = CalendarEventDateResolver.utcDateKeyMillis(for: dayDate, in: calendarTimeZone)
        return allEvents.filter { $0.dateMillis == key }
    }

    private func refreshLocationMetadata() {
        locationTitle = container.preferencesStore.calendarLocationTitle ?? "Vrindavan"
        calendarTimeZone = DateTimeUtils.resolveCalendarTimeZone(container.preferencesStore.calendarUserTimeZone)
    }

    private func updateForSelectedDate() async {
        let coords = container.preferencesStore.getSavedCoordinates() ?? (27.5806, 77.6964)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = calendarTimeZone
        let ymd = cal.dateComponents([.year, .month, .day], from: selectedDate)
        let y = ymd.year ?? 2026
        let m = ymd.month ?? 1
        let d = ymd.day ?? 1

        let snapshot = calculator.calculateDailyPanchang(
            year: y,
            month: m,
            day: d,
            latitude: coords.0,
            longitude: coords.1
        )
        panchang = snapshot
        choghadiyas = calculator.calculateChoghadiya(
            year: y,
            month: m,
            day: d,
            latitude: coords.0,
            longitude: coords.1
        )
        brahmaMuhurta = await container.brahmaMuhurtaUseCase.getWindow(for: selectedDate, in: calendarTimeZone)
    }
}
