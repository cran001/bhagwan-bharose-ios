import Foundation
import UIKit

/// Lightweight App Group data reader used by WidgetKit timelines without pulling Firebase or SwiftData into the extension.
public enum WidgetSharedStore {

    public struct WidgetSnapshotData: Sendable {
        public let date: Date
        public let locationTitle: String
        public let timeZone: TimeZone
        public let panchang: DrikPanchangaCalculator.DailyPanchangSnapshot
        public let currentChoghadiya: DrikPanchangaCalculator.ChoghadiyaPeriod?
        public let quoteText: String
        public let quoteSource: String
        public let showQuoteOnLockScreen: Bool
        public let darshanWallpaperTitle: String?
        public let darshanImageData: Data?
        public let upcomingEkadashiTitle: String?

        public init(
            date: Date,
            locationTitle: String,
            timeZone: TimeZone,
            panchang: DrikPanchangaCalculator.DailyPanchangSnapshot,
            currentChoghadiya: DrikPanchangaCalculator.ChoghadiyaPeriod?,
            quoteText: String,
            quoteSource: String,
            showQuoteOnLockScreen: Bool,
            darshanWallpaperTitle: String?,
            darshanImageData: Data?,
            upcomingEkadashiTitle: String?
        ) {
            self.date = date
            self.locationTitle = locationTitle
            self.timeZone = timeZone
            self.panchang = panchang
            self.currentChoghadiya = currentChoghadiya
            self.quoteText = quoteText
            self.quoteSource = quoteSource
            self.showQuoteOnLockScreen = showQuoteOnLockScreen
            self.darshanWallpaperTitle = darshanWallpaperTitle
            self.darshanImageData = darshanImageData
            self.upcomingEkadashiTitle = upcomingEkadashiTitle
        }
    }

    public static func loadSnapshot(for date: Date = Date()) -> WidgetSnapshotData {
        let defaults = UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier) ?? .standard

        let hasCoords = defaults.bool(forKey: UserPreferencesKeys.hasSavedCoordinates)
        let lat = hasCoords ? defaults.double(forKey: UserPreferencesKeys.calendarUserLatitude) : 27.5806
        let lon = hasCoords ? defaults.double(forKey: UserPreferencesKeys.calendarUserLongitude) : 77.6964
        let locationTitle = defaults.string(forKey: UserPreferencesKeys.calendarUserLocationTitle) ?? "Vrindavan"
        let tz = DateTimeUtils.resolveCalendarTimeZone(defaults.string(forKey: UserPreferencesKeys.calendarUserTimeZone))

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let ymd = cal.dateComponents([.year, .month, .day], from: date)
        let year = ymd.year ?? 2026
        let month = ymd.month ?? 1
        let day = ymd.day ?? 1

        let calculator = DrikPanchangaCalculator()
        let panchang = calculator.calculateDailyPanchang(
            year: year,
            month: month,
            day: day,
            latitude: lat,
            longitude: lon
        )
        let nowMillis = Int64(date.timeIntervalSince1970 * 1000)
        let currentChog = calculator.currentChoghadiya(
            year: year,
            month: month,
            day: day,
            latitude: lat,
            longitude: lon,
            nowMillis: nowMillis
        )

        // Check month Ekadashi / Vaishnava events computed on-device
        let location = Location(latitude: lat, longitude: lon, timezone: tz.identifier)
        let monthEvents = calculator.calculateMonth(year: year, month: month, location: location)
        let todayUtcKey = CalendarEventDateResolver.utcDateKeyMillis(for: date, in: tz)
        let todayOrNextEvent = monthEvents.first { $0.dateMillis >= todayUtcKey }

        let quoteText = defaults.string(forKey: UserPreferencesKeys.quoteWidgetText)
            ?? "Fix your mind upon Me, be devoted to Me, sacrifice for Me and bow down to Me."
        let quoteSource = defaults.string(forKey: UserPreferencesKeys.quoteWidgetSource)
            ?? "Bhagavad Gita 9.34"
        let showQuote = defaults.object(forKey: UserPreferencesKeys.showQuoteOnLockScreen) as? Bool ?? true

        let wallpaperTitle = defaults.string(forKey: UserPreferencesKeys.widgetDarshanWallpaperTitle)
        var imageData: Data? = nil
        if let localFilename = defaults.string(forKey: UserPreferencesKeys.widgetDarshanLocalFilename),
           let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: UserPreferencesKeys.appGroupIdentifier) {
            let fileURL = groupURL.appendingPathComponent(localFilename)
            imageData = try? Data(contentsOf: fileURL)
        }

        return WidgetSnapshotData(
            date: date,
            locationTitle: locationTitle,
            timeZone: tz,
            panchang: panchang,
            currentChoghadiya: currentChog,
            quoteText: quoteText,
            quoteSource: quoteSource,
            showQuoteOnLockScreen: showQuote,
            darshanWallpaperTitle: wallpaperTitle,
            darshanImageData: imageData,
            upcomingEkadashiTitle: todayOrNextEvent?.eventName
        )
    }
}
