import Foundation

// MARK: - Geographic Location

public struct Location: Sendable, Equatable, Codable {
    public let latitude: Double
    public let longitude: Double
    public let timezone: String

    public init(latitude: Double, longitude: Double, timezone: String) {
        self.latitude = latitude
        self.longitude = longitude
        self.timezone = timezone
    }
}

// MARK: - Calendar & Events

public struct VaishnavaEventData: Sendable, Identifiable, Equatable, Hashable {
    public var id: Int64
    public var dateMillis: Int64
    public var eventName: String
    public var eventType: String
    public var description: String
    public var fastingGuidelines: String?
    public var paranaStartTimeMillis: Int64?
    public var paranaEndTimeMillis: Int64?
    public var detailsUrl: String?
    public var timeSlot: String?
    public var isMajorEvent: Bool

    public init(
        id: Int64 = 0,
        dateMillis: Int64,
        eventName: String,
        eventType: String,
        description: String,
        fastingGuidelines: String? = nil,
        paranaStartTimeMillis: Int64? = nil,
        paranaEndTimeMillis: Int64? = nil,
        detailsUrl: String? = nil,
        timeSlot: String? = nil,
        isMajorEvent: Bool = false
    ) {
        self.id = id
        self.dateMillis = dateMillis
        self.eventName = eventName
        self.eventType = eventType
        self.description = description
        self.fastingGuidelines = fastingGuidelines
        self.paranaStartTimeMillis = paranaStartTimeMillis
        self.paranaEndTimeMillis = paranaEndTimeMillis
        self.detailsUrl = detailsUrl
        self.timeSlot = timeSlot
        self.isMajorEvent = isMajorEvent
    }
}

public struct JsonVaishnavaEvent: Codable, Sendable {
    public let eventName: String
    public let eventType: String
    public let date: String
    public let description: String
    public let fastingGuidelines: String?
    public let paranaDate: String?
    public let paranaStartTime: String?
    public let paranaEndTime: String?
    public let detailsUrl: String?
    public let isMajorEvent: Bool
    public let timeSlot: String?
}

public struct IpApiResponse: Codable, Sendable {
    public let latitude: Double
    public let longitude: Double
    public let utc_offset: String
    public let timezone: String

    public var offsetSeconds: Int {
        let trimmed = utc_offset.trimmingCharacters(in: .whitespacesAndNewlines)
        let sign = trimmed.hasPrefix("-") ? -1 : 1
        let cleaned = trimmed.replacingOccurrences(of: "+", with: "").replacingOccurrences(of: "-", with: "")
        guard cleaned.count >= 4 else { return 0 }
        let hoursStr = String(cleaned.prefix(2))
        let minsStr = String(cleaned.dropFirst(2).prefix(2))
        let hours = Int(hoursStr) ?? 0
        let mins = Int(minsStr) ?? 0
        return sign * (hours * 3600 + mins * 60)
    }
}

public struct CalendarZone: Codable, Sendable {
    public let title: String
    public let pb: String
    public let dir: String
}

public struct CalendarLocation: Codable, Sendable {
    public let title: String
    public let coordinates: String
    public let timezone: String
    public let option: String
    public let file: String
}

public struct LiveCalendarEventItem: Codable, Sendable {
    public let title: String
    public let link: String?
}

public struct LiveCalendarDay: Codable, Sendable {
    public let date: String
    public let tithi: String
    public let link: String?
    public let events: [LiveCalendarEventItem]

    public init(date: String, tithi: String, link: String? = nil, events: [LiveCalendarEventItem] = []) {
        self.date = date
        self.tithi = tithi
        self.link = link
        self.events = events
    }
}

// MARK: - Wallpapers & Images

public struct ApiWallpaper: Codable, Sendable {
    public let id: String
    public let title: String?
    public let name: String?
    public let contentType: String?
    public let originalUrl: String?
    public let thumbnailUrl: String?
    public let smallUrl: String?
    public let mediumUrl: String?
    public let largeUrl: String?
    public let publicId: String?
    public let visibleDate: String?
    public let expiresOn: String?
    public let isSponsor: Bool?
    public let isActive: Bool?
    public let createdAt: String?
    public let categoryId: String?
    public let categoryName: String?
    public let categoryLevel: Int?
    public let parentCategoryId: String?
    public let parentCategoryName: String?

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case name
        case contentType = "content_type"
        case originalUrl = "original_url"
        case thumbnailUrl = "thumbnail_url"
        case smallUrl = "small_url"
        case mediumUrl = "medium_url"
        case largeUrl = "large_url"
        case publicId = "public_id"
        case visibleDate = "visible_date"
        case expiresOn = "expires_on"
        case isSponsor = "is_sponsor"
        case isActive = "is_active"
        case createdAt = "created_at"
        case categoryId = "category_id"
        case categoryName = "category_name"
        case categoryLevel = "category_level"
        case parentCategoryId = "parent_category_id"
        case parentCategoryName = "parent_category_name"
    }

    public func toImageResource(nowMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) -> ImageResourceData {
        let resolvedTitle = [title, name, categoryName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? "Darshan"

        return ImageResourceData(
            id: id,
            title: resolvedTitle,
            description: name,
            category: categoryName ?? "Uncategorized",
            tags: [contentType, parentCategoryName].compactMap { $0 },
            imageUrl: originalUrl ?? "",
            thumbnailUrl: thumbnailUrl ?? originalUrl ?? "",
            smallUrl: smallUrl,
            mediumUrl: mediumUrl,
            largeUrl: largeUrl,
            sourceName: "Vraja Content Hub",
            sourceUrl: nil,
            isFavorite: false,
            dateAddedMillis: nowMillis,
            lastViewedMillis: nil,
            localPath: nil,
            subCategory: parentCategoryName,
            subSubCategory: nil,
            visibleDate: visibleDate,
            expiresOn: expiresOn,
            isSponsorAd: isSponsor ?? false,
            isPremium: false,
            authorId: nil,
            categoryId: categoryId,
            parentCategoryId: parentCategoryId
        )
    }
}

