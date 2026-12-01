import Foundation
import Observation

@MainActor
@Observable
public final class HomeViewModel {
    public var displayName: String = "Devotee"
    public var dailyVerse: DailyVerse? = nil
    public var todayEvents: [VaishnavaEventData] = []
    public var upcomingEvents: [VaishnavaEventData] = []
    public var stats: SadhanaStats = SadhanaStats()
    public var storyFeed: [StoryFeedItem] = []
    public var sadhanaProgress: [SadhanaTaskProgress] = []
    public var selectedCategoryFilter: String = "All"
    public var brahmaMuhurtaWindow: BrahmaMuhurtaWindow? = nil
    public var isLoading: Bool = true
    public var isRefreshing: Bool = false

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 4..<12: return "Suprabhat, \(displayName)"
        case 12..<17: return "Radhe Radhe, \(displayName)"
        default: return "Shubh Sandhya, \(displayName)"
        }
    }

    public var filteredFeed: [StoryFeedItem] {
        switch selectedCategoryFilter {
        case "Saved":
            return storyFeed.filter(\.isBookmarked)
        case "All":
            return storyFeed
        default:
            return storyFeed.filter {
                $0.puranaTitle.localizedCaseInsensitiveContains(selectedCategoryFilter)
                || $0.deities.contains { $0.localizedCaseInsensitiveContains(selectedCategoryFilter) }
            }
        }
    }

    public func loadHomeData(forceRefresh: Bool = false) async {
        if forceRefresh {
            isRefreshing = true
        } else if dailyVerse == nil {
            isLoading = true
        }

        // Resolve display name cleanly (Firebase profile -> onboarding name -> fallback)
        let onboardingName = container.preferencesStore.onboardingDisplayName
        if !onboardingName.isEmpty {
            displayName = onboardingName
        } else if let profile = try? await container.profileRepository.getUserProfile(),
                  !profile.spiritualName.isEmpty || !profile.fullName.isEmpty {
            displayName = profile.spiritualName.isEmpty ? profile.fullName : profile.spiritualName
        }

        let locale = container.preferencesStore.appLanguage.isEmpty ? "en" : container.preferencesStore.appLanguage

        async let verseTask = container.dailyVerseRepository.getDailyVerse(locale: locale, forceRefresh: forceRefresh)
        async let todayTask = container.calendarRepository.getEventsForDate(Date())
        async let upcomingTask = container.calendarRepository.getUpcomingEvents(limit: 5)
        async let statsTask = container.sadhanaStatsUseCase.computeStats()
        async let feedTask = container.storyFeedRepository.buildDailyFeed(limit: 25)
        async let sadhanaTask = container.sadhanaRepository.getDailyProgress()
        async let muhurtaTask = container.brahmaMuhurtaUseCase.getWindow()

        dailyVerse = await verseTask
        todayEvents = await todayTask
        upcomingEvents = await upcomingTask
        stats = await statsTask
        storyFeed = await feedTask
        sadhanaProgress = await sadhanaTask
        brahmaMuhurtaWindow = await muhurtaTask

        isLoading = false
        isRefreshing = false
    }

    public func toggleStoryBookmark(_ item: StoryFeedItem) async {
        let nextBookmarked = await container.puranaRepository.toggleBookmark(id: item.storyId)
        AnalyticsHelper.trackFeedBookmarkToggled(title: item.title, bookmarked: nextBookmarked)
        if let idx = storyFeed.firstIndex(where: { $0.id == item.id }) {
            let old = storyFeed[idx]
            storyFeed[idx] = StoryFeedItem(
                key: old.key,
                storyId: old.storyId,
                title: old.title,
                titleHi: old.titleHi,
                summary: old.summary,
                puranaTitle: old.puranaTitle,
                puranaColorHex: old.puranaColorHex,
                readingMinutes: old.readingMinutes,
                deities: old.deities,
                imageUrl: old.imageUrl,
                isBookmarked: nextBookmarked,
                source: old.source,
                cloudId: old.cloudId
            )
        }
    }

    public func toggleAppreciate(_ item: StoryFeedItem) {
        container.preferencesStore.toggleAppreciatedStory(item.storyId)
    }

    public func isAppreciated(_ item: StoryFeedItem) -> Bool {
        container.preferencesStore.appreciatedStoryIds.contains(item.storyId)
    }
}
