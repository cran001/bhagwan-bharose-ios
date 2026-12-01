import Foundation

public struct WallpaperCategory: Sendable, Identifiable, Equatable, Hashable {
    public let id: String
    public let name: String
    public let parentId: String?
    public let imageCount: Int
    public let isSelectable: Bool
    public let sortOrder: Int

    public init(
        id: String,
        name: String,
        parentId: String? = nil,
        imageCount: Int = 0,
        isSelectable: Bool = true,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.parentId = parentId
        self.imageCount = imageCount
        self.isSelectable = isSelectable
        self.sortOrder = sortOrder
    }
}
