import Foundation

public actor ContentHubService {
    public static let baseURL = URL(string: "https://vraja-content-hub.vercel.app/")!
    private let client: APIClient

    public init(client: APIClient) {
        self.client = client
    }

    private func buildURL(pathSegments: [String], queryItems: [URLQueryItem] = []) throws -> URL {
        var components = URLComponents(url: Self.baseURL, resolvingAgainstBaseURL: false)
        let encodedPath = "/" + pathSegments.joined(separator: "/")
        components?.path = encodedPath
        let filteredItems = queryItems.filter { $0.value != nil }
        if !filteredItems.isEmpty {
            components?.queryItems = filteredItems
        }
        guard let url = components?.url else {
            throw APIError.invalidURL
        }
        return url
    }

    public func fetchAllWallpapers(contentType: String? = nil, categoryId: String? = nil) async throws -> [ApiWallpaper] {
        var query: [URLQueryItem] = []
        if let contentType { query.append(URLQueryItem(name: "content_type", value: contentType)) }
        if let categoryId { query.append(URLQueryItem(name: "category_id", value: categoryId)) }
        let url = try buildURL(pathSegments: ["api", "v1", "wallpapers"], queryItems: query)
        return try await client.getJSON(url: url, as: [ApiWallpaper].self)
    }

    public func fetchWallpapersByCategory(_ category: String) async throws -> [ApiWallpaper] {
        let url = try buildURL(
            pathSegments: ["api", "v1", "wallpapers"],
            queryItems: [URLQueryItem(name: "category", value: category)]
        )
        return try await client.getJSON(url: url, as: [ApiWallpaper].self)
    }

    public func fetchWallpaperCategories() async throws -> [ApiWallpaperCategory] {
        let url = try buildURL(pathSegments: ["api", "v1", "wallpaper-categories"])
        return try await client.getJSON(url: url, as: [ApiWallpaperCategory].self)
    }

    public func fetchDatedEventsData(from: String, to: String) async throws -> Data {
        let url = try buildURL(
            pathSegments: ["api", "v1", "events", "dated"],
            queryItems: [
                URLQueryItem(name: "from", value: from),
                URLQueryItem(name: "to", value: to)
            ]
        )
        return try await client.getData(url: url)
    }

    public func fetchDailyVerseData(date: String, locale: String) async throws -> Data {
        let url = try buildURL(
            pathSegments: ["api", "v1", "daily-verse"],
            queryItems: [
                URLQueryItem(name: "date", value: date),
                URLQueryItem(name: "locale", value: locale)
            ]
        )
        return try await client.getData(url: url)
    }

    public func fetchScriptureCatalogueData() async throws -> Data {
        let url = try buildURL(pathSegments: ["api", "v1", "scriptures"])
        return try await client.getData(url: url)
    }

    public func fetchScriptureContentData(scriptureId: String) async throws -> Data {
        let url = try buildURL(pathSegments: ["api", "v1", "scriptures", scriptureId])
        return try await client.getData(url: url)
    }
}
