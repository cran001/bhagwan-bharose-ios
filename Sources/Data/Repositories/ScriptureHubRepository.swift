import Foundation

/// Fetches downloadable scripture catalogue metadata and scripture packs from Vraja Content Hub
/// (`/api/v1/scriptures`) and stores downloaded corpora in SwiftData.
public actor ScriptureHubRepository {

    private let persistence: PersistenceController
    private let contentHubService: ContentHubService

    public init(persistence: PersistenceController, contentHubService: ContentHubService) {
        self.persistence = persistence
        self.contentHubService = contentHubService
    }

    public func getDownloadedScriptures() async -> [DownloadedScriptureData] {
        (try? await persistence.database.getAllDownloadedScriptures()) ?? []
    }

    public func fetchRemoteCatalogue() async -> [HubScripture] {
        do {
            let data = try await contentHubService.fetchScriptureCatalogueData()
            let decoder = JSONDecoder()
            if let direct = try? decoder.decode([HubScripturePayload].self, from: data) {
                return direct.map { $0.toHubScripture() }
            }
            if let wrapped = try? decoder.decode(HubCatalogueWrapper.self, from: data) {
                return (wrapped.scriptures ?? wrapped.data ?? []).map { $0.toHubScripture() }
            }
            return []
        } catch {
            return []
        }
    }

    @discardableResult
    public func downloadScripture(_ hubItem: HubScripture) async -> Bool {
        do {
            let data = try await contentHubService.fetchScriptureContentData(scriptureId: hubItem.id)
            let decoder = JSONDecoder()
            let payloads = (try? decoder.decode([HubVersePayload].self, from: data))
                ?? (try? decoder.decode(HubVersesWrapper.self, from: data))?.verses
                ?? []

            guard !payloads.isEmpty else { return false }

            let verses = payloads.map { item in
                let refPrefix = hubItem.refPrefix ?? hubItem.title.prefix(2).uppercased()
                let ref = item.verseRef
                    ?? (item.canto.map { "\(refPrefix) \($0).\(item.chapter).\(item.verse)" }
                        ?? "\(refPrefix) \(item.chapter).\(item.verse)")

                return ScriptureVerseData(
                    id: 0,
                    scriptureId: hubItem.id,
                    bookTitle: hubItem.title,
                    chapterNum: item.chapter,
                    chapterTitle: item.chapterTitle ?? "Chapter \(item.chapter)",
                    verseNum: item.verse,
                    verseRef: ref,
                    sanskrit: item.sanskrit ?? "",
                    transliteration: item.transliteration ?? item.iast ?? "",
                    translation: item.translation ?? "",
                    translationAlt: item.translationAlt,
                    translationSource: item.translationSource ?? "Vraja Content Hub",
                    wordMeanings: item.wordMeanings,
                    commentary: item.commentary ?? item.purport,
                    commentarySource: item.commentarySource,
                    isRead: false,
                    isBookmarked: false,
                    readCount: 0,
                    lastReadAt: nil,
                    cantoNum: item.canto,
                    wordForWord: nil,
                    puranicStory: nil,
                    imagePrompt: nil
                )
            }

            try await persistence.database.deleteScriptureVerses(scriptureId: hubItem.id)
            try await persistence.database.insertScriptureVerses(verses)

            let record = DownloadedScriptureData(
                scriptureId: hubItem.id,
                title: hubItem.title,
                titleHi: hubItem.titleHi,
                description: hubItem.description,
                category: hubItem.category,
                colorHex: hubItem.colorHex,
                hubId: hubItem.id,
                version: hubItem.version,
                installedAt: Int64(Date().timeIntervalSince1970 * 1000)
            )
            try await persistence.database.upsertDownloadedScripture(record)
            return true
        } catch {
            return false
        }
    }

    public func removeDownloadedScripture(scriptureId: String) async {
        try? await persistence.database.deleteScriptureVerses(scriptureId: scriptureId)
        try? await persistence.database.deleteDownloadedScripture(scriptureId: scriptureId)
    }
}

private struct HubCatalogueWrapper: Decodable {
    let scriptures: [HubScripturePayload]?
    let data: [HubScripturePayload]?
}

private struct HubScripturePayload: Decodable {
    let id: String
    let title: String
    let titleHi: String?
    let description: String?
    let category: String?
    let colorHex: String?
    let verseCount: Int?
    let version: Int?
    let refPrefix: String?
    let hasCantos: Bool?

    enum CodingKeys: String, CodingKey {
        case id, title, description, category, version
        case titleHi = "title_hi"
        case colorHex = "color_hex"
        case verseCount = "verse_count"
        case refPrefix = "ref_prefix"
        case hasCantos = "has_cantos"
    }

    func toHubScripture() -> HubScripture {
        HubScripture(
            id: id,
            title: title,
            titleHi: titleHi,
            description: description,
            category: category,
            colorHex: colorHex,
            verseCount: verseCount ?? 0,
            version: version ?? 1,
            refPrefix: refPrefix,
            hasCantos: hasCantos ?? false
        )
    }
}

private struct HubVersesWrapper: Decodable {
    let verses: [HubVersePayload]?
}

private struct HubVersePayload: Decodable {
    let canto: Int?
    let chapter: Int
    let chapterTitle: String?
    let verse: Int
    let verseRef: String?
    let sanskrit: String?
    let transliteration: String?
    let iast: String?
    let translation: String?
    let translationAlt: String?
    let translationSource: String?
    let wordMeanings: String?
    let commentary: String?
    let purport: String?
    let commentarySource: String?

    enum CodingKeys: String, CodingKey {
        case canto, chapter, verse, sanskrit, transliteration, iast, translation, commentary, purport
        case chapterTitle = "chapter_title"
        case verseRef = "verse_ref"
        case translationAlt = "translation_alt"
        case translationSource = "translation_source"
        case wordMeanings = "word_meanings"
        case commentarySource = "commentary_source"
    }
}
