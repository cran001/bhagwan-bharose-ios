import Foundation
import SwiftData

// MARK: - 1. SDVaishnavaEvent

@Model
public final class SDVaishnavaEvent {
    @Attribute(.unique) public var eventId: Int64
    public var dateMillis: Int64
    public var eventName: String
    public var eventType: String
    public var eventDescription: String
    public var fastingGuidelines: String?
    public var paranaStartTimeMillis: Int64?
    public var paranaEndTimeMillis: Int64?
    public var detailsUrl: String?
    public var timeSlot: String?
    public var isMajorEvent: Bool

    public init(
        eventId: Int64,
        dateMillis: Int64,
        eventName: String,
        eventType: String,
        eventDescription: String,
        fastingGuidelines: String? = nil,
        paranaStartTimeMillis: Int64? = nil,
        paranaEndTimeMillis: Int64? = nil,
        detailsUrl: String? = nil,
        timeSlot: String? = nil,
        isMajorEvent: Bool = false
    ) {
        self.eventId = eventId
        self.dateMillis = dateMillis
        self.eventName = eventName
        self.eventType = eventType
        self.eventDescription = eventDescription
        self.fastingGuidelines = fastingGuidelines
        self.paranaStartTimeMillis = paranaStartTimeMillis
        self.paranaEndTimeMillis = paranaEndTimeMillis
        self.detailsUrl = detailsUrl
        self.timeSlot = timeSlot
        self.isMajorEvent = isMajorEvent
    }

    public func toDTO() -> VaishnavaEventData {
        VaishnavaEventData(
            id: eventId,
            dateMillis: dateMillis,
            eventName: eventName,
            eventType: eventType,
            description: eventDescription,
            fastingGuidelines: fastingGuidelines,
            paranaStartTimeMillis: paranaStartTimeMillis,
            paranaEndTimeMillis: paranaEndTimeMillis,
            detailsUrl: detailsUrl,
            timeSlot: timeSlot,
            isMajorEvent: isMajorEvent
        )
    }
}

// MARK: - 2. SDImageResource

@Model
public final class SDImageResource {
    @Attribute(.unique) public var resourceId: String
    public var title: String
    public var itemDescription: String?
    public var category: String
    public var tags: [String]
    public var imageUrl: String
    public var thumbnailUrl: String?
    public var smallUrl: String?
    public var mediumUrl: String?
    public var largeUrl: String?
    public var sourceName: String?
    public var sourceUrl: String?
    public var isFavorite: Bool
    public var dateAddedMillis: Int64
    public var lastViewedMillis: Int64?
    public var localPath: String?
    public var subCategory: String?
    public var subSubCategory: String?
    public var visibleDate: String?
    public var expiresOn: String?
    public var isSponsorAd: Bool
    public var isPremium: Bool
    public var authorId: String?
    public var categoryId: String?
    public var parentCategoryId: String?

    public init(from dto: ImageResourceData) {
        self.resourceId = dto.id
        self.title = dto.title
        self.itemDescription = dto.description
        self.category = dto.category
        self.tags = dto.tags
        self.imageUrl = dto.imageUrl
        self.thumbnailUrl = dto.thumbnailUrl
        self.smallUrl = dto.smallUrl
        self.mediumUrl = dto.mediumUrl
        self.largeUrl = dto.largeUrl
        self.sourceName = dto.sourceName
        self.sourceUrl = dto.sourceUrl
        self.isFavorite = dto.isFavorite
        self.dateAddedMillis = dto.dateAddedMillis
        self.lastViewedMillis = dto.lastViewedMillis
        self.localPath = dto.localPath
        self.subCategory = dto.subCategory
        self.subSubCategory = dto.subSubCategory
        self.visibleDate = dto.visibleDate
        self.expiresOn = dto.expiresOn
        self.isSponsorAd = dto.isSponsorAd
        self.isPremium = dto.isPremium
        self.authorId = dto.authorId
        self.categoryId = dto.categoryId
        self.parentCategoryId = dto.parentCategoryId
    }

