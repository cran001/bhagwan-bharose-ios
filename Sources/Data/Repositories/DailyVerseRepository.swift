import Foundation

/// Provides the Verse of the Day via Vraja Content Hub (`/api/v1/daily-verse`),
/// local SwiftData cache (`SDDailyVerseCache`), and bundled `daily_verse_fallback.json`.
public actor DailyVerseRepository {

    private let persistence: PersistenceController
    private let contentHubService: ContentHubService

    public init(persistence: PersistenceController, contentHubService: ContentHubService) {
        self.persistence = persistence
        self.contentHubService = contentHubService
    }

    public func getDailyVerse(locale: String = "en", forceRefresh: Bool = false) async -> DailyVerse? {
        let dateKey = Self.todayDateKey()

        if !forceRefresh, let cached = try? await persistence.database.getCachedDailyVerse(dateKey: dateKey) {
            return cached
        }

        do {
            let data = try await contentHubService.fetchDailyVerseData(date: dateKey, locale: locale)
            if let remote = parseRemoteDailyVerse(data: data, fallbackDateKey: dateKey, locale: locale) {
                try? await persistence.database.upsertDailyVerse(remote)
                return remote
            }
        } catch {
            // Fall through to cached or bundled JSON fallback
        }

        if let cached = try? await persistence.database.getCachedDailyVerse(dateKey: dateKey) {
            return cached
        }

        if let fallback = loadFallbackVerse(dateKey: dateKey, locale: locale) {
            try? await persistence.database.upsertDailyVerse(fallback)
            return fallback
        }

        return nil
    }

    private func loadFallbackVerse(dateKey: String, locale: String) -> DailyVerse? {
        guard let list = try? BundleAssetLoader.decodeJSON([FallbackVersePayload].self, named: "daily_verse_fallback.json"),
              !list.isEmpty else {
            return nil
        }
        let dayIndex = abs(dateKey.hashValue) % list.count
        let picked = list[dayIndex]
        return DailyVerse(
            id: "fallback_\(picked.scriptureId ?? "bg")_\(picked.chapter ?? 2)_\(picked.verse ?? 47)",
            dateKey: dateKey,
            scriptureId: picked.scriptureId ?? "bhagavad_gita",
            scriptureTitle: picked.scriptureTitle ?? "Bhagavad Gita",
            reference: picked.reference ?? "BG \(picked.chapter ?? 2).\(picked.verse ?? 47)",
            canto: picked.canto,
            chapter: picked.chapter ?? 2,
            verse: picked.verse ?? 47,
            sanskrit: picked.sanskrit,
            transliteration: picked.transliteration ?? "",
            translation: picked.translation,
            reflection: picked.reflection ?? "",
            theme: picked.theme ?? "Bhakti",
            locale: locale,
            scheduled: false
        )
    }

    private func parseRemoteDailyVerse(data: Data, fallbackDateKey: String, locale: String) -> DailyVerse? {
        let decoder = JSONDecoder()
        guard let payload = (try? decoder.decode(RemoteDailyVerseResponse.self, from: data))
            ?? (try? decoder.decode(RemoteDailyVerseEnvelope.self, from: data))?.verse
        else {
            return nil
        }

        return DailyVerse(
            id: payload.id ?? "\(payload.scriptureId ?? "bg")_\(payload.chapter ?? 1)_\(payload.verse ?? 1)",
            dateKey: payload.dateKey ?? fallbackDateKey,
            scriptureId: payload.scriptureId ?? "bhagavad_gita",
            scriptureTitle: payload.scriptureTitle ?? "Bhagavad Gita",
            reference: payload.reference ?? "BG \(payload.chapter ?? 1).\(payload.verse ?? 1)",
            canto: payload.canto,
            chapter: payload.chapter ?? 1,
            verse: payload.verse ?? 1,
            sanskrit: payload.sanskrit ?? "",
            transliteration: payload.transliteration ?? "",
            translation: payload.translation ?? "",
            reflection: payload.reflection ?? "",
            theme: payload.theme ?? "Devotion",
            locale: payload.locale ?? locale,
            scheduled: payload.scheduled ?? true
        )
    }

    private static func todayDateKey() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}

private struct RemoteDailyVerseEnvelope: Decodable {
    let verse: RemoteDailyVerseResponse?
}

private struct RemoteDailyVerseResponse: Decodable {
    let id: String?
    let dateKey: String?
    let scriptureId: String?
    let scriptureTitle: String?
    let reference: String?
    let canto: Int?
    let chapter: Int?
    let verse: Int?
    let sanskrit: String?
    let transliteration: String?
    let translation: String?
    let reflection: String?
    let theme: String?
    let locale: String?
    let scheduled: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case dateKey = "date_key"
        case scriptureId = "scripture_id"
        case scriptureTitle = "scripture_title"
        case reference
        case canto
        case chapter
        case verse
        case sanskrit
        case transliteration
        case translation
        case reflection
        case theme
        case locale
        case scheduled
    }
}

private struct FallbackVersePayload: Decodable {
    let scriptureId: String?
    let scriptureTitle: String?
    let reference: String?
    let canto: Int?
    let chapter: Int?
    let verse: Int?
    let sanskrit: String
    let transliteration: String?
    let translation: String
    let reflection: String?
    let theme: String?
}
