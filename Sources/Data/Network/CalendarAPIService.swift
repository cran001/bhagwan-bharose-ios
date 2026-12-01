import Foundation

public actor CalendarAPIService {
    public static let baseURL = URL(string: "https://vaisnava-calendar-data-collection.gaura.space/")!
    private let client: APIClient

    public init(client: APIClient) {
        self.client = client
    }

    public func fetchZones() async throws -> [CalendarZone] {
        let url = Self.baseURL.appendingPathComponent("zones.json")
        return try await client.getJSON(url: url, as: [CalendarZone].self)
    }

    public func fetchLocations(zoneId: String) async throws -> [CalendarLocation] {
        let url = Self.baseURL
            .appendingPathComponent(zoneId)
            .appendingPathComponent("locations.json")
        return try await client.getJSON(url: url, as: [CalendarLocation].self)
    }

    public func fetchCalendarDays(zoneId: String, locationFileName: String) async throws -> [LiveCalendarDay] {
        let url = Self.baseURL
            .appendingPathComponent(zoneId)
            .appendingPathComponent("\(locationFileName).json")
        return try await client.getJSON(url: url, as: [LiveCalendarDay].self)
    }
}