    public func toDTO() -> ImageResourceData {
        ImageResourceData(
            id: resourceId,
            title: title,
            description: itemDescription,
            category: category,
            tags: tags,
            imageUrl: imageUrl,
            thumbnailUrl: thumbnailUrl,
            smallUrl: smallUrl,
            mediumUrl: mediumUrl,
            largeUrl: largeUrl,
            sourceName: sourceName,
            sourceUrl: sourceUrl,
            isFavorite: isFavorite,
            dateAddedMillis: dateAddedMillis,
            lastViewedMillis: lastViewedMillis,
            localPath: localPath,
            subCategory: subCategory,
            subSubCategory: subSubCategory,
            visibleDate: visibleDate,
            expiresOn: expiresOn,
            isSponsorAd: isSponsorAd,
            isPremium: isPremium,
            authorId: authorId,
            categoryId: categoryId,
            parentCategoryId: parentCategoryId
        )
    }
}

// MARK: - 3. SDStickyNote

@Model
public final class SDStickyNote {
    @Attribute(.unique) public var noteId: Int64
    public var title: String
    public var content: String
    public var color: String
    public var createdAtMillis: Int64
    public var updatedAtMillis: Int64
    public var isPinned: Bool
    public var position: Int
    public var tags: [String]

    public init(
        noteId: Int64,
        title: String,
        content: String,
        color: String = "#FFF9C4",
        createdAtMillis: Int64,
        updatedAtMillis: Int64,
        isPinned: Bool = false,
        position: Int = 0,
        tags: [String] = []
    ) {
        self.noteId = noteId
        self.title = title
        self.content = content
        self.color = color
        self.createdAtMillis = createdAtMillis
        self.updatedAtMillis = updatedAtMillis
        self.isPinned = isPinned
        self.position = position
        self.tags = tags
    }

    public func toDTO() -> StickyNoteData {
        StickyNoteData(
            id: noteId,
            title: title,
            content: content,
            color: color,
            createdAtMillis: createdAtMillis,
            updatedAtMillis: updatedAtMillis,
            isPinned: isPinned,
            position: position,
            tags: tags
        )
    }
}

// MARK: - 4. SDJapaSession

@Model
public final class SDJapaSession {
    @Attribute(.unique) public var sessionId: Int64
    public var rounds: Int
    public var beadsRemaining: Int
    public var totalBeadsChanted: Int
    public var timestamp: Int64
    public var durationMillis: Int64
    public var mood: String?

    public init(
        sessionId: Int64,
        rounds: Int,
        beadsRemaining: Int = 0,
        totalBeadsChanted: Int,
        timestamp: Int64,
        durationMillis: Int64 = 0,
        mood: String? = nil
    ) {
        self.sessionId = sessionId
        self.rounds = rounds
        self.beadsRemaining = beadsRemaining
        self.totalBeadsChanted = totalBeadsChanted
        self.timestamp = timestamp
        self.durationMillis = durationMillis
        self.mood = mood
    }

    public func toDTO() -> JapaSessionData {
        JapaSessionData(
            id: sessionId,
            rounds: rounds,
            beadsRemaining: beadsRemaining,
            totalBeadsChanted: totalBeadsChanted,
            timestamp: timestamp,
            durationMillis: durationMillis,
            mood: mood
        )
    }
}

// MARK: - 5. SDGitaVerse

@Model
public final class SDGitaVerse {
    @Attribute(.unique) public var verseId: Int
    public var chapter: Int
    public var verseNum: Int
    public var sanskrit: String
    public var transliteration: String
    public var translation: String
    public var wordMeanings: String
    public var purportSummary: String
    public var chapterName: String
    public var source: String
    public var isRead: Bool

