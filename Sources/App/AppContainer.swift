import FirebaseAuth
import FirebaseFirestore
import Foundation
import Observation

@MainActor
@Observable
public final class AppContainer {
    public let preferencesStore: UserPreferencesStore
    public let router: AppRouter
    public let networkMonitor: NetworkMonitor
    public let locationService: LocationService

    // Network
    public let apiClient: APIClient
    public let contentHubService: ContentHubService
    public let calendarAPIService: CalendarAPIService
    public let ipAPIService: IpAPIService

    // Firebase
    public let remoteConfigRepository: RemoteConfigRepository
    public let deviceTokenRepository: DeviceTokenRepository
    public let authRepository: AuthRepository
    public let profileRepository: ProfileRepository

    // Reactive auth state
    public private(set) var currentUserId: String?
    public private(set) var isSignedIn: Bool = false
    private var authStateHandle: AuthStateDidChangeListenerHandle?

    // Persistence & Repositories (attached in Milestone 3)
    public let persistenceController: PersistenceController
    public let imageCacheManager: ImageCacheManager
    public let databaseSeeder: DatabaseSeeder
    public let jsonCalendarDataSource: JsonCalendarDataSource
    public let liveCalendarDataSource: LiveCalendarDataSource
    public let contentHubEventsDataSource: ContentHubEventsDataSource
    public let calendarSyncRepository: CalendarSyncRepository
    public let calendarRepository: CalendarRepository
    public let dailyVerseRepository: DailyVerseRepository
    public let quoteRepository: QuoteRepository
    public let imageRepository: ImageRepository
    public let japaCloudSyncRepository: JapaCloudSyncRepository
    public let japaRepository: JapaRepository
    public let scriptureRepository: ScriptureRepository
    public let scriptureHubRepository: ScriptureHubRepository
    public let puranaRepository: PuranaRepository
    public let stickyNotesRepository: StickyNotesRepository
    public let sadhanaRepository: SadhanaRepository
    public let storyFeedRepository: StoryFeedRepository
    public let accountDataCleaner: AccountDataCleaner

    // Domain Use Cases
    public let brahmaMuhurtaUseCase: BrahmaMuhurtaUseCase
    public let sadhanaStatsUseCase: SadhanaStatsUseCase

    public init(inMemoryPersistence: Bool = false) {
        // Configure Firestore cache (20 MB LRU, matching Android FirebaseModule)
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings(sizeBytes: NSNumber(value: 20 * 1024 * 1024))
        Firestore.firestore().settings = settings

        let prefs = UserPreferencesStore()
        self.preferencesStore = prefs
        self.router = AppRouter()
        self.networkMonitor = NetworkMonitor()
        self.locationService = LocationService()

        let client = APIClient()
        self.apiClient = client
        self.contentHubService = ContentHubService(client: client)
        self.calendarAPIService = CalendarAPIService(client: client)
        self.ipAPIService = IpAPIService(client: client)

        self.remoteConfigRepository = RemoteConfigRepository()
        let tokenRepo = DeviceTokenRepository()
        self.deviceTokenRepository = tokenRepo
        self.authRepository = AuthRepository(deviceTokenRepository: tokenRepo)
        self.profileRepository = ProfileRepository(preferencesStore: prefs)

        // Persistence
        let persistence = PersistenceController(inMemory: inMemoryPersistence)
        self.persistenceController = persistence
        let imgCache = ImageCacheManager()
        self.imageCacheManager = imgCache
        self.databaseSeeder = DatabaseSeeder(persistence: persistence)
        self.jsonCalendarDataSource = JsonCalendarDataSource(preferencesStore: prefs)
        self.liveCalendarDataSource = LiveCalendarDataSource(preferencesStore: prefs)
        self.contentHubEventsDataSource = ContentHubEventsDataSource(
            contentHubService: self.contentHubService,
            preferencesStore: prefs
        )

        self.calendarSyncRepository = CalendarSyncRepository(
            preferencesStore: prefs,
            ipAPIService: self.ipAPIService,
            calendarAPIService: self.calendarAPIService,
            locationService: self.locationService
        )
        self.calendarRepository = CalendarRepository(
            persistence: persistence,
            jsonDataSource: self.jsonCalendarDataSource,
            liveDataSource: self.liveCalendarDataSource,
            hubEventsDataSource: self.contentHubEventsDataSource
        )
        self.dailyVerseRepository = DailyVerseRepository(
            persistence: persistence,
            contentHubService: self.contentHubService
        )
        self.quoteRepository = QuoteRepository()
        self.imageRepository = ImageRepository(
            persistence: persistence,
            contentHubService: self.contentHubService
        )
        self.japaCloudSyncRepository = JapaCloudSyncRepository(persistence: persistence)
        self.japaRepository = JapaRepository(
            persistence: persistence,
            cloudSync: self.japaCloudSyncRepository
        )
        self.scriptureRepository = ScriptureRepository(persistence: persistence)
        self.scriptureHubRepository = ScriptureHubRepository(
            persistence: persistence,
            contentHubService: self.contentHubService
        )
        self.puranaRepository = PuranaRepository(persistence: persistence)
        self.stickyNotesRepository = StickyNotesRepository(persistence: persistence)
        self.sadhanaRepository = SadhanaRepository(
            persistence: persistence,
            japaRepository: self.japaRepository
        )
        self.storyFeedRepository = StoryFeedRepository(
            puranaRepository: self.puranaRepository,
            imageRepository: self.imageRepository
        )
        self.accountDataCleaner = AccountDataCleaner(
            persistence: persistence,
            preferencesStore: prefs,
            imageCacheManager: imgCache
        )

        self.brahmaMuhurtaUseCase = BrahmaMuhurtaUseCase(
            locationService: self.locationService,
            preferencesStore: prefs
        )
        self.sadhanaStatsUseCase = SadhanaStatsUseCase(
            persistence: persistence,
            preferencesStore: prefs
        )

        let user = Auth.auth().currentUser
        self.currentUserId = user?.uid
        self.isSignedIn = user != nil
        self.authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor [weak self] in
                self?.currentUserId = user?.uid
                self?.isSignedIn = user != nil
            }
        }
    }

    public var hasAppSession: Bool {
        isSignedIn || preferencesStore.guestModeEnabled
    }

    public var startDestination: AppStartDestination {
        StartRouteDecision.startDestination(
            appLanguageChosen: !preferencesStore.appLanguage.isEmpty,
            onboardingCompleted: preferencesStore.onboardingCompleted,
            hasAppSession: hasAppSession
        )
    }

    public func bootstrap() async {
        imageCacheManager.configure()
        authRepository.applyAnalyticsConsent(preferencesStore.analyticsConsentEnabled, uid: currentUserId)
        await databaseSeeder.seedIfNeeded()
        await calendarRepository.refreshCalendarDataFromRemote()
        await remoteConfigRepository.initialize()
        if isSignedIn {
            _ = await japaCloudSyncRepository.pullAndMerge()
        }
        if let quote = await quoteRepository.getRandomQuote() {
            preferencesStore.saveWidgetQuote(text: quote.text, source: quote.source)
        }
        await scheduleLocalReminders()
    }

    public func scheduleLocalReminders() async {
        let upcoming = await calendarRepository.getUpcomingEvents(limit: 20)
        await NotificationManager.shared.rescheduleReminders(
            preferences: preferencesStore,
            upcomingEvents: upcoming
        )
    }
}
