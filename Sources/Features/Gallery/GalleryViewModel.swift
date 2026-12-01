import Foundation
import Observation

@MainActor
@Observable
public final class GalleryViewModel {
    public var allImages: [ImageResourceData] = []
    public var categories: [WallpaperCategory] = []
    public var selectedCategoryId: String = "ALL"
    public var favoritesOnly: Bool = false
    public var isLoading: Bool = true
    public var isSyncing: Bool = false

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public var visibleImages: [ImageResourceData] {
        allImages.filter { img in
            if favoritesOnly && !img.isFavorite { return false }
            if selectedCategoryId == "ALL" { return true }
            return WallpaperCategorySupport.matchesSelectedWallpaperCategory(
                image: img,
                selectedCategories: [selectedCategoryId],
                categories: categories
            )
        }
    }

    public func load(syncRemote: Bool = true) async {
        isLoading = allImages.isEmpty
        allImages = await container.imageRepository.getAllImages()
        categories = await container.imageRepository.getCategories()
        isLoading = false

        if syncRemote {
            isSyncing = true
            _ = await container.imageRepository.syncFromContentHub()
            allImages = await container.imageRepository.getAllImages()
            categories = await container.imageRepository.getCategories()
            isSyncing = false
        }
    }

    public func toggleFavorite(_ image: ImageResourceData) async {
        let next = await container.imageRepository.toggleFavorite(id: image.id, currentIsFavorite: image.isFavorite)
        if let idx = allImages.firstIndex(where: { $0.id == image.id }) {
            allImages[idx].isFavorite = next
        }
    }
}