    public init(
        verseId: Int,
        chapter: Int,
        verseNum: Int,
        sanskrit: String,
        transliteration: String,
        translation: String,
        wordMeanings: String,
        purportSummary: String,
        chapterName: String,
        source: String = "vedabase",
        isRead: Bool = false
    ) {
        self.verseId = verseId
        self.chapter = chapter
        self.verseNum = verseNum
        self.sanskrit = sanskrit
        self.transliteration = transliteration
        self.translation = translation
        self.wordMeanings = wordMeanings
        self.purportSummary = purportSummary
        self.chapterName = chapterName
        self.source = source
        self.isRead = isRead
    }

    public func toDTO() -> GitaVerseData {
        GitaVerseData(
            id: verseId,
            chapter: chapter,
            verseNum: verseNum,
            sanskrit: sanskrit,
            transliteration: transliteration,
            translation: translation,
            wordMeanings: wordMeanings,
            purportSummary: purportSummary,
            chapterName: chapterName,
            source: source,
            isRead: isRead
        )
    }
}

// MARK: - 6. SDScriptureVerse

@Model
public final class SDScriptureVerse {
    @Attribute(.unique) public var verseId: Int64
    public var scriptureId: String
    public var bookTitle: String
    public var chapterNum: Int
    public var chapterTitle: String
    public var verseNum: Int
    public var verseRef: String
    public var sanskrit: String
    public var transliteration: String
    public var translation: String
    public var translationAlt: String?
    public var translationSource: String
    public var wordMeanings: String?
    public var commentary: String?
    public var commentarySource: String?
    public var isRead: Bool
    public var isBookmarked: Bool
    public var readCount: Int
    public var lastReadAt: Int64?
    public var cantoNum: Int?
    public var wordForWord: String?
    public var puranicStory: String?
    public var imagePrompt: String?

    public init(
        verseId: Int64,
        scriptureId: String,
        bookTitle: String,
        chapterNum: Int,
        chapterTitle: String,
        verseNum: Int,
        verseRef: String,
        sanskrit: String,
        transliteration: String,
        translation: String,
        translationAlt: String? = nil,
        translationSource: String = "Public Domain",
        wordMeanings: String? = nil,
        commentary: String? = nil,
        commentarySource: String? = nil,
        isRead: Bool = false,
        isBookmarked: Bool = false,
        readCount: Int = 0,
        lastReadAt: Int64? = nil,
        cantoNum: Int? = nil,
        wordForWord: String? = nil,
        puranicStory: String? = nil,
        imagePrompt: String? = nil
    ) {
        self.verseId = verseId
        self.scriptureId = scriptureId
        self.bookTitle = bookTitle
        self.chapterNum = chapterNum
        self.chapterTitle = chapterTitle
        self.verseNum = verseNum
        self.verseRef = verseRef
        self.sanskrit = sanskrit
        self.transliteration = transliteration
        self.translation = translation
        self.translationAlt = translationAlt
        self.translationSource = translationSource
        self.wordMeanings = wordMeanings
        self.commentary = commentary
        self.commentarySource = commentarySource
        self.isRead = isRead
        self.isBookmarked = isBookmarked
        self.readCount = readCount
        self.lastReadAt = lastReadAt
        self.cantoNum = cantoNum
        self.wordForWord = wordForWord
        self.puranicStory = puranicStory
        self.imagePrompt = imagePrompt
    }

    public func toDTO() -> ScriptureVerseData {
        ScriptureVerseData(
            id: verseId,
            scriptureId: scriptureId,
            bookTitle: bookTitle,
            chapterNum: chapterNum,
            chapterTitle: chapterTitle,
            verseNum: verseNum,
            verseRef: verseRef,
            sanskrit: sanskrit,
            transliteration: transliteration,
            translation: translation,
            translationAlt: translationAlt,
            translationSource: translationSource,
            wordMeanings: wordMeanings,
            commentary: commentary,
            commentarySource: commentarySource,
            isRead: isRead,
            isBookmarked: isBookmarked,
            readCount: readCount,
            lastReadAt: lastReadAt,
            cantoNum: cantoNum,
            wordForWord: wordForWord,
            puranicStory: puranicStory,
            imagePrompt: imagePrompt
        )
    }
}