public struct ApiWallpaperCategory: Codable, Sendable {
    public let id: String?
    public let name: String?
    public let parentId: String?
    public let parentCategoryId: String?
    public let imageCount: Int?
    public let activeWallpaperCount: Int?
    public let isActive: Bool?
    public let isSelectable: Bool?
    public let sortOrder: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case parentId = "parent_id"
        case parentCategoryId = "parent_category_id"
        case imageCount = "image_count"
        case activeWallpaperCount = "active_wallpaper_count"
        case isActive = "is_active"
        case isSelectable = "is_selectable"
        case sortOrder = "sort_order"
    }

    public func toWallpaperCategory() -> WallpaperCategory? {
        if isActive == false { return nil }
        guard let resolvedId = id?.trimmingCharacters(in: .whitespacesAndNewlines), !resolvedId.isEmpty,
              let resolvedName = name?.trimmingCharacters(in: .whitespacesAndNewlines), !resolvedName.isEmpty
        else { return nil }

        let resolvedParentId = [parentId, parentCategoryId]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }

        return WallpaperCategory(
            id: resolvedId,
            name: resolvedName,
            parentId: resolvedParentId,
            imageCount: activeWallpaperCount ?? imageCount ?? 0,
            isSelectable: isSelectable ?? true,
            sortOrder: sortOrder ?? 0
        )
    }
}

public struct ImageResourceData: Sendable, Identifiable, Equatable, Hashable {
    public let id: String
    public let title: String
    public let description: String?
    public let category: String
    public let tags: [String]
    public let imageUrl: String
    public let thumbnailUrl: String?
    public let smallUrl: String?
    public let mediumUrl: String?
    public let largeUrl: String?
    public let sourceName: String?
    public let sourceUrl: String?
    public var isFavorite: Bool
    public let dateAddedMillis: Int64
    public let lastViewedMillis: Int64?
    public var localPath: String?
    public let subCategory: String?
    public let subSubCategory: String?
    public let visibleDate: String?
    public let expiresOn: String?
    public let isSponsorAd: Bool
    public let isPremium: Bool
    public let authorId: String?
    public let categoryId: String?
    public let parentCategoryId: String?

    public func optimalImageUrl(maxWidthPixels: Int = 1170) -> String {
        if maxWidthPixels <= 720 {
            return smallUrl ?? mediumUrl ?? imageUrl
        } else if maxWidthPixels <= 1080 {
            return mediumUrl ?? imageUrl
        } else {
            return largeUrl ?? imageUrl
        }
    }
}

// MARK: - Quotes, Japa, Sticky Notes, Sadhana, Scriptures, Puranas

public struct Quote: Codable, Sendable, Identifiable, Equatable {
    public let id: Int
    public let text: String
    public let source: String

    public init(id: Int, text: String, source: String) {
        self.id = id
        self.text = text
        self.source = source
    }
}

public struct JapaSessionData: Sendable, Identifiable, Equatable {
    public let id: Int64
    public let rounds: Int
    public let beadsRemaining: Int
    public let totalBeadsChanted: Int
    public let timestamp: Int64
    public let durationMillis: Int64
    public let mood: String?

    public init(
        id: Int64 = 0,
        rounds: Int,
        beadsRemaining: Int = 0,
        totalBeadsChanted: Int,
        timestamp: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        durationMillis: Int64 = 0,
        mood: String? = nil
    ) {
        self.id = id
        self.rounds = rounds
        self.beadsRemaining = beadsRemaining
        self.totalBeadsChanted = totalBeadsChanted
        self.timestamp = timestamp
        self.durationMillis = durationMillis
        self.mood = mood
    }
}

public struct StickyNoteData: Sendable, Identifiable, Equatable, Hashable {
    public let id: Int64
    public var title: String
    public var content: String
    public var color: String
    public let createdAtMillis: Int64
    public var updatedAtMillis: Int64
    public var isPinned: Bool
    public var position: Int
    public var tags: [String]

