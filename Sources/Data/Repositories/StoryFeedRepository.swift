import Foundation

/// Builds the Home screen sacred Katha feed by combining Purana stories from SwiftData
/// with Vraja Gallery imagery by deity affinity and day-rotated deterministic ordering.
public actor StoryFeedRepository {

    private let puranaRepository: PuranaRepository
    private let imageRepository: ImageRepository

    public init(puranaRepository: PuranaRepository, imageRepository: ImageRepository) {
        self.puranaRepository = puranaRepository
        self.imageRepository = imageRepository
    }

    public func buildDailyFeed(limit: Int = 25) async -> [StoryFeedItem] {
        async let storiesTask = puranaRepository.getAllStories()
        async let imagesTask = imageRepository.getAllImages()

        let stories = await storiesTask
        let images = (await imagesTask).filter { !$0.isSponsorAd }
        let puranaMap = Dictionary(uniqueKeysWithValues: Purana.all.map { ($0.id, $0) })

        // Prioritize stories whose deity matches user imagery; rotate gently by day
        let daySeed = Int(DateTimeUtils.epochDay(for: Date(), in: .current))
        let sortedStories = stories.sorted { lhs, rhs in
            let lHash = abs((lhs.title.hashValue &+ daySeed)) % 997
            let rHash = abs((rhs.title.hashValue &+ daySeed)) % 997
            return lHash < rHash
        }

        return sortedStories.prefix(limit).enumerated().map { idx, story in
            let purana = puranaMap[story.puranaId]
            let deitiesList = story.deities
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            let matchedImage = images.first { img in
                deitiesList.contains { deity in
                    img.title.localizedCaseInsensitiveContains(deity)
                    || img.tags.contains { $0.localizedCaseInsensitiveContains(deity) }
                }
            } ?? (images.isEmpty ? nil : images[idx % images.count])

            return StoryFeedItem(
                key: "local_\(story.puranaId)_\(story.id)",
                storyId: story.id,
                title: story.title,
                titleHi: story.titleHi,
                summary: story.summary,
                puranaTitle: purana?.title ?? story.puranaTitle,
                puranaColorHex: purana?.coverColorHex ?? "#E65100",
                readingMinutes: story.readingMinutes,
                deities: deitiesList,
                imageUrl: matchedImage?.optimalImageUrl(maxWidthPixels: 720),
                isBookmarked: story.isBookmarked,
                source: .localLibrary,
                cloudId: nil
            )
        }
    }
}
