import Foundation

public enum FeedSource: Sendable, Equatable {
    case localLibrary
    case cloud
}

public struct StoryFeedItem: Sendable, Identifiable, Equatable {
    public var id: String { key }
    public let key: String
    public let storyId: Int64
    public let title: String
    public let titleHi: String?
    public let summary: String
    public let puranaTitle: String
    public let puranaColorHex: String
    public let readingMinutes: Int
    public let deities: [String]
    public let imageUrl: String?
    public let isBookmarked: Bool
    public let source: FeedSource
    public let cloudId: String?

    public init(
        key: String,
        storyId: Int64,
        title: String,
        titleHi: String?,
        summary: String,
        puranaTitle: String,
        puranaColorHex: String,
        readingMinutes: Int,
        deities: [String],
        imageUrl: String?,
        isBookmarked: Bool = false,
        source: FeedSource = .localLibrary,
        cloudId: String? = nil
    ) {
        self.key = key
        self.storyId = storyId
        self.title = title
        self.titleHi = titleHi
        self.summary = summary
        self.puranaTitle = puranaTitle
        self.puranaColorHex = puranaColorHex
        self.readingMinutes = readingMinutes
        self.deities = deities
        self.imageUrl = imageUrl
        self.isBookmarked = isBookmarked
        self.source = source
        self.cloudId = cloudId
    }
}