    public init(
        id: Int64 = 0,
        title: String,
        content: String,
        color: String = "#FFF9C4",
        createdAtMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        updatedAtMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        isPinned: Bool = false,
        position: Int = 0,
        tags: [String] = []
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.color = color
        self.createdAtMillis = createdAtMillis
        self.updatedAtMillis = updatedAtMillis
        self.isPinned = isPinned
        self.position = position
        self.tags = tags
    }
}

public enum SadhanaCompletionType {
    public static let toggle = "TOGGLE"
    public static let measuredJapa = "MEASURED_JAPA"
    public static let measuredReading = "MEASURED_READING"
}

public struct SadhanaTaskData: Sendable, Identifiable, Equatable, Hashable {
    public let id: Int64
    public let title: String
    public let category: String
    public let iconEmoji: String
    public let targetValue: Int
    public let unit: String
    public let isDefault: Bool
    public let sortOrder: Int
    public let completionType: String

    public init(
        id: Int64 = 0,
        title: String,
        category: String,
        iconEmoji: String,
        targetValue: Int = 1,
        unit: String = "times",
        isDefault: Bool = false,
        sortOrder: Int = 0,
        completionType: String = SadhanaCompletionType.toggle
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.iconEmoji = iconEmoji
        self.targetValue = targetValue
        self.unit = unit
        self.isDefault = isDefault
        self.sortOrder = sortOrder
        self.completionType = completionType
    }
}

public struct SadhanaTaskProgress: Sendable, Identifiable, Equatable {
    public var id: Int64 { task.id }
    public let task: SadhanaTaskData
    public let completedValue: Int

    public init(task: SadhanaTaskData, completedValue: Int) {
        self.task = task
        self.completedValue = completedValue
    }

    public var isCompleted: Bool {
        completedValue >= task.targetValue
    }

    public var progressFraction: Double {
        guard task.targetValue > 0 else { return 0 }
        return min(1.0, Double(completedValue) / Double(task.targetValue))
    }
}

public struct ReadingSessionData: Sendable, Identifiable, Equatable {
    public let id: Int64
    public let scriptureId: String
    public let startTimeMillis: Int64
    public let durationSeconds: Int64

    public init(id: Int64 = 0, scriptureId: String, startTimeMillis: Int64, durationSeconds: Int64) {
        self.id = id
        self.scriptureId = scriptureId
        self.startTimeMillis = startTimeMillis
        self.durationSeconds = durationSeconds
    }
}

public struct GitaVerseData: Sendable, Identifiable, Equatable {
    public let id: Int
    public let chapter: Int
    public let verseNum: Int
    public let sanskrit: String
    public let transliteration: String
    public let translation: String
    public let wordMeanings: String
    public let purportSummary: String
    public let chapterName: String
    public let source: String
    public var isRead: Bool
}

public struct ScriptureVerseData: Sendable, Identifiable, Equatable, Hashable {
    public let id: Int64
    public let scriptureId: String
    public let bookTitle: String
    public let chapterNum: Int
    public let chapterTitle: String
    public let verseNum: Int
    public let verseRef: String
    public let sanskrit: String
    public let transliteration: String
    public let translation: String
    public let translationAlt: String?
    public let translationSource: String
    public let wordMeanings: String?
    public let commentary: String?
    public let commentarySource: String?
    public var isRead: Bool
    public var isBookmarked: Bool
    public var readCount: Int
    public var lastReadAt: Int64?
    public let cantoNum: Int?
    public let wordForWord: String?
    public let puranicStory: String?
    public let imagePrompt: String?
}

public struct PuranaStoryData: Sendable, Identifiable, Equatable, Hashable {
    public let id: Int64
    public let puranaId: String
    public let puranaTitle: String
    public let storyNum: Int
    public let title: String
    public let titleHi: String?
    public let summary: String
    public let narrative: String
    public let teaching: String
    public let sourceRef: String
    public let deities: String
    public let readingMinutes: Int
    public var isRead: Bool
    public var isBookmarked: Bool
    public var lastReadAt: Int64?
}

public struct DownloadedScriptureData: Sendable, Identifiable, Equatable {
    public var id: String { scriptureId }
    public let scriptureId: String
    public let title: String
    public let titleHi: String?
    public let description: String?
    public let category: String?
    public let colorHex: String?
    public let hubId: String?
    public let version: Int
    public let installedAt: Int64
}

public struct HubScripture: Sendable, Identifiable, Equatable {
    public let id: String
    public let title: String
    public let titleHi: String?
    public let description: String?
    public let category: String?
    public let colorHex: String?
    public let verseCount: Int
    public let version: Int
    public let refPrefix: String?
    public let hasCantos: Bool
}

public struct DailyVerse: Sendable, Equatable {
    public let id: String
    public let dateKey: String
    public let scriptureId: String
    public let scriptureTitle: String
    public let reference: String
    public let canto: Int?
    public let chapter: Int
    public let verse: Int
    public let sanskrit: String
    public let transliteration: String
    public let translation: String
    public let reflection: String
    public let theme: String
    public let locale: String
    public let scheduled: Bool
}
