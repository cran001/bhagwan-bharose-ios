import Foundation

/// Seeds bundled Hindu/Vaishnava scriptures, Purana stories, calendar events, curated gallery images,
/// and default Sadhana tasks idempotently into SwiftData.
public actor DatabaseSeeder {

    private let persistence: PersistenceController
    private var hasRunInProcess = false

    private static let gitaChapterTitles: [Int: String] = [
        1: "Arjuna Visada Yoga",
        2: "Sankhya Yoga",
        3: "Karma Yoga",
        4: "Jnana Karma Sanyasa Yoga",
        5: "Karma Sanyasa Yoga",
        6: "Dhyana Yoga",
        7: "Jnana Vijnana Yoga",
        8: "Aksara Brahma Yoga",
        9: "Raja Vidya Raja Guhya Yoga",
        10: "Vibhuti Yoga",
        11: "Visvarupa Darsana Yoga",
        12: "Bhakti Yoga",
        13: "Ksetra Ksetrajna Vibhaga Yoga",
        14: "Gunatraya Vibhaga Yoga",
        15: "Purusottama Yoga",
        16: "Daivasura Sampad Vibhaga Yoga",
        17: "Sraddhatraya Vibhaga Yoga",
        18: "Moksa Sanyasa Yoga"
    ]

    private static let oldFormatScriptures = [
        "bhagavad_gita.json",
        "isha_upanishad.json",
        "vishnu_sahasranama.json",
        "katha_upanishad.json"
    ]

    private static let fallbackPuranaFiles = [
        "agni_purana.json",
        "bhagavata_purana.json",
        "bhavishya_purana.json",
        "brahma_purana.json",
        "brahma_vaivarta_purana.json",
        "brahmanda_purana.json",
        "garuda_purana.json",
        "kurma_purana.json",
        "linga_purana.json",
        "markandeya_purana.json",
        "matsya_purana.json",
        "narada_purana.json",
        "padma_purana.json",
        "shiva_purana.json",
        "skanda_purana.json",
        "vamana_purana.json",
        "varaha_purana.json",
        "vishnu_purana.json"
    ]

    public init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    public func seedIfNeeded() async {
        guard !hasRunInProcess else { return }
        hasRunInProcess = true

        await seedDefaultSadhanaTasksIfEmpty()
        await seedEventsIfEmpty()
        await seedGalleryImagesIfEmpty()
        await seedGitaVersesIfEmpty()
        await seedScriptureVersesIfMissing()
        await seedPuranaStoriesIfEmpty()
    }

    private func seedDefaultSadhanaTasksIfEmpty() async {
        do {
            try await persistence.database.insertDefaultSadhanaTasks(SadhanaDefaults.tasks())
        } catch {
            // Non-fatal: retry allowed next launch
        }
    }

    private func seedEventsIfEmpty() async {
        do {
            let count = try await persistence.database.getEventCount()
            guard count == 0 else { return }

            let filename = BundleAssetLoader.resolveURL(named: "calendar_events_updated.json") != nil
                ? "calendar_events_updated.json"
                : "calendar_events.json"

            let raw = try BundleAssetLoader.decodeJSON([JsonVaishnavaEvent].self, named: filename)
            let mapped = JsonCalendarDataSource.mapEvents(raw, timeZone: TimeZone(identifier: "UTC")!)
            try await persistence.database.replaceAllEvents(mapped)
        } catch {
            // Bundled calendar fallback failure is handled by LiveCalendarDataSource
        }
    }

    private func seedGalleryImagesIfEmpty() async {
        do {
            let count = try await persistence.database.getImageCount()
            guard count == 0 else { return }

            let raw = try BundleAssetLoader.decodeJSON([SeedImageRecord].self, named: "gallery_images.json")
            let baseTime = Int64(Date().timeIntervalSince1970 * 1000)
            let dtos: [ImageResourceData] = raw.enumerated().map { idx, item in
                let deterministicId = "bundled_\(abs((item.title + "|" + item.imageUrl).hashValue))_\(idx)"
                return ImageResourceData(
                    id: deterministicId,
                    title: item.title,
                    description: item.description,
                    category: item.category ?? "Deity Darshan",
                    tags: item.tags ?? [],
                    imageUrl: item.imageUrl,
                    thumbnailUrl: item.thumbnailUrl ?? item.imageUrl,
                    smallUrl: nil,
                    mediumUrl: nil,
                    largeUrl: nil,
                    sourceName: item.sourceName,
                    sourceUrl: item.sourceUrl,
                    isFavorite: item.isFavorite ?? false,
                    dateAddedMillis: baseTime - Int64(idx * 1000),
                    lastViewedMillis: nil,
                    localPath: nil,
                    subCategory: nil,
                    subSubCategory: nil,
                    visibleDate: nil,
                    expiresOn: nil,
                    isSponsorAd: false,
                    isPremium: false,
                    authorId: nil,
                    categoryId: nil,
                    parentCategoryId: nil
                )
            }
            try await persistence.database.upsertImages(dtos, preserveFavorites: false)
        } catch {
            // Gallery can hydrate from ContentHub later
        }
    }

    private func seedGitaVersesIfEmpty() async {
        do {
            let count = try await persistence.database.getGitaVerseCount()
            guard count == 0 else { return }
            let raw = try BundleAssetLoader.decodeJSON([OldScriptureVerseJSON].self, named: "bhagavad_gita.json", subdirectory: "scriptures")
            let gitaVerses = raw.map { item in
                GitaVerseData(
                    id: item.chapterNum * 1000 + item.verseNum,
                    chapter: item.chapterNum,
                    verseNum: item.verseNum,
                    sanskrit: item.sanskrit,
                    transliteration: item.transliteration ?? "",
                    translation: item.translation,
                    wordMeanings: item.wordMeanings ?? "",
                    purportSummary: item.commentary ?? "",
                    chapterName: item.chapterTitle ?? Self.gitaChapterTitles[item.chapterNum] ?? "Chapter \(item.chapterNum)",
                    source: item.translationSource ?? "Public Domain",
                    isRead: false
                )
            }
            try await persistence.database.insertGitaVerses(gitaVerses)
        } catch {
            // Ignore seed error
        }
    }

    private func seedScriptureVersesIfMissing() async {
        for filename in Self.oldFormatScriptures {
            do {
                let scriptureId = filename.replacingOccurrences(of: ".json", with: "")
                // Prefer new-format Gita if bhagavad_gita_new.json is present
                if scriptureId == "bhagavad_gita",
                   BundleAssetLoader.resolveURL(named: "bhagavad_gita_new.json", subdirectory: "scriptures") != nil {
                    continue
                }
                let existingCount = try await persistence.database.getScriptureVerseCount(scriptureId: scriptureId)
                guard existingCount == 0 else { continue }

                let raw = try BundleAssetLoader.decodeJSON([OldScriptureVerseJSON].self, named: filename, subdirectory: "scriptures")
                let verses = raw.map { item in
                    ScriptureVerseData(
                        id: 0,
                        scriptureId: item.scriptureId ?? scriptureId,
                        bookTitle: item.bookTitle,
                        chapterNum: item.chapterNum,
                        chapterTitle: item.chapterTitle ?? "Chapter \(item.chapterNum)",
                        verseNum: item.verseNum,
                        verseRef: item.verseRef,
                        sanskrit: item.sanskrit,
                        transliteration: item.transliteration ?? "",
                        translation: item.translation,
                        translationAlt: item.translationAlt,
                        translationSource: item.translationSource ?? "Public Domain",
                        wordMeanings: item.wordMeanings,
                        commentary: item.commentary,
                        commentarySource: item.commentarySource,
                        isRead: false,
                        isBookmarked: false,
                        readCount: 0,
                        lastReadAt: nil,
                        cantoNum: nil,
                        wordForWord: nil,
                        puranicStory: nil,
                        imagePrompt: nil
                    )
                }
                try await persistence.database.insertScriptureVerses(verses)
            } catch {
                continue
            }
        }

        // Seed enriched Bhagavad Gita (bhagavad_gita_new.json)
        await seedNewFormatScriptureIfEmpty(
            filename: "bhagavad_gita_new.json",
            scriptureId: "bhagavad_gita",
            bookTitle: "Bhagavad Gita",
            refPrefix: "BG",
            defaultTranslationSource: "Gaudiya Vaishnava Commentary"
        )

        // Seed Srimad Bhagavatam (srimad_bhagavatam.json)
        await seedNewFormatScriptureIfEmpty(
            filename: "srimad_bhagavatam.json",
            scriptureId: "srimad_bhagavatam",
            bookTitle: "Srimad Bhagavatam",
            refPrefix: "SB",
            defaultTranslationSource: "Srimad Bhagavatam Mahapurana"
        )
    }

    private func seedNewFormatScriptureIfEmpty(
        filename: String,
        scriptureId: String,
        bookTitle: String,
        refPrefix: String,
        defaultTranslationSource: String
    ) async {
        do {
            let existingCount = try await persistence.database.getScriptureVerseCount(scriptureId: scriptureId)
            guard existingCount == 0 else { return }

            let raw = try BundleAssetLoader.decodeJSON([NewScriptureVerseJSON].self, named: filename, subdirectory: "scriptures")
            let encoder = JSONEncoder()

            let verses: [ScriptureVerseData] = raw.map { item in
                let ref: String
                if let canto = item.canto {
                    ref = "\(refPrefix) \(canto).\(item.chapter).\(item.verse)"
                } else {
                    ref = "\(refPrefix) \(item.chapter).\(item.verse)"
                }

                let chapterTitle: String
                if scriptureId == "bhagavad_gita" {
                    chapterTitle = Self.gitaChapterTitles[item.chapter] ?? "Chapter \(item.chapter)"
                } else if let canto = item.canto {
                    chapterTitle = "Canto \(canto), Chapter \(item.chapter)"
                } else {
                    chapterTitle = "Chapter \(item.chapter)"
                }

                let wordForWordString: String?
                if let wfw = item.wordForWord, !wfw.isEmpty,
                   let encoded = try? encoder.encode(wfw),
                   let str = String(data: encoded, encoding: .utf8) {
                    wordForWordString = str
                } else {
                    wordForWordString = nil
                }

                let puranicStoryString: String?
                if let story = item.puranicStory,
                   let encoded = try? encoder.encode(story),
                   let str = String(data: encoded, encoding: .utf8) {
                    puranicStoryString = str
                } else {
                    puranicStoryString = nil
                }

                return ScriptureVerseData(
                    id: 0,
                    scriptureId: scriptureId,
                    bookTitle: bookTitle,
                    chapterNum: item.chapter,
                    chapterTitle: chapterTitle,
                    verseNum: item.verse,
                    verseRef: ref,
                    sanskrit: item.sanskrit,
                    transliteration: item.iast ?? "",
                    translation: item.translation,
                    translationAlt: nil,
                    translationSource: defaultTranslationSource,
                    wordMeanings: nil,
                    commentary: item.purport,
                    commentarySource: item.purport != nil ? "Purport" : nil,
                    isRead: false,
                    isBookmarked: false,
                    readCount: 0,
                    lastReadAt: nil,
                    cantoNum: item.canto,
                    wordForWord: wordForWordString,
                    puranicStory: puranicStoryString,
                    imagePrompt: item.imagePrompt
                )
            }

            try await persistence.database.insertScriptureVerses(verses)
        } catch {
            // Non-fatal
        }
    }

    private func seedPuranaStoriesIfEmpty() async {
        do {
            let count = try await persistence.database.getPuranaStoryCount()
            guard count == 0 else { return }

            let discovered = BundleAssetLoader.listJSONFilenames(subdirectory: "puranas")
            let filenames = discovered.isEmpty ? Self.fallbackPuranaFiles : discovered

            var allStories: [PuranaStoryData] = []
            for filename in filenames {
                if let decoded = try? BundleAssetLoader.decodeJSON([PuranaStoryJSON].self, named: filename, subdirectory: "puranas") {
                    for item in decoded {
                        allStories.append(
                            PuranaStoryData(
                                id: 0,
                                puranaId: item.puranaId,
                                puranaTitle: item.puranaTitle,
                                storyNum: item.storyNum,
                                title: item.title,
                                titleHi: item.titleHi,
                                summary: item.summary,
                                narrative: item.narrative,
                                teaching: item.teaching,
                                sourceRef: item.sourceRef,
                                deities: item.deities,
                                readingMinutes: item.readingMinutes ?? 5,
                                isRead: false,
                                isBookmarked: false,
                                lastReadAt: nil
                            )
                        )
                    }
                }
            }

            if !allStories.isEmpty {
                try await persistence.database.insertPuranaStories(allStories)
            }
        } catch {
            // Non-fatal
        }
    }
}

