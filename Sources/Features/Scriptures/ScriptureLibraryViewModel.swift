import Foundation
import Observation

@MainActor
@Observable
public final class ScriptureLibraryViewModel {
    public var downloadedScriptures: [DownloadedScriptureData] = []
    public var remoteCatalogue: [HubScripture] = []
    public var bookmarkedVerses: [ScriptureVerseData] = []
    public var searchQuery: String = ""
    public var searchResults: [ScriptureVerseData] = []
    public var selectedTabSegment: Int = 0 // 0 = Library, 1 = Discover Hub, 2 = Bookmarks
    public var downloadingIds: Set<String> = []
    public var isLoadingHub: Bool = false

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public func load() async {
        async let downloadedTask = container.scriptureHubRepository.getDownloadedScriptures()
        async let bookmarksTask = container.scriptureRepository.getBookmarkedVerses()
        downloadedScriptures = await downloadedTask
        bookmarkedVerses = await bookmarksTask
    }

    public func loadRemoteHub() async {
        guard remoteCatalogue.isEmpty else { return }
        isLoadingHub = true
        remoteCatalogue = await container.scriptureHubRepository.fetchRemoteCatalogue()
        isLoadingHub = false
    }

    public func runSearch() async {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            searchResults = []
            return
        }
        searchResults = await container.scriptureRepository.searchVerses(query: trimmed)
    }

    public func downloadHubBook(_ item: HubScripture) async {
        downloadingIds.insert(item.id)
        _ = await container.scriptureHubRepository.downloadScripture(item)
        downloadedScriptures = await container.scriptureHubRepository.getDownloadedScriptures()
        downloadingIds.remove(item.id)
    }

    public func removeDownloadedBook(_ scriptureId: String) async {
        await container.scriptureHubRepository.removeDownloadedScripture(scriptureId: scriptureId)
        downloadedScriptures = await container.scriptureHubRepository.getDownloadedScriptures()
    }
}