// MARK: - 7. SDReadingSession

@Model
public final class SDReadingSession {
    @Attribute(.unique) public var sessionId: Int64
    public var scriptureId: String
    public var startTimeMillis: Int64
    public var durationSeconds: Int64

    public init(
        sessionId: Int64,
        scriptureId: String,
        startTimeMillis: Int64,
        durationSeconds: Int64
    ) {
        self.sessionId = sessionId
        self.scriptureId = scriptureId
        self.startTimeMillis = startTimeMillis
        self.durationSeconds = durationSeconds
    }

    public func toDTO() -> ReadingSessionData {
        ReadingSessionData(
            id: sessionId,
            scriptureId: scriptureId,
            startTimeMillis: startTimeMillis,
            durationSeconds: durationSeconds
        )
    }
}

// MARK: - 8. SDPuranaStory

@Model
public final class SDPuranaStory {
    @Attribute(.unique) public var storyId: Int64
    public var puranaId: String
    public var puranaTitle: String
    public var storyNum: Int
    public var title: String
    public var titleHi: String?
    public var summary: String
    public var narrative: String
    public var teaching: String
    public var sourceRef: String
    public var deities: String
    public var readingMinutes: Int
    public var isRead: Bool
    public var isBookmarked: Bool
    public var lastReadAt: Int64?

    public init(
        storyId: Int64,
        puranaId: String,
        puranaTitle: String,
        storyNum: Int,
        title: String,
        titleHi: String? = nil,
        summary: String,
        narrative: String,
        teaching: String,
        sourceRef: String,
        deities: String,
        readingMinutes: Int = 5,
        isRead: Bool = false,
        isBookmarked: Bool = false,
        lastReadAt: Int64? = nil
    ) {
        self.storyId = storyId
        self.puranaId = puranaId
        self.puranaTitle = puranaTitle
        self.storyNum = storyNum
        self.title = title
        self.titleHi = titleHi
        self.summary = summary
        self.narrative = narrative
        self.teaching = teaching
        self.sourceRef = sourceRef
        self.deities = deities
        self.readingMinutes = readingMinutes
        self.isRead = isRead
        self.isBookmarked = isBookmarked
        self.lastReadAt = lastReadAt
    }

    public func toDTO() -> PuranaStoryData {
        PuranaStoryData(
            id: storyId,
            puranaId: puranaId,
            puranaTitle: puranaTitle,
            storyNum: storyNum,
            title: title,
            titleHi: titleHi,
            summary: summary,
            narrative: narrative,
            teaching: teaching,
            sourceRef: sourceRef,
            deities: deities,
            readingMinutes: readingMinutes,
            isRead: isRead,
            isBookmarked: isBookmarked,
            lastReadAt: lastReadAt
        )
    }
}

// MARK: - 9. SDDownloadedScripture

@Model
public final class SDDownloadedScripture {
    @Attribute(.unique) public var scriptureId: String
    public var title: String
    public var titleHi: String?
    public var itemDescription: String?
    public var category: String?
    public var colorHex: String?
    public var hubId: String?
    public var version: Int
    public var installedAt: Int64

    public init(
        scriptureId: String,
        title: String,
        titleHi: String? = nil,
        itemDescription: String? = nil,
        category: String? = nil,
        colorHex: String? = nil,
        hubId: String? = nil,
        version: Int = 1,
        installedAt: Int64
    ) {
        self.scriptureId = scriptureId
        self.title = title
        self.titleHi = titleHi
        self.itemDescription = itemDescription
        self.category = category
        self.colorHex = colorHex
        self.hubId = hubId
        self.version = version
        self.installedAt = installedAt
    }

