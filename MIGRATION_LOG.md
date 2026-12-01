# Bhagwan Bharose — iOS Migration Log

## Phase 0: Audit & Blueprint
- Scanned `./android-ref/Bhagwan-bharose-app/` completely (read-only).
- Mapped all 30+ Android screens, navigation flows, Firebase/Firestore/Storage/Functions/RemoteConfig schemas, Content Hub & Vaishnava Calendar REST endpoints, 12 Room entities, pure astronomical/Sadhana/Widget layout logic, and platform replacements.
- Created `./ios-app/MIGRATION_SPEC.md` and `./ios-app/DEPENDENCIES.md`.

### Senior Engineering Assumptions Documented
1. **Firebase `firestore.rules` / `storage.rules` for Apple Sign-In & iOS Device Registration**:
   - Currently `firestore.rules` restricts `isV1AuthProvider()` to `['password', 'google.com']` and `validDeviceRegistration()` requires `data.platform == 'android'`.
   - On iOS, `DeviceTokenRepository` sends `platform = "ios"` (and `manufacturer = "Apple"`), and `AuthView` includes Sign in with Apple (`apple.com`).
   - Action required before deploying iOS to production Firebase: update `firestore.rules` and `storage.rules` to include `'apple.com'` in `isV1AuthProvider()`/`isOwnerAuthProvider()` and `'ios'` in `validDeviceRegistration` & `validReport` (documented in `FINAL_HANDOFF.md`).
2. **Swift 6 Strict Concurrency & SwiftData**:
   - All ViewModels are `@Observable @MainActor`.
   - SwiftData `ModelContainer` is owned by `PersistenceController`; background seeding and repository writes run in a dedicated `@ModelActor` (`DatabaseActor`) or `@MainActor` context so `@Model` instances are never sent across actor boundaries. Pure `Sendable` value structs (`VaishnavaEventDTO`, `ScriptureVerseDTO`, `PuranaStoryDTO`, `JapaSessionDTO`, etc.) cross actor boundaries cleanly.
3. **Font Rendering**:
   - Android uses Google Fonts (`Poppins` and `Inter`). On iOS, `VrajaTypography` uses clean system rounded/serif/sans fallback with optional bundled TTF support if added to Info.plist (`UIAppFonts`), avoiding runtime network font stalls.
4. **Community Feature Flag**:
   - `community_enabled` defaults to `false` in `remote_config_defaults.xml` and Firestore community collections are locked down (`allow read, write: if false`). iOS mirrors this 1:1 by gating the Community tab behind `RemoteConfigRepository.communityEnabled` while focusing V1 on all active devotional features.
5. **App Group**:
   - Shared App Group identifier set to `group.com.app.bhagwanbharose` for WidgetKit ↔ App communication (`UserDefaults(suiteName:)` and shared Darshan wallpaper cache).

## Milestone 1: App Entry, Architecture, Backend/Firebase Layer & Data Models (Completed)
- Created `Resources/Config.template.plist` and `Resources/GoogleService-Info.template.plist`.
- Created Core theme (`VrajaColors.swift`, `VrajaTypography.swift`, `VrajaTheme.swift`), preferences (`UserPreferencesKeys.swift`, `UserPreferencesStore.swift`), security (`AppAttestService.swift`), and utilities (`AppLanguage.swift`, `AnalyticsHelper.swift`, `NetworkMonitor.swift`, `LocationService.swift`).
- Created all `Sendable` Data Models & DTOs (`DTOs.swift`, `UserProfile.swift`, `UserConsent.swift`, `ScriptureBook.swift`, `Purana.swift`, `StoryFeedItem.swift`, `KalaWindow.swift`, `WallpaperCategory.swift`).
- Created Network Layer (`APIClient.swift`, `ContentHubService.swift`, `CalendarAPIService.swift`, `IpAPIService.swift`).
- Created Firebase Layer (`RemoteConfigRepository.swift`, `DeviceTokenRepository.swift`, `AuthRepository.swift`, `ProfileRepository.swift`, `NotificationManager.swift`).
- Created App Entry & Navigation Router (`StartRouteDecision.swift`, `AppRouter.swift`, `AppDelegate.swift`, `AppContainer.swift`, `BhagwanBharoseApp.swift`).

