import Foundation

/// Provides local read/bookmark/search/reading-session persistence for Gita & multi-scripture corpora.
public actor ScriptureRepository {

    private let persistence: PersistenceController

    public init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    // MARK: - Scripture Verses

    public func getVersesForScripture(_ scriptureId: String) async -> [ScriptureVerseData] {
        (try? await persistence.database.getVersesForScripture(scriptureId)) ?? []
    }

    public func getVerses(scriptureId: String, chapterNum: Int, cantoNum: Int? = nil) async -> [ScriptureVerseData] {
        (try? await persistence.database.getVerses(scriptureId: scriptureId, chapterNum: chapterNum, cantoNum: cantoNum)) ?? []
    }

    public func getCantos(scriptureId: String) async -> [Int] {
        let all = await getVersesForScripture(scriptureId)
        return Array(Set(all.compactMap(\.cantoNum))).sorted()
    }

    public func getChapters(scriptureId: String, cantoNum: Int? = nil) async -> [(chapterNum: Int, title: String, verseCount: Int, readCount: Int)] {
        let all = await getVersesForScripture(scriptureId)
            .filter { cantoNum == nil || $0.cantoNum == cantoNum }
        let grouped = Dictionary(grouping: all, by: \.chapterNum)
        return grouped.keys.sorted().map { chapter in
            let items = grouped[chapter] ?? []
            let title = items.first?.chapterTitle ?? "Chapter \(chapter)"
            let read = items.filter(\.isRead).count
            return (chapterNum: chapter, title: title, verseCount: items.count, readCount: read)
        }
    }

    public func getBookmarkedVerses() async -> [ScriptureVerseData] {
        (try? await persistence.database.getBookmarkedVerses()) ?? []
    }

    public func markVerseRead(id: Int64, isRead: Bool = true) async {
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
        try? await persistence.database.setScriptureVerseRead(id: id, isRead: isRead, readAtMillis: nowMillis)
    }

    public func toggleBookmark(id: Int64) async -> Bool {
        (try? await persistence.database.toggleScriptureVerseBookmark(id: id)) ?? false
    }

    public func searchVerses(query: String, scriptureId: String? = nil) async -> [ScriptureVerseData] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let targetIds = scriptureId.map { [$0] } ?? ScriptureBook.allBooks.map(\.id)
        var results: [ScriptureVerseData] = []
        for id in targetIds {
            let verses = await getVersesForScripture(id)
            let matches = verses.filter {
                $0.translation.localizedCaseInsensitiveContains(trimmed)
                || $0.transliteration.localizedCaseInsensitiveContains(trimmed)
                || $0.sanskrit.localizedCaseInsensitiveContains(trimmed)
                || $0.verseRef.localizedCaseInsensitiveContains(trimmed)
            }
            results.append(contentsOf: matches)
        }
        return Array(results.prefix(100))
    }

    // MARK: - Legacy Gita Chapter Reader Support

    public func getGitaVerses(chapter: Int) async -> [GitaVerseData] {
        (try? await persistence.database.getGitaVerses(chapter: chapter)) ?? []
    }

    public func getAllGitaVerses() async -> [GitaVerseData] {
        (try? await persistence.database.getAllGitaVerses()) ?? []
    }

    public func markGitaVerseRead(id: Int, isRead: Bool = true) async {
        try? await persistence.database.markGitaVerseRead(id: id, isRead: isRead)
    }

    // MARK: - Reading Sessions

    public func logReadingSession(scriptureId: String, startTimeMillis: Int64, durationSeconds: Int64) async {
        guard durationSeconds > 0 else { return }
        let session = ReadingSessionData(
            id: 0,
            scriptureId: scriptureId,
            startTimeMillis: startTimeMillis,
            durationSeconds: durationSeconds
        )
        _ = try? await persistence.database.insertReadingSession(session)
    }

    public func getAllReadingSessions() async -> [ReadingSessionData] {
        (try? await persistence.database.getAllReadingSessions()) ?? []
    }
}
