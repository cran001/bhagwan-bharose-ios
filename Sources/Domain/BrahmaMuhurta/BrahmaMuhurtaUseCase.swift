import Foundation

public struct BrahmaMuhurtaWindow: Sendable, Equatable {
    public let startHour: Int
    public let startMinute: Int
    public let endHour: Int
    public let endMinute: Int

    public init(startHour: Int, startMinute: Int, endHour: Int, endMinute: Int) {
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
    }

    public func contains(hour: Int, minute: Int) -> Bool {
        let totalMinutes = hour * 60 + minute
        let startTotal = startHour * 60 + startMinute
        let endTotal = endHour * 60 + endMinute
        if startTotal <= endTotal {
            return totalMinutes >= startTotal && totalMinutes < endTotal
        } else {
            return totalMinutes >= startTotal || totalMinutes < endTotal
        }
    }
}

public protocol SunriseProviding: Sendable {
    func getSunriseHourMinute(year: Int, month: Int, day: Int) async -> (hour: Int, minute: Int)?
}

@MainActor
public final class DeviceLocationSunriseProvider: SunriseProviding {
    private let locationService: LocationService
    private let preferencesStore: UserPreferencesStore
    private let calculator = DrikPanchangaCalculator()

    public init(locationService: LocationService, preferencesStore: UserPreferencesStore) {
        self.locationService = locationService
        self.preferencesStore = preferencesStore
    }

    public func getSunriseHourMinute(year: Int, month: Int, day: Int) async -> (hour: Int, minute: Int)? {
        let coords: (Double, Double)
        if let saved = preferencesStore.getSavedCoordinates() {
            coords = saved
        } else if let fix = await locationService.getCurrentLocation() {
            coords = (fix.latitude, fix.longitude)
        } else {
            return nil
        }

        let snapshot = calculator.calculateDailyPanchang(
            year: year,
            month: month,
            day: day,
            latitude: coords.0,
            longitude: coords.1
        )
        let date = Date(timeIntervalSince1970: Double(snapshot.sunriseMillis) / 1000.0)
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        guard let h = comps.hour, let m = comps.minute else { return nil }
        return (h, m)
    }
}

public actor BrahmaMuhurtaUseCase {
    private let sunriseProvider: SunriseProviding
    private var cachedDateKey: String?
    private var cachedWindow: BrahmaMuhurtaWindow?

    public init(sunriseProvider: SunriseProviding) {
        self.sunriseProvider = sunriseProvider
    }

    public init(locationService: LocationService, preferencesStore: UserPreferencesStore) {
        self.sunriseProvider = DeviceLocationSunriseProvider(
            locationService: locationService,
            preferencesStore: preferencesStore
        )
    }

    public func getWindow(for date: Date = Date(), in timeZone: TimeZone = .current) async -> BrahmaMuhurtaWindow? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 2026
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        let key = String(format: "%04d-%02d-%02d", y, m, d)

        if cachedDateKey == key {
            return cachedWindow
        }

        guard let sunrise = await sunriseProvider.getSunriseHourMinute(year: y, month: m, day: d) else {
            return nil
        }
        let window = Self.windowForSunrise(hour: sunrise.hour, minute: sunrise.minute)
        cachedDateKey = key
        cachedWindow = window
        return window
    }

    public static func windowForSunrise(hour: Int, minute: Int) -> BrahmaMuhurtaWindow {
        let total = hour * 60 + minute
        let startTotal = (total - 96 + 1440) % 1440
        let endTotal = (total - 48 + 1440) % 1440
        return BrahmaMuhurtaWindow(
            startHour: startTotal / 60,
            startMinute: startTotal % 60,
            endHour: endTotal / 60,
            endMinute: endTotal % 60
        )
    }
}
