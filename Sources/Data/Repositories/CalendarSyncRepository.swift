import Foundation

/// Synchronizes Vaishnava calendar location, remote gaura.space feeds, and shared widget coordinates.
public actor CalendarSyncRepository {

    private let preferencesStore: UserPreferencesStore
    private let ipAPIService: IpAPIService
    private let calendarAPIService: CalendarAPIService
    private let locationService: LocationService

    public init(
        preferencesStore: UserPreferencesStore,
        ipAPIService: IpAPIService,
        calendarAPIService: CalendarAPIService,
        locationService: LocationService
    ) {
        self.preferencesStore = preferencesStore
        self.ipAPIService = ipAPIService
        self.calendarAPIService = calendarAPIService
        self.locationService = locationService
    }

    @discardableResult
    public func syncCalendarData(
        forceRefresh: Bool = false,
        overrideCoordinates: (Double, Double)? = nil
    ) async -> Bool {
        let todayEpoch = DateTimeUtils.epochDay(for: Date(), in: .current)
        let lastSync = Self.readLastSyncEpochDay()

        if !forceRefresh && overrideCoordinates == nil && lastSync == todayEpoch {
            if Self.hasCachedCalendarJson() {
                return true
            }
        }

        // 1. Resolve coordinates (explicit override -> CoreLocation -> saved -> IP geolocation -> Vrindavan fallback)
        var latitude: Double?
        var longitude: Double?
        var resolvedTimeZone: String?

        if let overrideCoordinates {
            latitude = overrideCoordinates.0
            longitude = overrideCoordinates.1
        } else {
            let consentEnabled = await MainActor.run { preferencesStore.locationConsentEnabled }
            if consentEnabled {
                if let fix = await locationService.getCurrentLocation() {
                    latitude = fix.latitude
                    longitude = fix.longitude
                }
            }
            if latitude == nil || longitude == nil {
                if let saved = await MainActor.run(body: { preferencesStore.getSavedCoordinates() }) {
                    latitude = saved.latitude
                    longitude = saved.longitude
                }
            }
            if latitude == nil || longitude == nil {
                if let ip = try? await ipAPIService.getIpLocation() {
                    latitude = ip.latitude
                    longitude = ip.longitude
                    resolvedTimeZone = ip.timezone
                }
            }
        }

        let finalLat = latitude ?? 27.5806
        let finalLon = longitude ?? 77.6964
        let finalTz = resolvedTimeZone ?? TimeZone.current.identifier
        let cityLabel = await locationService.coordinatesToCity(latitude: finalLat, longitude: finalLon)

        await MainActor.run {
            preferencesStore.saveCalendarCoordinates(latitude: finalLat, longitude: finalLon)
            preferencesStore.calendarUserTimeZone = finalTz
            if let cityLabel, !cityLabel.isEmpty {
                preferencesStore.calendarLocationTitle = cityLabel
            }
        }

        // 2. Fetch nearest gaura.space zone/location feed if reachable
        do {
            let zones = try await calendarAPIService.fetchZones()
            guard let zone = zones.first else {
                Self.writeLastSyncEpochDay(todayEpoch)
                return false
            }

            let locations = try await calendarAPIService.fetchLocations(zoneId: zone.dir)
            if let nearest = Self.findNearestLocation(targetLat: finalLat, targetLon: finalLon, in: locations) {
                let days = try await calendarAPIService.fetchCalendarDays(zoneId: zone.dir, locationFileName: nearest.file)
                if let encoded = try? JSONEncoder().encode(days),
                   let jsonStr = String(data: encoded, encoding: .utf8) {
                    Self.writeCachedCalendarJson(jsonStr)
                    await MainActor.run {
                        if preferencesStore.calendarLocationTitle?.isEmpty ?? true {
                            preferencesStore.calendarLocationTitle = nearest.title
                        }
                        if !nearest.timezone.isEmpty {
                            preferencesStore.calendarUserTimeZone = nearest.timezone
                        }
                    }
                }
            }
            Self.writeLastSyncEpochDay(todayEpoch)
            return true
        } catch {
            return false
        }
    }

    private static func readLastSyncEpochDay() -> Int64 {
        let defaults = UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier) ?? .standard
        return Int64(defaults.integer(forKey: UserPreferencesKeys.calendarLastSyncEpochDay))
    }

    private static func writeLastSyncEpochDay(_ epochDay: Int64) {
        let defaults = UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier) ?? .standard
        defaults.set(Int(epochDay), forKey: UserPreferencesKeys.calendarLastSyncEpochDay)
    }

    private static func hasCachedCalendarJson() -> Bool {
        let defaults = UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier) ?? .standard
        return defaults.string(forKey: UserPreferencesKeys.calendarCacheJson) != nil
    }

    private static func writeCachedCalendarJson(_ json: String) {
        let defaults = UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier) ?? .standard
        defaults.set(json, forKey: UserPreferencesKeys.calendarCacheJson)
    }

    private static func findNearestLocation(
        targetLat: Double,
        targetLon: Double,
        in locations: [CalendarLocation]
    ) -> CalendarLocation? {
        var best: CalendarLocation?
        var bestDist = Double.greatestFiniteMagnitude

        for loc in locations {
            let parts = loc.coordinates.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count >= 2, let lat = Double(parts[0]), let lon = Double(parts[1]) else { continue }
            let dLat = lat - targetLat
            let dLon = lon - targetLon
            let dist = dLat * dLat + dLon * dLon
            if dist < bestDist {
                bestDist = dist
                best = loc
            }
        }
        return best ?? locations.first
    }
}
