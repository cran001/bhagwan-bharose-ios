# Bhagwan Bharose — Android to iOS Migration Specification

**Target Platform:** iOS 17.0+ | **Language:** Swift 6 (Strict Concurrency) | **UI:** SwiftUI | **Persistence:** SwiftData  
**Source Reference:** `./android-ref/Bhagwan-bharose-app/` (Strictly Read-Only)  
**Target Output:** `./ios-app/`

---

## 1. Architecture & Navigation Flow

### 1.1 Entry & Start Route Decision (`StartRouteDecision`)
1. On launch, `AppRouter` reads persisted `onboardingCompleted` and `appLanguage` from `UserPreferencesStore` (`UserDefaults` with App Group suite `group.com.app.bhagwanbharose`), plus Firebase `Auth.auth().currentUser` and `guestModeEnabled`.
2. Start route logic (1:1 parity with `StartRouteDecision.kt`):
   - `!onboardingCompleted` → `OnboardingView` (5-page pager: Welcome, Language Choice, Feature 1, Feature 2, Permissions).
   - `!hasAppSession` (`currentUser == nil && !guestModeEnabled`) → `AuthView` (Sign in with Apple, Google Sign-In, Email/Password, Guest Mode).
   - Otherwise → `MainTabView` (TabView + NavigationStack per tab + Drawer/Menu sheet).
3. Reactive auth listener (`AuthStateViewModel` / `AppContainer`): if user signs out or account is deleted mid-session while `guestModeEnabled == false`, resets navigation stack to `AuthView`.

### 1.2 Screen & Route Inventory (1:1 with `Screen.kt` & `AppNavigation.kt`)

