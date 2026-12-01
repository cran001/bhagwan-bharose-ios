import Foundation
import SwiftData

/// Owns the single SwiftData `ModelContainer` and a dedicated `@ModelActor` for safe, serialized background access.
public final class PersistenceController: Sendable {

    public let container: ModelContainer
    public let database: DatabaseActor

    public init(inMemory: Bool = false) {
        let schema = Schema([
            SDVaishnavaEvent.self,
            SDImageResource.self,
            SDStickyNote.self,
            SDJapaSession.self,
            SDGitaVerse.self,
            SDScriptureVerse.self,
            SDReadingSession.self,
            SDPuranaStory.self,
            SDDownloadedScripture.self,
            SDSadhanaTask.self,
            SDSadhanaCompletion.self,
            SDDailyVerseCache.self
        ])

        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else {
            let groupURL = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: UserPreferencesKeys.appGroupIdentifier
            )
            if let storeURL = groupURL?.appendingPathComponent("BhagwanBharose.store") {
                configuration = ModelConfiguration(schema: schema, url: storeURL)
            } else {
                configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            }
        }

        do {
            let created = try ModelContainer(for: schema, configurations: [configuration])
            self.container = created
            self.database = DatabaseActor(modelContainer: created)
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }
}

/// All SwiftData reads and writes execute inside this actor and return `Sendable` DTOs.
@ModelActor
public actor DatabaseActor {

    // MARK: - ID Generation Helper

    private func nextSequentialId(currentMax: Int64) -> Int64 {
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
        return max(currentMax + 1, nowMillis)
    }

    // MARK: - Events

    public func getAllEvents() throws -> [VaishnavaEventData] {
        let descriptor = FetchDescriptor<SDVaishnavaEvent>(
            sortBy: [SortDescriptor(\.dateMillis, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getEventCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<SDVaishnavaEvent>())
    }

    public func getEventsBetween(startMillis: Int64, endMillis: Int64) throws -> [VaishnavaEventData] {
        let descriptor = FetchDescriptor<SDVaishnavaEvent>(
            predicate: #Predicate<SDVaishnavaEvent> { $0.dateMillis >= startMillis && $0.dateMillis <= endMillis },
            sortBy: [SortDescriptor(\.dateMillis, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getUpcomingEvents(fromMillis: Int64, limit: Int) throws -> [VaishnavaEventData] {
        var descriptor = FetchDescriptor<SDVaishnavaEvent>(
            predicate: #Predicate<SDVaishnavaEvent> { $0.dateMillis >= fromMillis },
            sortBy: [SortDescriptor(\.dateMillis, order: .forward)]
        )
        descriptor.fetchLimit = limit
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getEventById(_ id: Int64) throws -> VaishnavaEventData? {
        var descriptor = FetchDescriptor<SDVaishnavaEvent>(
            predicate: #Predicate<SDVaishnavaEvent> { $0.eventId == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.toDTO()
    }

    public func replaceAllEvents(_ events: [VaishnavaEventData]) throws {
        try modelContext.delete(model: SDVaishnavaEvent.self)
        for (idx, event) in events.enumerated() {
            let assignedId = event.id > 0 ? event.id : Int64(idx + 1)
            let model = SDVaishnavaEvent(
                eventId: assignedId,
                dateMillis: event.dateMillis,
                eventName: event.eventName,
                eventType: event.eventType,
                eventDescription: event.description,
                fastingGuidelines: event.fastingGuidelines,
                paranaStartTimeMillis: event.paranaStartTimeMillis,
                paranaEndTimeMillis: event.paranaEndTimeMillis,
                detailsUrl: event.detailsUrl,
                timeSlot: event.timeSlot,
                isMajorEvent: event.isMajorEvent
            )
            modelContext.insert(model)
        }
        try modelContext.save()
    }

    public func upsertEvents(_ events: [VaishnavaEventData]) throws {
        let existing = try modelContext.fetch(FetchDescriptor<SDVaishnavaEvent>())
        var maxId = existing.map(\.eventId).max() ?? 0

        for event in events {
            let assignedId: Int64
            if event.id > 0 {
                assignedId = event.id
            } else {
                maxId += 1
                assignedId = maxId
            }
            if let found = existing.first(where: { $0.eventId == assignedId }) {
                found.dateMillis = event.dateMillis
                found.eventName = event.eventName
                found.eventType = event.eventType
                found.eventDescription = event.description
                found.fastingGuidelines = event.fastingGuidelines
                found.paranaStartTimeMillis = event.paranaStartTimeMillis
                found.paranaEndTimeMillis = event.paranaEndTimeMillis
                found.detailsUrl = event.detailsUrl
                found.timeSlot = event.timeSlot
                found.isMajorEvent = event.isMajorEvent
            } else {
                modelContext.insert(SDVaishnavaEvent(
                    eventId: assignedId,
                    dateMillis: event.dateMillis,
                    eventName: event.eventName,
                    eventType: event.eventType,
                    eventDescription: event.description,
                    fastingGuidelines: event.fastingGuidelines,
                    paranaStartTimeMillis: event.paranaStartTimeMillis,
                    paranaEndTimeMillis: event.paranaEndTimeMillis,
                    detailsUrl: event.detailsUrl,
                    timeSlot: event.timeSlot,
                    isMajorEvent: event.isMajorEvent
                ))
            }
        }
        try modelContext.save()
    }

    // MARK: - Images

    public func getAllImages() throws -> [ImageResourceData] {
        let descriptor = FetchDescriptor<SDImageResource>(
            sortBy: [SortDescriptor(\.dateAddedMillis, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getImageCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<SDImageResource>())
    }

    public func getImageById(_ id: String) throws -> ImageResourceData? {
        var descriptor = FetchDescriptor<SDImageResource>(
            predicate: #Predicate<SDImageResource> { $0.resourceId == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.toDTO()
    }

    public func upsertImages(_ images: [ImageResourceData], preserveFavorites: Bool = true) throws {
        let existing = try modelContext.fetch(FetchDescriptor<SDImageResource>())
        let existingMap = Dictionary(uniqueKeysWithValues: existing.map { ($0.resourceId, $0) })

        for dto in images {
            if let model = existingMap[dto.id] {
                model.title = dto.title
                model.itemDescription = dto.description
                model.category = dto.category
                model.tags = dto.tags
                model.imageUrl = dto.imageUrl
                model.thumbnailUrl = dto.thumbnailUrl
                model.smallUrl = dto.smallUrl
                model.mediumUrl = dto.mediumUrl
                model.largeUrl = dto.largeUrl
                model.sourceName = dto.sourceName
                model.sourceUrl = dto.sourceUrl
                if !preserveFavorites {
                    model.isFavorite = dto.isFavorite
                }
                model.subCategory = dto.subCategory
                model.subSubCategory = dto.subSubCategory
                model.visibleDate = dto.visibleDate
                model.expiresOn = dto.expiresOn
                model.isSponsorAd = dto.isSponsorAd
                model.isPremium = dto.isPremium
                model.authorId = dto.authorId
                model.categoryId = dto.categoryId
                model.parentCategoryId = dto.parentCategoryId
            } else {
                modelContext.insert(SDImageResource(from: dto))
            }
        }
        try modelContext.save()
    }

    public func setImageFavorite(id: String, isFavorite: Bool) throws {
        var descriptor = FetchDescriptor<SDImageResource>(
            predicate: #Predicate<SDImageResource> { $0.resourceId == id }
        )
        descriptor.fetchLimit = 1
        if let model = try modelContext.fetch(descriptor).first {
            model.isFavorite = isFavorite
            try modelContext.save()
        }
    }

    public func markImageViewed(id: String, viewedMillis: Int64) throws {
        var descriptor = FetchDescriptor<SDImageResource>(
            predicate: #Predicate<SDImageResource> { $0.resourceId == id }
        )
        descriptor.fetchLimit = 1
        if let model = try modelContext.fetch(descriptor).first {
            model.lastViewedMillis = viewedMillis
            try modelContext.save()
        }
    }

    public func clearImagesLocalPaths() throws {
        let all = try modelContext.fetch(FetchDescriptor<SDImageResource>())
        for item in all {
            item.localPath = nil
        }
        try modelContext.save()
    }

    // MARK: - Sticky Notes

    public func getAllNotes() throws -> [StickyNoteData] {
        let descriptor = FetchDescriptor<SDStickyNote>(
            sortBy: [
                SortDescriptor(\.isPinned, order: .reverse),
                SortDescriptor(\.updatedAtMillis, order: .reverse)
            ]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getNoteById(_ id: Int64) throws -> StickyNoteData? {
        var descriptor = FetchDescriptor<SDStickyNote>(
            predicate: #Predicate<SDStickyNote> { $0.noteId == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.toDTO()
    }

    @discardableResult
    public func upsertNote(_ note: StickyNoteData) throws -> StickyNoteData {
        if note.id > 0 {
            let targetNoteId = note.id
            var descriptor = FetchDescriptor<SDStickyNote>(
                predicate: #Predicate<SDStickyNote> { $0.noteId == targetNoteId }
            )
            descriptor.fetchLimit = 1
            if let existing = try modelContext.fetch(descriptor).first {
                existing.title = note.title
                existing.content = note.content
                existing.color = note.color
                existing.updatedAtMillis = note.updatedAtMillis
                existing.isPinned = note.isPinned
                existing.position = note.position
                existing.tags = note.tags
                try modelContext.save()
                return existing.toDTO()
            }
        }
        let maxId = try modelContext.fetch(FetchDescriptor<SDStickyNote>()).map(\.noteId).max() ?? 0
        let newId = note.id > 0 ? note.id : nextSequentialId(currentMax: maxId)
        let model = SDStickyNote(
            noteId: newId,
            title: note.title,
            content: note.content,
            color: note.color,
            createdAtMillis: note.createdAtMillis,
            updatedAtMillis: note.updatedAtMillis,
            isPinned: note.isPinned,
            position: note.position,
            tags: note.tags
        )
        modelContext.insert(model)
        try modelContext.save()
        return model.toDTO()
    }

    public func deleteNote(id: Int64) throws {
        try modelContext.delete(model: SDStickyNote.self, where: #Predicate<SDStickyNote> { $0.noteId == id })
        try modelContext.save()
    }

    // MARK: - Japa Sessions

    public func getAllJapaSessions() throws -> [JapaSessionData] {
        let descriptor = FetchDescriptor<SDJapaSession>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getJapaSessionsSince(_ startMillis: Int64) throws -> [JapaSessionData] {
        let descriptor = FetchDescriptor<SDJapaSession>(
            predicate: #Predicate<SDJapaSession> { $0.timestamp >= startMillis },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    @discardableResult
    public func insertJapaSession(_ session: JapaSessionData) throws -> JapaSessionData {
        let existing = try modelContext.fetch(FetchDescriptor<SDJapaSession>())
        let maxId = existing.map(\.sessionId).max() ?? 0
        let newId = session.id > 0 ? session.id : (maxId + 1)
        let model = SDJapaSession(
            sessionId: newId,
            rounds: session.rounds,
            beadsRemaining: session.beadsRemaining,
            totalBeadsChanted: session.totalBeadsChanted,
            timestamp: session.timestamp,
            durationMillis: session.durationMillis,
            mood: session.mood
        )
        modelContext.insert(model)
        try modelContext.save()
        return model.toDTO()
    }

    public func insertJapaSessionsIgnoreDuplicates(_ sessions: [JapaSessionData]) throws -> Int {
        let existing = try modelContext.fetch(FetchDescriptor<SDJapaSession>())
        var seenTimestamps = Set(existing.map(\.timestamp))
        var maxId = existing.map(\.sessionId).max() ?? 0
        var inserted = 0

        for session in sessions {
            if seenTimestamps.contains(session.timestamp) { continue }
            seenTimestamps.insert(session.timestamp)
            maxId += 1
            modelContext.insert(SDJapaSession(
                sessionId: maxId,
                rounds: session.rounds,
                beadsRemaining: session.beadsRemaining,
                totalBeadsChanted: session.totalBeadsChanted,
                timestamp: session.timestamp,
                durationMillis: session.durationMillis,
                mood: session.mood
            ))
            inserted += 1
        }
        if inserted > 0 {
            try modelContext.save()
        }
        return inserted
    }

    // MARK: - Reading Sessions

    public func getAllReadingSessions() throws -> [ReadingSessionData] {
        let descriptor = FetchDescriptor<SDReadingSession>(
            sortBy: [SortDescriptor(\.startTimeMillis, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    @discardableResult
    public func insertReadingSession(_ session: ReadingSessionData) throws -> ReadingSessionData {
        let maxId = try modelContext.fetch(FetchDescriptor<SDReadingSession>()).map(\.sessionId).max() ?? 0
        let newId = session.id > 0 ? session.id : (maxId + 1)
        let model = SDReadingSession(
            sessionId: newId,
            scriptureId: session.scriptureId,
            startTimeMillis: session.startTimeMillis,
            durationSeconds: session.durationSeconds
        )
        modelContext.insert(model)
        try modelContext.save()
        return model.toDTO()
    }

    // MARK: - Gita Verses

    public func getGitaVerseCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<SDGitaVerse>())
    }

    public func getGitaVerses(chapter: Int) throws -> [GitaVerseData] {
        let descriptor = FetchDescriptor<SDGitaVerse>(
            predicate: #Predicate<SDGitaVerse> { $0.chapter == chapter },
            sortBy: [SortDescriptor(\.verseNum, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getAllGitaVerses() throws -> [GitaVerseData] {
        let descriptor = FetchDescriptor<SDGitaVerse>(
            sortBy: [SortDescriptor(\.verseId, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func markGitaVerseRead(id: Int, isRead: Bool) throws {
        var descriptor = FetchDescriptor<SDGitaVerse>(
            predicate: #Predicate<SDGitaVerse> { $0.verseId == id }
        )
        descriptor.fetchLimit = 1
        if let model = try modelContext.fetch(descriptor).first {
            model.isRead = isRead
            try modelContext.save()
        }
    }

    public func insertGitaVerses(_ verses: [GitaVerseData]) throws {
        let existingIds = Set(try modelContext.fetch(FetchDescriptor<SDGitaVerse>()).map(\.verseId))
        for dto in verses where !existingIds.contains(dto.id) {
            modelContext.insert(SDGitaVerse(
                verseId: dto.id,
                chapter: dto.chapter,
                verseNum: dto.verseNum,
                sanskrit: dto.sanskrit,
                transliteration: dto.transliteration,
                translation: dto.translation,
                wordMeanings: dto.wordMeanings,
                purportSummary: dto.purportSummary,
                chapterName: dto.chapterName,
                source: dto.source,
                isRead: dto.isRead
            ))
        }
        try modelContext.save()
    }

    // MARK: - Scripture Verses

    public func getScriptureVerseCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<SDScriptureVerse>())
    }

    public func getScriptureVerseCount(scriptureId: String) throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<SDScriptureVerse>(
            predicate: #Predicate<SDScriptureVerse> { $0.scriptureId == scriptureId }
        ))
    }

    public func getVersesForScripture(_ scriptureId: String) throws -> [ScriptureVerseData] {
        let descriptor = FetchDescriptor<SDScriptureVerse>(
            predicate: #Predicate<SDScriptureVerse> { $0.scriptureId == scriptureId },
            sortBy: [
                SortDescriptor(\.chapterNum, order: .forward),
                SortDescriptor(\.verseNum, order: .forward)
            ]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getVerses(scriptureId: String, chapterNum: Int, cantoNum: Int? = nil) throws -> [ScriptureVerseData] {
        let all = try getVersesForScripture(scriptureId)
        return all.filter { verse in
            verse.chapterNum == chapterNum && (cantoNum == nil || verse.cantoNum == cantoNum)
        }.sorted { $0.verseNum < $1.verseNum }
    }

    public func getBookmarkedVerses() throws -> [ScriptureVerseData] {
        let descriptor = FetchDescriptor<SDScriptureVerse>(
            predicate: #Predicate<SDScriptureVerse> { $0.isBookmarked == true },
            sortBy: [SortDescriptor(\.verseId, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getReadVerseCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<SDScriptureVerse>(
            predicate: #Predicate<SDScriptureVerse> { $0.isRead == true }
        ))
    }

    public func setScriptureVerseRead(id: Int64, isRead: Bool, readAtMillis: Int64) throws {
        var descriptor = FetchDescriptor<SDScriptureVerse>(
            predicate: #Predicate<SDScriptureVerse> { $0.verseId == id }
        )
        descriptor.fetchLimit = 1
        if let model = try modelContext.fetch(descriptor).first {
            model.isRead = isRead
            if isRead {
                model.readCount += 1
                model.lastReadAt = readAtMillis
            }
            try modelContext.save()
        }
    }

    public func toggleScriptureVerseBookmark(id: Int64) throws -> Bool {
        var descriptor = FetchDescriptor<SDScriptureVerse>(
            predicate: #Predicate<SDScriptureVerse> { $0.verseId == id }
        )
        descriptor.fetchLimit = 1
        guard let model = try modelContext.fetch(descriptor).first else { return false }
        model.isBookmarked.toggle()
        try modelContext.save()
        return model.isBookmarked
    }

    public func insertScriptureVerses(_ verses: [ScriptureVerseData]) throws {
        let existing = try modelContext.fetch(FetchDescriptor<SDScriptureVerse>())
        var maxId = existing.map(\.verseId).max() ?? 0
        var existingKeys = Set(existing.map { "\($0.scriptureId)|\($0.cantoNum ?? 0)|\($0.chapterNum)|\($0.verseNum)" })

        for dto in verses {
            let key = "\(dto.scriptureId)|\(dto.cantoNum ?? 0)|\(dto.chapterNum)|\(dto.verseNum)"
            if existingKeys.contains(key) { continue }
            existingKeys.insert(key)
            maxId += 1
            let assignedId = dto.id > 0 ? dto.id : maxId
            modelContext.insert(SDScriptureVerse(
                verseId: assignedId,
                scriptureId: dto.scriptureId,
                bookTitle: dto.bookTitle,
                chapterNum: dto.chapterNum,
                chapterTitle: dto.chapterTitle,
                verseNum: dto.verseNum,
                verseRef: dto.verseRef,
                sanskrit: dto.sanskrit,
                transliteration: dto.transliteration,
                translation: dto.translation,
                translationAlt: dto.translationAlt,
                translationSource: dto.translationSource,
                wordMeanings: dto.wordMeanings,
                commentary: dto.commentary,
                commentarySource: dto.commentarySource,
                isRead: dto.isRead,
                isBookmarked: dto.isBookmarked,
                readCount: dto.readCount,
                lastReadAt: dto.lastReadAt,
                cantoNum: dto.cantoNum,
                wordForWord: dto.wordForWord,
                puranicStory: dto.puranicStory,
                imagePrompt: dto.imagePrompt
            ))
        }
        try modelContext.save()
    }

    public func deleteScriptureVerses(scriptureId: String) throws {
        try modelContext.delete(
            model: SDScriptureVerse.self,
            where: #Predicate<SDScriptureVerse> { $0.scriptureId == scriptureId }
        )
        try modelContext.save()
    }

    // MARK: - Downloaded Scriptures

    public func getAllDownloadedScriptures() throws -> [DownloadedScriptureData] {
        let descriptor = FetchDescriptor<SDDownloadedScripture>(
            sortBy: [SortDescriptor(\.installedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func upsertDownloadedScripture(_ item: DownloadedScriptureData) throws {
        let sid = item.scriptureId
        var descriptor = FetchDescriptor<SDDownloadedScripture>(
            predicate: #Predicate<SDDownloadedScripture> { $0.scriptureId == sid }
        )
        descriptor.fetchLimit = 1
        if let existing = try modelContext.fetch(descriptor).first {
            existing.title = item.title
            existing.titleHi = item.titleHi
            existing.itemDescription = item.description
            existing.category = item.category
            existing.colorHex = item.colorHex
            existing.hubId = item.hubId
            existing.version = item.version
            existing.installedAt = item.installedAt
        } else {
            modelContext.insert(SDDownloadedScripture(
                scriptureId: item.scriptureId,
                title: item.title,
                titleHi: item.titleHi,
                itemDescription: item.description,
                category: item.category,
                colorHex: item.colorHex,
                hubId: item.hubId,
                version: item.version,
                installedAt: item.installedAt
            ))
        }
        try modelContext.save()
    }

    public func deleteDownloadedScripture(scriptureId: String) throws {
        try modelContext.delete(
            model: SDDownloadedScripture.self,
            where: #Predicate<SDDownloadedScripture> { $0.scriptureId == scriptureId }
        )
        try modelContext.save()
    }

    // MARK: - Purana Stories

    public func getPuranaStoryCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<SDPuranaStory>())
    }

    public func getAllPuranaStories() throws -> [PuranaStoryData] {
        let descriptor = FetchDescriptor<SDPuranaStory>(
            sortBy: [
                SortDescriptor(\.puranaId, order: .forward),
                SortDescriptor(\.storyNum, order: .forward)
            ]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getPuranaStories(puranaId: String) throws -> [PuranaStoryData] {
        let descriptor = FetchDescriptor<SDPuranaStory>(
            predicate: #Predicate<SDPuranaStory> { $0.puranaId == puranaId },
            sortBy: [SortDescriptor(\.storyNum, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getPuranaStory(id: Int64) throws -> PuranaStoryData? {
        var descriptor = FetchDescriptor<SDPuranaStory>(
            predicate: #Predicate<SDPuranaStory> { $0.storyId == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.toDTO()
    }

    public func insertPuranaStories(_ stories: [PuranaStoryData]) throws {
        let existing = try modelContext.fetch(FetchDescriptor<SDPuranaStory>())
        var maxId = existing.map(\.storyId).max() ?? 0
        var existingKeys = Set(existing.map { "\($0.puranaId)|\($0.storyNum)" })

        for dto in stories {
            let key = "\(dto.puranaId)|\(dto.storyNum)"
            if existingKeys.contains(key) { continue }
            existingKeys.insert(key)
            maxId += 1
            let assignedId = dto.id > 0 ? dto.id : maxId
            modelContext.insert(SDPuranaStory(
                storyId: assignedId,
                puranaId: dto.puranaId,
                puranaTitle: dto.puranaTitle,
                storyNum: dto.storyNum,
                title: dto.title,
                titleHi: dto.titleHi,
                summary: dto.summary,
                narrative: dto.narrative,
                teaching: dto.teaching,
                sourceRef: dto.sourceRef,
                deities: dto.deities,
                readingMinutes: dto.readingMinutes,
                isRead: dto.isRead,
                isBookmarked: dto.isBookmarked,
                lastReadAt: dto.lastReadAt
            ))
        }
        try modelContext.save()
    }

    public func setPuranaStoryRead(id: Int64, isRead: Bool, readAtMillis: Int64) throws {
        var descriptor = FetchDescriptor<SDPuranaStory>(
            predicate: #Predicate<SDPuranaStory> { $0.storyId == id }
        )
        descriptor.fetchLimit = 1
        if let model = try modelContext.fetch(descriptor).first {
            model.isRead = isRead
            if isRead { model.lastReadAt = readAtMillis }
            try modelContext.save()
        }
    }

    public func togglePuranaStoryBookmark(id: Int64) throws -> Bool {
        var descriptor = FetchDescriptor<SDPuranaStory>(
            predicate: #Predicate<SDPuranaStory> { $0.storyId == id }
        )
        descriptor.fetchLimit = 1
        guard let model = try modelContext.fetch(descriptor).first else { return false }
        model.isBookmarked.toggle()
        try modelContext.save()
        return model.isBookmarked
    }

    // MARK: - Sadhana Tasks & Completions

    public func getAllSadhanaTasks() throws -> [SadhanaTaskData] {
        let descriptor = FetchDescriptor<SDSadhanaTask>(
            sortBy: [SortDescriptor(\.sortOrder, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDTO() }
    }

    public func getSadhanaTask(id: Int64) throws -> SadhanaTaskData? {
        var descriptor = FetchDescriptor<SDSadhanaTask>(
            predicate: #Predicate<SDSadhanaTask> { $0.taskId == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.toDTO()
    }

    @discardableResult
    public func upsertSadhanaTask(_ task: SadhanaTaskData) throws -> SadhanaTaskData {
        if task.id > 0 {
            let targetTaskId = task.id
            var descriptor = FetchDescriptor<SDSadhanaTask>(
                predicate: #Predicate<SDSadhanaTask> { $0.taskId == targetTaskId }
            )
            descriptor.fetchLimit = 1
            if let existing = try modelContext.fetch(descriptor).first {
                existing.title = task.title
                existing.category = task.category
                existing.iconEmoji = task.iconEmoji
                existing.targetValue = task.targetValue
                existing.unit = task.unit
                existing.isDefault = task.isDefault
                existing.sortOrder = task.sortOrder
                existing.completionType = task.completionType
                try modelContext.save()
                return existing.toDTO()
            }
        }
        let maxId = try modelContext.fetch(FetchDescriptor<SDSadhanaTask>()).map(\.taskId).max() ?? 0
        let newId = task.id > 0 ? task.id : (maxId + 1)
        let model = SDSadhanaTask(
            taskId: newId,
            title: task.title,
            category: task.category,
            iconEmoji: task.iconEmoji,
            targetValue: task.targetValue,
            unit: task.unit,
            isDefault: task.isDefault,
            sortOrder: task.sortOrder,
            completionType: task.completionType
        )
        modelContext.insert(model)
        try modelContext.save()
        return model.toDTO()
    }

    public func insertDefaultSadhanaTasks(_ tasks: [SadhanaTaskData]) throws {
        let existing = try modelContext.fetch(FetchDescriptor<SDSadhanaTask>())
        guard existing.isEmpty else { return }
        for (idx, task) in tasks.enumerated() {
            modelContext.insert(SDSadhanaTask(
                taskId: Int64(idx + 1),
                title: task.title,
                category: task.category,
                iconEmoji: task.iconEmoji,
                targetValue: task.targetValue,
                unit: task.unit,
                isDefault: task.isDefault,
                sortOrder: task.sortOrder,
                completionType: task.completionType
            ))
        }
        try modelContext.save()
    }

    public func deleteSadhanaTask(id: Int64) throws {
        try modelContext.delete(model: SDSadhanaTask.self, where: #Predicate<SDSadhanaTask> { $0.taskId == id })
        try modelContext.delete(model: SDSadhanaCompletion.self, where: #Predicate<SDSadhanaCompletion> { $0.taskId == id })
        try modelContext.save()
    }

    public func getCompletionsForDate(_ dateStr: String) throws -> [Int64: Int] {
        let descriptor = FetchDescriptor<SDSadhanaCompletion>(
            predicate: #Predicate<SDSadhanaCompletion> { $0.dateStr == dateStr }
        )
        let items = try modelContext.fetch(descriptor)
        return Dictionary(uniqueKeysWithValues: items.map { ($0.taskId, $0.completedValue) })
    }

    public func getAllCompletedDateStrings(tasks: [SadhanaTaskData]) throws -> Set<String> {
        let targetMap = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0.targetValue) })
        let all = try modelContext.fetch(FetchDescriptor<SDSadhanaCompletion>())
        var result = Set<String>()
        for completion in all {
            if let target = targetMap[completion.taskId], completion.completedValue >= target {
                result.insert(completion.dateStr)
            }
        }
        return result
    }

    public func setCompletion(taskId: Int64, dateStr: String, completedValue: Int) throws {
        let key = "\(taskId)_\(dateStr)"
        var descriptor = FetchDescriptor<SDSadhanaCompletion>(
            predicate: #Predicate<SDSadhanaCompletion> { $0.completionKey == key }
        )
        descriptor.fetchLimit = 1
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)

        if completedValue <= 0 {
            if let existing = try modelContext.fetch(descriptor).first {
                modelContext.delete(existing)
            }
        } else if let existing = try modelContext.fetch(descriptor).first {
            existing.completedValue = completedValue
            existing.completedAtMillis = nowMillis
        } else {
            modelContext.insert(SDSadhanaCompletion(
                taskId: taskId,
                dateStr: dateStr,
                completedValue: completedValue,
                completedAtMillis: nowMillis
            ))
        }
        try modelContext.save()
    }

    // MARK: - Daily Verse Cache

    public func getCachedDailyVerse(dateKey: String) throws -> DailyVerse? {
        var descriptor = FetchDescriptor<SDDailyVerseCache>(
            predicate: #Predicate<SDDailyVerseCache> { $0.dateKey == dateKey }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.toDTO()
    }

    public func upsertDailyVerse(_ verse: DailyVerse) throws {
        let key = verse.dateKey
        var descriptor = FetchDescriptor<SDDailyVerseCache>(
            predicate: #Predicate<SDDailyVerseCache> { $0.dateKey == key }
        )
        descriptor.fetchLimit = 1
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)

        if let existing = try modelContext.fetch(descriptor).first {
            existing.verseId = verse.id
            existing.scriptureId = verse.scriptureId
            existing.scriptureTitle = verse.scriptureTitle
            existing.reference = verse.reference
            existing.canto = verse.canto
            existing.chapter = verse.chapter
            existing.verse = verse.verse
            existing.sanskrit = verse.sanskrit
            existing.transliteration = verse.transliteration
            existing.translation = verse.translation
            existing.reflection = verse.reflection
            existing.theme = verse.theme
            existing.locale = verse.locale
            existing.scheduled = verse.scheduled
            existing.fetchedAt = nowMillis
        } else {
            modelContext.insert(SDDailyVerseCache(from: verse, fetchedAt: nowMillis))
        }
        try modelContext.save()
    }

    // MARK: - User Data Cleanup (Sign Out / Account Deletion)

    public func clearUserActivityTables() throws {
        try modelContext.delete(model: SDStickyNote.self)
        try modelContext.delete(model: SDJapaSession.self)
        try modelContext.delete(model: SDReadingSession.self)
        try modelContext.delete(model: SDSadhanaCompletion.self)

        // Reset user progress flags on seeded scriptures and puranas
        for verse in try modelContext.fetch(FetchDescriptor<SDGitaVerse>()) where verse.isRead {
            verse.isRead = false
        }
        for verse in try modelContext.fetch(FetchDescriptor<SDScriptureVerse>())
        where verse.isRead || verse.isBookmarked || verse.readCount > 0 {
            verse.isRead = false
            verse.isBookmarked = false
            verse.readCount = 0
            verse.lastReadAt = nil
        }
        for story in try modelContext.fetch(FetchDescriptor<SDPuranaStory>()) where story.isRead || story.isBookmarked {
            story.isRead = false
            story.isBookmarked = false
            story.lastReadAt = nil
        }
        try modelContext.save()
    }
}