// MARK: - Private JSON Seed Structures

private struct SeedImageRecord: Decodable {
    let title: String
    let description: String?
    let category: String?
    let tags: [String]?
    let imageUrl: String
    let thumbnailUrl: String?
    let sourceName: String?
    let sourceUrl: String?
    let isFavorite: Bool?
}

private struct OldScriptureVerseJSON: Decodable {
    let scriptureId: String?
    let bookTitle: String
    let chapterNum: Int
    let chapterTitle: String?
    let verseNum: Int
    let verseRef: String
    let sanskrit: String
    let transliteration: String?
    let translation: String
    let translationAlt: String?
    let translationSource: String?
    let wordMeanings: String?
    let commentary: String?
    let commentarySource: String?
}

private struct WordForWordJSON: Codable {
    let word: String
    let meaning: String
}

private struct PuranicStoryJSON: Codable {
    let title: String?
    let sourceScripture: String?
    let narrative: String?
    let siddhantaConclusion: String?

    enum CodingKeys: String, CodingKey {
        case title
        case sourceScripture = "source_scripture"
        case narrative
        case siddhantaConclusion = "siddhanta_conclusion"
    }
}

private struct NewScriptureVerseJSON: Decodable {
    let canto: Int?
    let chapter: Int
    let verse: Int
    let sanskrit: String
    let iast: String?
    let wordForWord: [WordForWordJSON]?
    let translation: String
    let purport: String?
    let puranicStory: PuranicStoryJSON?
    let imagePrompt: String?

    enum CodingKeys: String, CodingKey {
        case canto
        case chapter
        case verse
        case sanskrit
        case iast
        case wordForWord = "word_for_word"
        case translation
        case purport
        case puranicStory = "puranic_story"
        case imagePrompt = "image_prompt"
    }
}

private struct PuranaStoryJSON: Decodable {
    let puranaId: String
    let puranaTitle: String
    let storyNum: Int
    let title: String
    let titleHi: String?
    let summary: String
    let narrative: String
    let teaching: String
    let sourceRef: String
    let deities: String
    let readingMinutes: Int?
}