| Android Route | iOS View | Presentation | Key UI State & Behavior |
|---|---|---|---|
| `onboarding_screen` | `OnboardingView` | Root | 5-page TabView pager (Welcome, Language, Feature 1, Feature 2, Permissions: Location + Notifications). |
| `language_selection_screen` | `LanguageSelectionView` | Push / Sheet | Endonym selector (`en` English, `hi` हिन्दी, `mr` मराठी, `ta` தமிழ், `te` తెలుగు). |
| `auth_screen` | `AuthView` | Root | **Sign in with Apple**, **Continue with Google**, expandable Email Login/Sign-up, Forgot Password, Consent toggles (Required Terms/Privacy, Location, Analytics), Continue as Guest, Legal links. |
| `profile_setup_screen` | `ProfileSetupView` | Push | First-run profile form: `fullName`, `dob` (DD/MM/YYYY), `location` ("City, Country"). |
| `main_screen` (`home_screen`) | `HomeView` | Tab 1 | Top bar: Drawer menu button, Japa progress ring button, Sticky Notes button. Content: Daily Sadhana Stories row (toggleable & measured tasks), Time-of-day Greeting + Streak badge, Verse of the Day card + detail sheet, Today's Vaishnava Events cards + share sheet, Deepstash-style Katha Discovery Feed (`StoryFeedCard` with appreciate/bookmark/share), "Explore Kathas" button, floating "Shanti Now" button. |
| `main_calendar_screen` | `CalendarView` | Tab 2 | Month header + prev/next + date picker jump, Location title badge, Today's Panchang expandable card (Tithi, Nakshatra, Yoga, Karana, Lunar Month/Adhik Maas, Sunrise/Sunset, Rahu Kaal, Abhijit Muhurta, Live Choghadiya countdown), 42-cell month grid with event dots, Selected-date event list. |
| `event_detail/{kind}/{id}` | `EventDetailView` | Push | Event header, date, Parana window (formatted in `calendarUserTimeZone`), fasting guidelines, timeSlot, paragraph-split narrative, Share Festival Card button. |
| `scripture_library_screen` | `ScriptureLibraryView` | Tab 3 | Bookmarked verses horizontal strip, Purana Kathas entry card, 108 Divine Names entry card, Available texts (`Bhagavad Gita`, `Srimad Bhagavatam`, `Isha Upanishad`, `Vishnu Sahasranama`, `Katha Upanishad`), Downloaded Content Hub scriptures (with uninstall), Coming Soon texts, "+" Content Hub download sheet, Attribution info button. |
| `scripture_canto_screen/{scriptureId}` | `ScriptureCantoView` | Push | Canto picker (1–12 for Srimad Bhagavatam) with read progress. |
| `scripture_chapter_screen/{scriptureId}?cantoNum=` | `ScriptureChapterView` | Push | Chapter list with chapter titles, verse counts, and read progress. |
| `verse_index_screen/{scriptureId}/{chapterNum}?cantoNum=` | `VerseIndexView` | Push | Verse grid/list for a chapter showing read/bookmark indicators. |
| `verse_reader_screen/{scriptureId}/{chapterNum}` | `VerseReaderView` | Push | Scrollable chapter verse reader with Sanskrit, transliteration, translation, alt translation, word-for-word, commentary, bookmark, mark-read, font-scale `A-/A+`, and session timer (`>= 10s` logs `ReadingSession`). |
| `verse_swipe_reader_screen/{scriptureId}/{initialVerseId}` | `VerseSwipeReaderView` | Push | Horizontal paged swipe reader (`TabView(.page)`) across all verses of a book, plus session duration tracking on disappear. |
| `gita_reader_screen/{chapter}/{initialVerseIndex}` | `GitaReaderView` | Push | Dedicated Bhagavad Gita reader (used by Sadhana Paths). |
| `attribution_screen` | `AttributionView` | Push | Public-domain translation credits and original editorial commentary policy. |
| `purana_library_screen` | `PuranaLibraryView` | Push | 18 Mahapuranas grouped/filterable by Guna (`Sattvic`, `Rajasic`, `Tamasic`), with story count and read progress. |
| `purana_story_list_screen/{puranaId}` | `PuranaStoryListView` | Push | List of kathas for a Purana with reading minutes, deity tags, read/bookmark badges. |
| `purana_story_reader_screen/{storyId}` | `PuranaStoryReaderView` | Push | Long-form katha reader: Sanskrit/Hindi title, source reference, paragraph-split narrative, Siddhanta teaching card, bookmark, auto-mark read. |
| `krishna_names_108` | `NamesOfTheLordView` | Push | Searchable & filterable (`All`, `Form`, `Quality`, `Pastime`) 108 Names of Krishna + detail bottom sheet. |
| `sadhana_paths_screen` | `SadhanaPathsView` | Push | Active reading tracker + available study paths (`sadhana_paths.json`). |
| `sadhana_todo_screen` | `SadhanaToDoView` | Sheet / Push | Full Daily Sadhana To-Do manager: measured tasks (`MEASURED_JAPA`, `MEASURED_READING` with +/- buttons writing real `JapaSession`/`ReadingSession` rows), toggle tasks, add custom task sheet, delete task. |
| `japa_counter` / `shanti_now_screen` | `ShantiNowView` | FullScreen / Push | Segmented toggle `[ Japa | Guided ]`: **JapaCounterPane** (108-bead circular counter with haptics, session rounds, today's total, manual +/- rounds, mood picker: `Shanta`, `Prasanna`, `Udvega`, `Klishta`, `Vairagya`) and **GuidedMeditationPane** (4-4-4-4 box breathing 9 cycles + calming Gita verses). |
| `sticky_notes_screen` | `StickyNotesView` | Push | Searchable, pin-first grid/list of sacred notes with tint colors. |
| `note_editor?noteId={noteId}` | `NoteEditorView` | Push / Sheet | Create/edit note title, content, 8-tint palette, pin toggle, delete. |
| `vraja_gallery_screen` | `GalleryView` | Push | Divine Wallpaper Categories & Wallpaper Grid from Content Hub + local cache, category selection for auto-rotation/widget, pull-to-refresh. |
| `wallpaper_detail_screen/{wallpaperId}` | `WallpaperDetailView` | Push | Fullscreen portrait preview, metadata, **"Save to Photos"** (`PHPhotoLibrary`), **"Use in Lock Screen Widget"** (writes to App Group shared container + reloads WidgetKit), Favorite toggle. |
| `profile_screen` | `ProfileView` | Tab 4 | Guest prompt or User Profile card, Edit Profile (`fullName`, `dob`, `location`), Sadhana Stats Row (Streak, Japa Rounds, Reading Time → taps to `StatsDetailView`), Gita Journey progress card, Titles & Badges section, Account deletion / Sign Out links. |
| `stats_detail_screen/{statsType}` | `StatsDetailView` | Push | 30-day bar chart + best day + unlocked/locked milestone badges for `JAPA_ROUNDS`, `STREAK`, `READING_CHAPTERS`. |
| `vraja_settings_screen` | `SettingsView` | Push | Theme (`Light`, `Dark`, `System`), App Language, Reminders link, Calendar Location sync (GPS + Geocoding + Manual city), Lock Screen Widget & Wallpaper Gallery links, Privacy & Data Controls (Location consent, Analytics consent, Export My Data JSON, Withdraw Consent, Delete Account), Legal links, Open Source Licenses, Sign Out. |
| `reminders_screen` | `RemindersView` | Push | Toggles for Ekadashi, Festival, Parana, Mangal Arati + Mangal Arati time picker (`UNUserNotificationCenter`). |
| `change_phone_screen` | `ChangePhoneView` | Push | Phone number display & update flow. |
| `legal_screen/{title}/{url}` | `LegalWebView` | Push | `WKWebView` restricted to `https://bhagwanbharose.app/{privacy,terms,delete-account}.html` with offline fallback to bundled `privacy.html` / `terms.html`. |
| `open_source_licenses_screen` | `OpenSourceLicensesView` | Push | List of SPM / open-source attributions. |
| *(V1 Flagged Off)* | — | — | `community_enabled` defaults to `false` in Remote Config and `firestore.rules` locks `/communities`, `/chats`, `/groupChats`, `/groups`, `/chatSessions`. Community & Chat tabs/routes are gated behind `remoteConfig.communityEnabled` matching Android V1. |

---

## 2. Backend Endpoints, Firebase Schemas & CDN URLs (1:1 Parity)

### 2.1 HTTP APIs
1. **Vraja Content Hub API** — Base URL: `https://vraja-content-hub.vercel.app/`
   - `GET api/v1/wallpapers` (`?content_type=&category_id=&category=`) → `[ApiWallpaper]`
   - `GET api/v1/wallpaper-categories` → `[ApiWallpaperCategory]` (falls back to deriving tree from `wallpapers` on 404)
   - `GET api/v1/darshan`
   - `GET api/v1/events`
   - `GET api/v1/events/dated?from=YYYY-MM-DD&to=YYYY-MM-DD` → `[...]` or `{"events": [...]}` (404 degrades gracefully to `[]`)
   - `GET api/v1/daily-verse?date=YYYY-MM-DD&locale={tag}` → `DailyVerse` JSON (degrades to SwiftData cache → `daily_verse_fallback.json`)
   - `GET api/v1/scriptures` → `[HubScripture]` or `{"scriptures": [...]}`
   - `GET api/v1/scriptures/{scriptureId}` → array of verse JSON or `{"verses": [...]}`
   - `GET api/v1/sponsors`
2. **Vaishnava Calendar Live Sync API** — Base URL: `https://vaisnava-calendar-data-collection.gaura.space/`
   - `GET zones.json` → `[CalendarZone]` (`title`, `pb`, `dir`)
   - `GET {zoneId}/locations.json` → `[CalendarLocation]` (`title`, `coordinates` e.g. `"23N50 091E17"`, `timezone`, `option`, `file`)
   - `GET {zoneId}/{locationFileName}.json` → `[LiveCalendarDay]` (`date`, `tithi`, `link`, `events: [{title, link}]`)
3. **IP Geolocation API** — Base URL: `https://ipapi.co/`
   - `GET json/` → `IpApiResponse` (`latitude`, `longitude`, `utc_offset` e.g. `"+0530"`, `timezone` e.g. `"Asia/Kolkata"`)
4. **Legal Hosting URLs**
   - `https://bhagwanbharose.app/privacy.html`
   - `https://bhagwanbharose.app/terms.html`
   - `https://bhagwanbharose.app/delete-account.html`

### 2.2 Firebase & Firestore Schemas (`bhagwan-bharose-app`)
- **Collection `users/{uid}`**:
  - Profile fields (`ProfileRepository`): `uid`, `fullName`, `spiritualName`, `phoneNumber`, `email`, `dob` (`dd/MM/yyyy`), `location`, `city`, `country`, `profilePictureUrl`, `coverImageUrl`, `bio`, `initiationStatus` (`""`, `"initiated"`, `"aspiring"`, `"curious"`), `favoriteVerse`, `joinedAt`, `createdAt`, `updatedAt`, `isPublic`, `preferences` (`dailyQuoteNotifications`, `festivalReminders`, `communityUpdates`, `language`, `timeZone`, `privacySettings` (`showPhoneNumber`, `showEmail`, `showLocation`, `allowDirectMessages`)), `canCreateCommunity` (`false`), `managedCommunityIds` (`[]`).
  - Consent fields (`AuthRepository`): `consentVersion` (`"1.0"`), `consentTimestamp`, `termsAcceptedAt`, `privacyAcceptedAt`, `locationConsent`, `analyticsConsent`, `consentLocale` (`"en"` | `"hi"`).
- **Subcollection `users/{uid}/japaSessions/{timestampMillis}`**:
  - `rounds` (0..512), `beadsRemaining` (0..108), `totalBeadsChanted` (0..55296), `timestamp` (epoch ms), `durationMillis` (0..86400000), `mood` (<=64 chars).
- **Subcollection `users/{uid}/consentLog/{logId}`**:
  - `type` (`"location_withdrawn"`, `"analytics_withdrawn"`, `"primary_withdrawal_requested"`), `timestamp`.
- **Subcollection `users/{uid}/devices/{deviceId}`**:
  - `token`, `deviceId`, `platform` (`"ios"` — *note in FINAL_HANDOFF.md to update `firestore.rules` to allow `"ios"` and `"apple.com"`!*), `appVersion`, `versionCode`, `sdkInt` (iOS major*100+minor or 21+ compliant), `manufacturer` (`"Apple"`), `model`, `updatedAt`, `lastSeenAt`.
- **Cloud Function Callable**: `deleteUserAccount` with payload `{"uid": uid}` → `{ success, uid, requestedBy, deletionId, deletedItemsCount, authUserDeleted }`.
- **Firebase Remote Config Keys** (defaults):
  - `lock_screen_enabled`: `true`
  - `wallpaper_rotation_enabled`: `true`
  - `community_enabled`: `false`
- **Firebase Storage Paths**:
  - `profile_pictures/{uid}.jpg`, `cover_images/{uid}.jpg`, `users/{uid}/wallpapers/{fileName}.jpg`

---

## 3. Room DB → SwiftData `@Model` Mapping

| Android Room Entity | SwiftData `@Model` | Notes & Indices |
|---|---|---|
| `VaishnavaEvent` (`vaishnava_events`) | `SDVaishnavaEvent` | `@Attribute(.unique)` optional synthetic key or integer `eventId` (`id`), `dateMillis`, `eventName`, `eventType`, `description`, `fastingGuidelines`, `paranaStartTimeMillis`, `paranaEndTimeMillis`, `detailsUrl`, `timeSlot`, `isMajorEvent`. |
| `ImageResource` (`image_resources`) | `SDImageResource` | `@Attribute(.unique) var id: String`, `title`, `desc`, `category`, `tags: [String]`, `imageUrl`, `thumbnailUrl`, `smallUrl`, `mediumUrl`, `largeUrl`, `sourceName`, `sourceUrl`, `isFavorite`, `dateAddedMillis`, `lastViewedMillis`, `localPath`, `subCategory`, `subSubCategory`, `visibleDate`, `expiresOn`, `isSponsorAd`, `isPremium`, `authorId`, `categoryId`, `parentCategoryId`. |
| `StickyNote` (`sticky_notes`) | `SDStickyNote` | `noteId: Int64` / `UUID`, `title`, `content`, `color`, `createdAtMillis`, `updatedAtMillis`, `isPinned`, `position`, `tags: [String]`. |
| `JapaSession` (`japa_sessions`) | `SDJapaSession` | `rounds`, `beadsRemaining`, `totalBeadsChanted`, `timestamp`, `durationMillis`, `mood`. |
| `GitaVerse` (`gita_verses`) | `SDGitaVerse` | `@Attribute(.unique) var id: Int` (`chapter * 1000 + verseNum`), `chapter`, `verseNum`, `sanskrit`, `transliteration`, `translation`, `wordMeanings`, `purportSummary`, `chapterName`, `source`, `isRead`. |
| `ScriptureVerse` (`scripture_verses`) | `SDScriptureVerse` | `@Attribute(.unique) var uniqueKey: String` (`"\(scriptureId)|\(chapterNum)|\(verseNum)"`), `verseId: Int64`, `scriptureId`, `bookTitle`, `chapterNum`, `chapterTitle`, `verseNum`, `verseRef`, `sanskrit`, `transliteration`, `translation`, `translationAlt`, `translationSource`, `wordMeanings`, `commentary`, `commentarySource`, `isRead`, `isBookmarked`, `readCount`, `lastReadAt`, `cantoNum`, `wordForWord`, `puranicStory`, `imagePrompt`. |
| `ReadingSession` (`reading_sessions`) | `SDReadingSession` | `scriptureId`, `startTimeMillis`, `durationSeconds`. |
| `PuranaStory` (`purana_stories`) | `SDPuranaStory` | `@Attribute(.unique) var uniqueKey: String` (`"\(puranaId)|\(storyNum)"`), `storyId: Int64`, `puranaId`, `puranaTitle`, `storyNum`, `title`, `titleHi`, `summary`, `narrative`, `teaching`, `sourceRef`, `deities`, `readingMinutes`, `isRead`, `isBookmarked`, `lastReadAt`. |
| `DownloadedScripture` (`downloaded_scriptures`) | `SDDownloadedScripture` | `@Attribute(.unique) var scriptureId: String`, `title`, `titleHi`, `desc`, `category`, `colorHex`, `hubId`, `version`, `installedAt`. |
| `SadhanaTask` (`sadhana_tasks`) | `SDSadhanaTask` | `taskId: Int64`, `title`, `category`, `iconEmoji`, `targetValue`, `unit`, `isDefault`, `sortOrder`, `completionType`. |
| `SadhanaCompletion` (`sadhana_completions`) | `SDSadhanaCompletion` | `taskId: Int64`, `dateEpochDay: Int64`, `completedValue`, `completedAt`. |
| `DailyVerseCache` (`daily_verse_cache`) | `SDDailyVerseCache` | `@Attribute(.unique) var compositeKey: String` (`"\(dateKey)|\(locale)"`), `dateKey`, `locale`, `remoteId`, `scriptureId`, `scriptureTitle`, `reference`, `canto`, `chapter`, `verse`, `sanskrit`, `transliteration`, `translation`, `reflection`, `theme`, `scheduled`, `fetchedAtMillis`. |

---

## 4. Pure Business Logic (100% Mathematical & Behavioral Parity)

1. **`DrikPanchangaCalculator`**:
   - Meeus Ch. 47 lunar longitude (60 terms, E-factor correction, Venus/Jupiter/flattening planetary terms) and latitude (30 terms), horizontal parallax & topocentric RA/Dec transformation.
   - Meeus Ch. 25 solar longitude + Lahiri (Chitrapaksha) Ayanamsha (`23.8531° + (5028.796195 * t + 1.1054348 * t²) / 3600.0`).
   - Two-pass NOAA/Meeus sunrise & sunset with atmospheric refraction (`-0.8333°`) and polar day/night sentinels (`0.0/20.0`, `24.0/4.0`).
   - Tithi (geocentric elongation / 12°, Amavasya index 29 fix), Nakshatra, Yoga, Karana, Adhik Maas detection via bracketing Amavasyas, 60-iteration bisection for tithi end & Dvadashi start/end, Hari Vasara (1/4 Dvadashi) + 1/3 daylight cap for Parana, `ParanaCalibrationTable` (2026 Delhi 200km Haversine ±10 min calibration).
   - 16-period Choghadiya (`DAY_CHOGHADIYA_CYCLE`, `NIGHT_CHOGHADIYA_CYCLE`, western-hemisphere unwrapping, polar empty return).
   - Abhijit Muhurta, Rahu Kaal, Vedic Vaar, Ekadashi Dashami-viddha rule, Gaura Purnima, Janmashtami.
2. **`SadhanaStatsUseCase` & `SadhanaTaskResolver`**:
   - Unified active epoch days across Japa sessions, scripture reading timestamps, reading sessions (`durationSeconds > 0`), Purana story read timestamps, and Sadhana completions.
   - Grace rule: today not yet active does not break the streak if yesterday is active.
3. **`BrahmaMuhurtaUseCase`**:
   - `[sunrise - 96 min, sunrise - 48 min]`, per-day memoization.
4. **`CalendarWidgetLayoutPolicy` & `CalendarEventDateResolver`**:
   - Pure layout budget algorithm (`MANDATORY_ROWS = 4`, `SHORT_HEIGHT_DP = 100`, `LINE_HEIGHT_FACTOR = 1.4`, `hostAllowanceDp = 14`).
   - UTC-midnight event keys + user-zone Parana local date matching.
5. **`InputSanitizer` & `WallpaperCategorySupport`**:
   - Identical regex/length sanitization, 2-decimal coordinate rounding, hierarchical category tree merging and migration.

---

## 5. Platform Replacements (Android → iOS)

| Android Capability | iOS Native Replacement |
|---|---|
| `WallpaperManager` (Lock/Home Screen) + `LockScreenTriggerService` (`SYSTEM_ALERT_WINDOW`) | **"Save to Photos"** (`PHPhotoLibrary` with `NSPhotoLibraryAddUsageDescription`) + **WidgetKit Lock Screen & Home Screen Widgets** (`accessoryRectangular`, `accessoryInline`, `accessoryCircular`, `systemSmall`, `systemMedium`, `systemLarge`) + `DailyDarshanView` in-app fullscreen preview. |
| Firebase App Check (`PlayIntegrityAppCheckProviderFactory`) | `DeviceCheck` / **Apple App Attest** (`AppAttestProviderFactory` in Release, `AppCheckDebugProviderFactory` in Debug, cleanly wrapped in `AppAttestService.swift` with graceful fallback if capability/entitlement is absent). |
| Google Sign-In (`play-services-auth`) | **Sign in with Apple** (`AuthenticationServices` `ASAuthorizationAppleIDProvider` + SHA-256 nonce → `OAuthProvider.appleCredential`) alongside **Google Sign-In** (`GoogleSignIn-iOS` `GIDSignIn`). |
| `WorkManager` + `AlarmManager` + FCM | **`BGTaskScheduler`** (`BGAppRefreshTaskRequest` for daily calendar sync & quote/widget refresh) + **`UNUserNotificationCenter`** (local scheduled reminders for Ekadashi, Festival, Parana, Mangal Arati) + **APNs + Firebase Messaging**. |
| Jetpack Glance Widgets | **WidgetKit** (`BhagwanBharoseWidgetsBundle`) sharing data via App Group (`group.com.app.bhagwanbharose`). |

---

## 6. Migration Milestones

- [x] **Milestone 1:** App Entry, Architecture, Backend/Firebase Layer & Data Models
- [x] **Milestone 2:** Core Business Logic & XCTest Unit Tests
- [x] **Milestone 3:** SwiftData Persistence & Media Caching
- [x] **Milestone 4:** All SwiftUI Screens & Navigation
- [x] **Milestone 5:** WidgetKit Extension, Polish & App Store Compliance Checks
