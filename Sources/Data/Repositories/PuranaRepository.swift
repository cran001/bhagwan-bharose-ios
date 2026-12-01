import Foundation

/// Reads and updates the 18 Mahapurana stories persisted in SwiftData.
public actor PuranaRepository {

    private let persistence: PersistenceController

    public init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    public func getAllStories() async -> [PuranaStoryData] {
        (try? await persistence.database.getAllPuranaStories()) ?? []
    }

    public func getStories(puranaId: String) async -> [PuranaStoryData] {
        (try? await persistence.database.getPuranaStories(puranaId: puranaId)) ?? []
    }

    public func getStory(id: Int64) async -> PuranaStoryData? {
        try? await persistence.database.getPuranaStory(id: id)
    }

    public func getBookmarkedStories() async -> [PuranaStoryData] {
        await getAllStories().filter(\.isBookmarked)
    }

    public func markStoryRead(id: Int64, isRead: Bool = true) async {
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
        try? await persistence.database.setPuranaStoryRead(id: id, isRead: isRead, readAtMillis: nowMillis)
    }

    public func toggleBookmark(id: Int64) async -> Bool {
        (try? await persistence.database.togglePuranaStoryBookmark(id: id)) ?? false
    }

    public func getStoryCountsByPurana() async -> [String: (total: Int, read: Int)] {
        let all = await getAllStories()
        var counts: [String: (total: Int, read: Int)] = [:]
        for story in all {
            var current = counts[story.puranaId] ?? (0, 0)
            current.total += 1
            if story.isRead { current.read += 1 }
            counts[story.puranaId] = current
        }
        return counts
    }
}
