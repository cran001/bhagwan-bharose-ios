import Foundation
import Observation

public enum MainTab: Int, Hashable, CaseIterable, Sendable {
    case home = 0
    case calendar = 1
    case scriptures = 2
    case profile = 3
}

public enum AppRoute: Hashable, Sendable {
    case languageSelection
    case profileSetup
    case eventDetail(kind: String, id: String)
    case scriptureCanto(scriptureId: String)
    case scriptureChapter(scriptureId: String, cantoNum: Int?)
    case verseIndex(scriptureId: String, cantoNum: Int?, chapterNum: Int)
    case verseReader(scriptureId: String, chapterNum: Int)
    case verseSwipeReader(scriptureId: String, initialVerseId: Int64)
    case gitaReader(chapter: Int, initialVerseIndex: Int)
    case attribution
    case puranaLibrary
    case puranaStoryList(puranaId: String)
    case puranaStoryReader(storyId: Int64)
    case krishnaNames108
    case sadhanaPaths
    case sadhanaTodo
    case japaCounter
    case shantiNow
    case stickyNotes
    case noteEditor(noteId: Int64?)
    case vrajaGallery(selectionMode: String?)
    case wallpaperDetail(wallpaperId: String)
    case statsDetail(statsType: StatsType)
    case settings
    case reminders
    case changePhone
    case legal(title: String, url: String)
    case openSourceLicenses
}

public enum StatsType: String, Hashable, Sendable, CaseIterable {
    case japaRounds = "JAPA_ROUNDS"
    case streak = "STREAK"
    case readingChapters = "READING_CHAPTERS"

    public static func fromRoute(_ value: String) -> StatsType {
        StatsType(rawValue: value) ?? .japaRounds
    }
}

@MainActor
@Observable
public final class AppRouter {
    public var selectedTab: MainTab = .home
    public var homePath: [AppRoute] = []
    public var calendarPath: [AppRoute] = []
    public var scripturesPath: [AppRoute] = []
    public var profilePath: [AppRoute] = []

    public var isDrawerPresented: Bool = false
    public var fullScreenShantiMode: MeditateMode? = nil
    public var pendingDeepLinkDestination: String? = nil

    public init() {}

    public func push(_ route: AppRoute, on tab: MainTab? = nil) {
        let targetTab = tab ?? selectedTab
        switch targetTab {
        case .home: homePath.append(route)
        case .calendar: calendarPath.append(route)
        case .scriptures: scripturesPath.append(route)
        case .profile: profilePath.append(route)
        }
    }

    public func pop(on tab: MainTab? = nil) {
        let targetTab = tab ?? selectedTab
        switch targetTab {
        case .home:
            if !homePath.isEmpty { homePath.removeLast() }
        case .calendar:
            if !calendarPath.isEmpty { calendarPath.removeLast() }
        case .scriptures:
            if !scripturesPath.isEmpty { scripturesPath.removeLast() }
        case .profile:
            if !profilePath.isEmpty { profilePath.removeLast() }
        }
    }

    public func popAll() {
        homePath.removeAll()
        calendarPath.removeAll()
        scripturesPath.removeAll()
        profilePath.removeAll()
    }

    public func handleDeepLink(_ urlOrDestination: String) {
        let normalized = urlOrDestination
            .replacingOccurrences(of: "bhagwanbharose://", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        switch normalized {
        case "calendar", "vraja_calendar_screen":
            selectedTab = .calendar
            calendarPath.removeAll()
        case "japa", "japa_counter":
            fullScreenShantiMode = .japa
        case "shanti", "shanti_now_screen":
            fullScreenShantiMode = .guided
        case "sticky_notes", "sticky_notes_screen":
            selectedTab = .home
            push(.stickyNotes, on: .home)
        case "scriptures":
            selectedTab = .scriptures
            scripturesPath.removeAll()
        default:
            break
        }
    }
}

public enum MeditateMode: String, Hashable, Sendable {
    case japa
    case guided
}
