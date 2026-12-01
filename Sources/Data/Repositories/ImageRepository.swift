import Foundation

/// Manages Vraja Gallery wallpapers from SwiftData + live Vraja Content Hub sync.
public actor ImageRepository {

    private let persistence: PersistenceController
    private let contentHubService: ContentHubService
    private var cachedCategories: [WallpaperCategory] = []

    public init(persistence: PersistenceController, contentHubService: ContentHubService) {
        self.persistence = persistence
        self.contentHubService = contentHubService
    }

    public func getAllImages() async -> [ImageResourceData] {
        (try? await persistence.database.getAllImages()) ?? []
    }

    public func getImageById(_ id: String) async -> ImageResourceData? {
        try? await persistence.database.getImageById(id)
    }

    public func getCategories() async -> [WallpaperCategory] {
        if !cachedCategories.isEmpty {
            return cachedCategories
        }
        let local = WallpaperCategorySupport.buildWallpaperCategories(from: await getAllImages())
        return local
    }

    public func toggleFavorite(id: String, currentIsFavorite: Bool) async -> Bool {
        let next = !currentIsFavorite
        try? await persistence.database.setImageFavorite(id: id, isFavorite: next)
        return next
    }

    public func markViewed(id: String) async {
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
        try? await persistence.database.markImageViewed(id: id, viewedMillis: nowMillis)
    }

    /// Syncs remote wallpapers & category tree from Vraja Content Hub into SwiftData.
    @discardableResult
    public func syncFromContentHub() async -> Bool {
        do {
            async let wallpapersTask = contentHubService.fetchAllWallpapers()
            async let categoriesTask = contentHubService.fetchWallpaperCategories()

            let apiWallpapers = try await wallpapersTask
            let apiCategories = (try? await categoriesTask) ?? []

            let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
            let dtos = apiWallpapers
                .filter { $0.isActive != false && !($0.originalUrl?.isEmpty ?? true) }
                .map { $0.toImageResource(nowMillis: nowMillis) }

            if !dtos.isEmpty {
                try await persistence.database.upsertImages(dtos, preserveFavorites: true)
            }

            let parsedCats = apiCategories.compactMap { $0.toWallpaperCategory() }
            let localCats = WallpaperCategorySupport.buildWallpaperCategories(from: await getAllImages())
            cachedCategories = WallpaperCategorySupport.mergeWallpaperCategories(primary: parsedCats, secondary: localCats)
            return true
        } catch {
            let localCats = WallpaperCategorySupport.buildWallpaperCategories(from: await getAllImages())
            if !localCats.isEmpty {
                cachedCategories = localCats
            }
            return false
        }
    }
}