## Milestone 2: Core Business Logic & XCTest Unit Tests (Completed)
- Created Core utilities: `DateTimeUtils.swift`, `InputSanitizer.swift`, `CalendarEventDateResolver.swift`, `ChoghadiyaFormatter.swift`.
- Created Panchang engine (`DrikPanchangaCalculator.swift`, `ParanaCalibrationTable.swift`, `EkadashiNamingStrategy.swift`, `LunarPhaseCalculator.swift`, `SolarTransitCalculator.swift`, `MuhurtaCalculator.swift`, `ChoghadiyaUpdateHelper.swift`).
- Created Domain logic (`BrahmaMuhurtaUseCase.swift`, `SadhanaDefaults.swift`, `SadhanaTaskResolver.swift`, `SadhanaStatsCalculator.swift`, `WallpaperCategorySupport.swift`, `CalendarWidgetLayoutPolicy.swift`).
- Created 12 XCTest unit test suites in `Tests/` covering LunarPhase sandhi boundaries, golden Ekadashi dates, Choghadiya, Parana calibration, Daily Panchang, Sadhana streaks, Brahma Muhurta, CalendarEventDateResolver, CalendarWidgetLayoutPolicy, StartRouteDecision, InputSanitizer, and WallpaperCategorySupport.

## Milestone 3: SwiftData Persistence & Media Caching [COMPLETED]
- Copied all 43 bundled Android JSON/text assets from `android-ref/Bhagwan-bharose-app/app/src/main/assets/` into `ios-app/Resources/Assets/`.
- Implemented `Sources/Data/Local/BundleAssetLoader.swift` with resilient subdirectory/flat bundle path resolution and UTF-8 BOM (`\u{FEFF}`) stripping.
- Implemented all 12 SwiftData `@Model` classes in `Sources/Data/Models/SwiftDataModels.swift` (`SDVaishnavaEvent`, `SDImageResource`, `SDStickyNote`, `SDJapaSession`, `SDGitaVerse`, `SDScriptureVerse`, `SDReadingSession`, `SDPuranaStory`, `SDDownloadedScripture`, `SDSadhanaTask`, `SDSadhanaCompletion`, `SDDailyVerseCache`).
- Implemented `Sources/Data/Local/PersistenceController.swift` with App Group container support + `@ModelActor public actor DatabaseActor` keeping `ModelContext` strictly isolated and returning `Sendable` DTOs across actor boundaries.
- Implemented `DatabaseSeeder.swift`, `JsonCalendarDataSource.swift`, `LiveCalendarDataSource.swift`, `ContentHubEventsDataSource.swift`, `ImageCacheManager.swift` (Kingfisher 250 MB disk cap + Photos save + Widget App Group staging), and `AccountDataCleaner.swift`.
- Implemented `Sources/Domain/Sadhana/SadhanaStatsUseCase.swift` and all 13 repository actors in `Sources/Data/Repositories/` matching `AppContainer.swift`.
- **Static Review Notes:** Verified all `#Predicate` expressions use local scalar constants rather than struct property keypaths; verified `UserDefaults` instances are never carried across `await` boundaries inside `actor` methods; aligned `SadhanaDefaults.tasks()` and `UserPreferencesKeys.appGroupIdentifier`.