    public func toDTO() -> DownloadedScriptureData {
        DownloadedScriptureData(
            scriptureId: scriptureId,
            title: title,
            titleHi: titleHi,
            description: itemDescription,
            category: category,
            colorHex: colorHex,
            hubId: hubId,
            version: version,
            installedAt: installedAt
        )
    }
}

// MARK: - 10. SDSadhanaTask

@Model
public final class SDSadhanaTask {
    @Attribute(.unique) public var taskId: Int64
    public var title: String
    public var category: String
    public var iconEmoji: String
    public var targetValue: Int
    public var unit: String
    public var isDefault: Bool
    public var sortOrder: Int
    public var completionType: String

    public init(
        taskId: Int64,
        title: String,
        category: String,
        iconEmoji: String,
        targetValue: Int = 1,
        unit: String = "times",
        isDefault: Bool = false,
        sortOrder: Int = 0,
        completionType: String = SadhanaCompletionType.toggle
    ) {
        self.taskId = taskId
        self.title = title
        self.category = category
        self.iconEmoji = iconEmoji
        self.targetValue = targetValue
        self.unit = unit
        self.isDefault = isDefault
        self.sortOrder = sortOrder
        self.completionType = completionType
    }

    public func toDTO() -> SadhanaTaskData {
        SadhanaTaskData(
            id: taskId,
            title: title,
            category: category,
            iconEmoji: iconEmoji,
            targetValue: targetValue,
            unit: unit,
            isDefault: isDefault,
            sortOrder: sortOrder,
            completionType: completionType
        )
    }
}

// MARK: - 11. SDSadhanaCompletion

@Model
public final class SDSadhanaCompletion {
    @Attribute(.unique) public var completionKey: String // "\(taskId)_\(dateStr)"
    public var taskId: Int64
    public var dateStr: String
    public var completedValue: Int
    public var completedAtMillis: Int64

    public init(
        taskId: Int64,
        dateStr: String,
        completedValue: Int,
        completedAtMillis: Int64
    ) {
        self.completionKey = "\(taskId)_\(dateStr)"
        self.taskId = taskId
        self.dateStr = dateStr
        self.completedValue = completedValue
        self.completedAtMillis = completedAtMillis
    }
}

// MARK: - 12. SDDailyVerseCache

@Model
public final class SDDailyVerseCache {
    @Attribute(.unique) public var dateKey: String
    public var verseId: String
    public var scriptureId: String
    public var scriptureTitle: String
    public var reference: String
    public var canto: Int?
    public var chapter: Int
    public var verse: Int
    public var sanskrit: String
    public var transliteration: String
    public var translation: String
    public var reflection: String
    public var theme: String
    public var locale: String
    public var scheduled: Bool
    public var fetchedAt: Int64

    public init(from dto: DailyVerse, fetchedAt: Int64) {
        self.dateKey = dto.dateKey
        self.verseId = dto.id
        self.scriptureId = dto.scriptureId
        self.scriptureTitle = dto.scriptureTitle
        self.reference = dto.reference
        self.canto = dto.canto
        self.chapter = dto.chapter
        self.verse = dto.verse
        self.sanskrit = dto.sanskrit
        self.transliteration = dto.transliteration
        self.translation = dto.translation
        self.reflection = dto.reflection
        self.theme = dto.theme
        self.locale = dto.locale
        self.scheduled = dto.scheduled
        self.fetchedAt = fetchedAt
    }

    public func toDTO() -> DailyVerse {
        DailyVerse(
            id: verseId,
            dateKey: dateKey,
            scriptureId: scriptureId,
            scriptureTitle: scriptureTitle,
            reference: reference,
            canto: canto,
            chapter: chapter,
            verse: verse,
            sanskrit: sanskrit,
            transliteration: transliteration,
            translation: translation,
            reflection: reflection,
            theme: theme,
            locale: locale,
            scheduled: scheduled
        )
    }
}