## Milestone 4: All SwiftUI Screens, ViewModels & Navigation [COMPLETED]
- Implemented `Sources/Core/UI/VrajaComponents.swift` (`VrajaCard`, `SacredSectionHeader`, `LotusLoadingView`, `EmptySanctuaryView`, `KingfisherImageView`, `ShareCardRenderer`) and `AppDrawerView.swift`.
- Implemented `Sources/App/RootView.swift` switching between `OnboardingView`, `AuthView`, and `MainTabScaffold` (`Home`, `Calendar`, `Scriptures`, `Profile` tabs + exhaustive `AppRouteDestinationView`).
- Implemented `Sources/Features/Onboarding/OnboardingView.swift` (`OnboardingView` 4-step flow + `LanguageSelectionView`).
- Implemented `Sources/Features/Auth/AuthViewModel.swift` & `AuthView.swift` (Sign in with Apple via `AuthenticationServices` + `CryptoKit` SHA-256 nonce, Google Sign-In via `GoogleSignIn-iOS`, Email/Password + Reset, Guest Mode, Location/Analytics Consent toggles, and `ProfileSetupView`).
- Implemented `Sources/Features/Home/` (`HomeViewModel.swift`, `SadhanaStoriesRow.swift`, `HomeView.swift` with Verse of the Day + Share Card + Today's events + Purana Katha feed + floating Shanti Now button + App Store `requestReview`).
- Implemented `Sources/Features/Calendar/` (`CalendarViewModel.swift`, `CalendarView.swift`, `EventDetailView.swift` with monthly grid, Drik Panchanga, Choghadiya, Brahma Muhurta, Parana window, and geocoded city switcher).
- Implemented `Sources/Features/Scriptures/` (`ScriptureLibraryViewModel.swift`, `ScriptureViews.swift` covering Library, Content Hub Packs, Bookmarks, Cantos, Chapters, Verse Index, Verse Swipe Reader with reading timer & font scaling, Legacy Gita Reader, Attributions).
- Implemented `Sources/Features/Puranas/PuranaViews.swift` (`PuranaLibraryView`, `PuranaStoryListView`, `PuranaStoryReaderView`).
- Implemented `Sources/Features/Sadhana/SadhanaViews.swift` (`SadhanaToDoViewModel`, `SadhanaToDoView`, `SadhanaPathsView`, `NamesOfTheLordView`).
- Implemented `Sources/Features/Shanti/` (`JapaViewModel.swift`, `ShantiNowView.swift` with 108-bead haptic Japa Mala + 4-4-4-4 guided box breathing + daily mantra cycle).
- Implemented `Sources/Features/Gallery/` (`GalleryViewModel.swift`, `GalleryViews.swift` with Save to Photos & WidgetKit Lock Screen Darshan staging).
- Implemented `Sources/Features/StickyNotes/StickyNotesViews.swift` (`StickyNotesViewModel`, `StickyNotesView`, `NoteEditorView`).
- Implemented `Sources/Features/Profile/` (`ProfileViewModel.swift`, `ProfileViews.swift` with `PhotosPicker` profile photo upload + `StatsDetailView` 28-day heatmap & breakdowns).
- Implemented `Sources/Features/Settings/SettingsViews.swift` (`SettingsViewModel`, `SettingsView`, `RemindersView`, `ChangePhoneView` Phone OTP, `LegalWebView`, `OpenSourceLicensesView`).
- **Static Review Notes:** Added `import Observation` to all files declaring `@Observable`; replaced non-standard SF symbol `"lotus.fill"` with `"hands.and.sparkles.fill"`; eliminated nested `Button`s inside cards in `HomeView` and `ScriptureViews`.

## Milestone 5: WidgetKit Extension, Polish & App Store Compliance Checks [COMPLETED]
- Implemented `Sources/Widgets/Shared/WidgetSharedStore.swift` reading App Group `group.com.app.bhagwanbharose` shared state (`UserDefaults` + staged Darshan JPEG) with zero Firebase/SwiftData coupling.
- Implemented `Sources/Widgets/Extension/PanchangLockScreenWidget.swift` supporting `.accessoryRectangular`, `.accessoryInline`, `.accessoryCircular`, `.systemSmall`, `.systemMedium`, and `.systemLarge` using `DrikPanchangaCalculator` and `CalendarWidgetLayoutPolicy`.
- Implemented `Sources/Widgets/Extension/DailyQuoteWidget.swift` and `Sources/Widgets/Extension/BhagwanBharoseWidgetsBundle.swift` (`@main`).
- Completed final static compliance & concurrency audit: verified zero placeholder comments, zero `.xcodeproj`/`.pbxproj` files, clean WidgetKit imports (`Foundation`/`SwiftUI`/`UIKit`/`WidgetKit`), fixed canonical Privacy URL (`https://bhagwanbharose.app/privacy.html`) + offline bundled HTML fallback in `LegalWebView`.
- Generated `./ios-app/FINAL_HANDOFF.md`.
