# Bhagwan Bharose — iOS Migration Final Handoff

All 5 migration milestones are complete inside `./ios-app/`. No `.xcodeproj` or `.pbxproj` files were generated, and `./android-ref/` remains completely untouched.

---

## 1. Completed Milestones & Repository Layout

- `[x]` **Milestone 1:** App Entry, Architecture, Backend/Firebase Layer & Data Models
- `[x]` **Milestone 2:** Core Business Logic (`DrikPanchangaCalculator`, `BrahmaMuhurtaUseCase`, `SadhanaStatsCalculator`, `CalendarWidgetLayoutPolicy`) & 12 `XCTest` Suites
- `[x]` **Milestone 3:** SwiftData Persistence (`12 @Model` entities isolated inside `@ModelActor`), `DatabaseSeeder` (43 bundled Android assets), Kingfisher `250 MB` cache & Photos/Widget staging
- `[x]` **Milestone 4:** All SwiftUI Screens, ViewModels (`@MainActor @Observable`), Sign in with Apple + Google Sign-In, Drawer & Tab Navigation
- `[x]` **Milestone 5:** WidgetKit Extension (`PanchangLockScreenWidget`, `DailyQuoteWidget`), Polish & App Store Compliance Checks

### Generated Counts (Verified on Disk)
- **Swift source files (`./ios-app/Sources/`):** `100` files
- **XCTest unit test suites (`./ios-app/Tests/`):** `12` files
- **Resources & Assets (`./ios-app/Resources/`):** `45` files (`43` migrated JSON/HTML assets under `Resources/Assets/` + `Config.template.plist` + `GoogleService-Info.template.plist`)

### Folder Structure under `./ios-app/Sources/`
- `Sources/App/` — `BhagwanBharoseApp.swift` (`@main`), `AppDelegate.swift`, `AppContainer.swift`, `AppRouter.swift`, `RootView.swift`, `StartRouteDecision.swift`
- `Sources/Core/Preferences/` — `UserPreferencesKeys.swift`, `UserPreferencesStore.swift`
- `Sources/Core/Security/` — `AppAttestService.swift`
- `Sources/Core/Theme/` — `VrajaColors.swift`, `VrajaTypography.swift`, `VrajaTheme.swift`
- `Sources/Core/UI/` — `VrajaComponents.swift`, `AppDrawerView.swift`
- `Sources/Core/Utils/` — `AnalyticsHelper.swift`, `AppLanguage.swift`, `CalendarEventDateResolver.swift`, `ChoghadiyaFormatter.swift`, `DateTimeUtils.swift`, `InputSanitizer.swift`, `LocationService.swift`, `NetworkMonitor.swift`
- `Sources/Data/Models/` — `DTOs.swift`, `SwiftDataModels.swift`, `UserProfile.swift`, `UserConsent.swift`, `ScriptureBook.swift`, `Purana.swift`, `StoryFeedItem.swift`, `KalaWindow.swift`, `WallpaperCategory.swift`
- `Sources/Data/Network/` — `APIClient.swift`, `ContentHubService.swift`, `ContentHubEventsDataSource.swift`, `CalendarAPIService.swift`, `IpAPIService.swift`
- `Sources/Data/Firebase/` — `AuthRepository.swift`, `DeviceTokenRepository.swift`, `ProfileRepository.swift`, `RemoteConfigRepository.swift`, `NotificationManager.swift`
- `Sources/Data/Local/` — `PersistenceController.swift`, `BundleAssetLoader.swift`, `DatabaseSeeder.swift`, `ImageCacheManager.swift`, `JsonCalendarDataSource.swift`, `LiveCalendarDataSource.swift`, `AccountDataCleaner.swift`
- `Sources/Data/Repositories/` — `CalendarRepository.swift`, `CalendarSyncRepository.swift`, `DailyVerseRepository.swift`, `ImageRepository.swift`, `JapaCloudSyncRepository.swift`, `JapaRepository.swift`, `PuranaRepository.swift`, `QuoteRepository.swift`, `SadhanaRepository.swift`, `ScriptureHubRepository.swift`, `ScriptureRepository.swift`, `StickyNotesRepository.swift`, `StoryFeedRepository.swift`
- `Sources/Domain/` — `Panchang/` (7 files), `BrahmaMuhurta/` (`BrahmaMuhurtaUseCase.swift`), `Sadhana/` (4 files), `Wallpapers/` (`WallpaperCategorySupport.swift`)
- `Sources/Features/` — `Onboarding/`, `Auth/`, `Home/`, `Calendar/`, `Scriptures/`, `Puranas/`, `Sadhana/`, `Shanti/`, `Gallery/`, `StickyNotes/`, `Profile/`, `Settings/`
- `Sources/Widgets/` — `Shared/` (`CalendarWidgetLayoutPolicy.swift`, `WidgetSharedStore.swift`) and `Extension/` (`PanchangLockScreenWidget.swift`, `DailyQuoteWidget.swift`, `BhagwanBharoseWidgetsBundle.swift`)

---

## 2. Step-by-Step Mac Xcode Setup Checklist

### Step 1: Create the Blank Xcode Project
1. Open **Xcode 16+** on macOS → **File → New → Project... → iOS → App**.
2. Settings:
   - **Product Name:** `BhagwanBharose`
   - **Bundle Identifier:** `com.app.bhagwanbharose`
   - **Interface:** `SwiftUI`
   - **Language:** `Swift`
   - **Storage:** `SwiftData` (or `None` — you will delete the boilerplate template files anyway)
   - **Include Tests:** Checked (creates `BhagwanBharoseTests`)
3. Set **Minimum Deployments** to **iOS 17.0** and **Swift Language Version** to **Swift 6** (Strict Concurrency: Complete) under Build Settings.
4. Delete Xcode's boilerplate `ContentView.swift`, `Item.swift`, and template `@main` App file.

### Step 2: Add the WidgetKit Extension Target
1. **File → New → Target... → iOS → Widget Extension**.
2. Name it `BhagwanBharoseWidgets` (uncheck Live Activity & Configuration App Intent unless desired later).
3. Set its **Minimum Deployment** to **iOS 17.0** and **Swift 6**.
4. Delete the generated sample widget `.swift` files inside `BhagwanBharoseWidgets/`.

### Step 3: Add Swift Package Dependencies (`DEPENDENCIES.md`)
Go to **Project → Package Dependencies → `+`** and add these 3 packages (Main App Target only):

| Package | Repository URL | Minimum Version | Products to Link (`BhagwanBharose`) |
|---|---|---|---|
| `firebase-ios-sdk` | `https://github.com/firebase/firebase-ios-sdk.git` | `11.0.0` | `FirebaseAuth`, `FirebaseFirestore`, `FirebaseStorage`, `FirebaseFunctions`, `FirebaseMessaging`, `FirebaseRemoteConfig`, `FirebaseAnalytics`, `FirebaseCrashlytics`, `FirebaseAppCheck` |
| `GoogleSignIn-iOS` | `https://github.com/google/GoogleSignIn-iOS.git` | `8.0.0` | `GoogleSignIn`, `GoogleSignInSwift` |
| `Kingfisher` | `https://github.com/onevcat/Kingfisher.git` | `8.0.0` | `Kingfisher` |

### Step 4: Drag in `Sources/`, `Tests/`, and `Resources/`
1. Drag `./ios-app/Sources/` **excluding `Sources/Widgets/Extension/`** into the **`BhagwanBharose`** Main App target.
2. Add target membership for **`BhagwanBharoseWidgets`** ONLY on these pure-Swift/WidgetKit files (zero Firebase/SwiftData imports):
   - `Sources/Widgets/Extension/BhagwanBharoseWidgetsBundle.swift` (Main `@main` for Widget Extension ONLY)
   - `Sources/Widgets/Extension/PanchangLockScreenWidget.swift` (Widget Extension ONLY)
   - `Sources/Widgets/Extension/DailyQuoteWidget.swift` (Widget Extension ONLY)
   - `Sources/Widgets/Shared/WidgetSharedStore.swift` (Widget Extension + Main App)
   - `Sources/Widgets/Shared/CalendarWidgetLayoutPolicy.swift` (Widget Extension + Main App)
   - `Sources/Core/Preferences/UserPreferencesKeys.swift` (Widget Extension + Main App)
   - `Sources/Core/Theme/VrajaColors.swift` (Widget Extension + Main App)
   - `Sources/Core/Utils/DateTimeUtils.swift` (Widget Extension + Main App)
   - `Sources/Core/Utils/CalendarEventDateResolver.swift` (Widget Extension + Main App)
   - `Sources/Core/Utils/ChoghadiyaFormatter.swift` (Widget Extension + Main App)
   - `Sources/Data/Models/DTOs.swift` & `WallpaperCategory.swift` (Widget Extension + Main App)
   - `Sources/Domain/Panchang/*.swift` (all 7 Panchang files: Widget Extension + Main App)
3. Drag `./ios-app/Tests/*.swift` (`12` XCTest files) into **`BhagwanBharoseTests`** target. Set **Host Application** to `BhagwanBharose` (or ensure the domain files compile in the test target via `@testable import BhagwanBharose`).
4. Drag `./ios-app/Resources/Assets/` into **`BhagwanBharose`** (`Copy items if needed`, **Copy Bundle Resources** — works as either a yellow group or blue folder reference thanks to `BundleAssetLoader`).

### Step 5: Drop in Firebase & Config Credentials
1. Download your real **`GoogleService-Info.plist`** from Firebase Console → Project `bhagwan-bharose-app` → Add iOS App (`com.app.bhagwanbharose`) and drop it into `BhagwanBharose` (**Target Membership: `BhagwanBharose`**). Reference `Resources/GoogleService-Info.template.plist` for expected keys.
2. Optionally create `Config.plist` from `Resources/Config.template.plist` with your `GOOGLE_CLIENT_ID` / `GOOGLE_SERVER_CLIENT_ID`.
3. Add **URL Scheme** in Main App Target → **Info → URL Types**:
   - **URL Schemes:** Your `REVERSED_CLIENT_ID` from `GoogleService-Info.plist` (required by `GoogleSignIn-iOS`).
   - Add a second URL Scheme: `bhagwanbharose` (for `bhagwanbharose://calendar`, `bhagwanbharose://japa`, etc.).

### Step 6: Configure Signing & Capabilities
Enable these capabilities on the **Main App Target (`BhagwanBharose`)**:
1. **App Groups:** `group.com.app.bhagwanbharose` (**MUST ALSO be enabled identically on `BhagwanBharoseWidgets`**)
2. **Sign in with Apple**
3. **Push Notifications**
4. **Background Modes:** check **Background fetch** and **Remote notifications**
5. **App Attest** (Release App Check; Debug automatically falls back to `AppCheckDebugProviderFactory` in `AppAttestService.swift`)

### Step 7: Required `Info.plist` Keys (`BhagwanBharose`)
Add these entries to the Main App `Info.plist`:
- `NSLocationWhenInUseUsageDescription`: `"Used to calculate accurate local sunrise, Brahma Muhurta, Choghadiya, Ekadashi fasting, and Parana timings for your city."`
- `NSPhotoLibraryAddUsageDescription`: `"Allows saving Deity Darshan wallpapers directly to your Photos library."`
- `BGTaskSchedulerPermittedIdentifiers` (Array):
  - `com.app.bhagwanbharose.calendarRefresh`
  - `com.app.bhagwanbharose.quoteRefresh`
- `FirebaseAppDelegateProxyEnabled`: `NO` (optional/recommended since `AppDelegate` explicitly forwards APNs device tokens to `Messaging.messaging().apnsToken`).

### Step 8: Firebase Console & Backend Parity Updates
1. **`firestore.rules` (IMPORTANT):**
   The current Android repo `firestore.rules` restricts `sign_in_provider in ['password', 'google.com']` and checks `request.resource.data.platform == 'android'` on `devices`. Before going live on iOS, update your deployed `firestore.rules` to:
   - Allow `'apple.com'` (and `'anonymous'` if anonymous Firebase Auth is ever enabled, though iOS uses local-only Guest Mode by default).
   - Allow `'ios'` alongside `'android'` in the `devices/{deviceId}` write rule.
2. **Firebase Authentication:** Enable **Apple** sign-in provider (using your Apple Developer Team ID & Services ID) in Firebase Console → Authentication → Sign-in method.
3. **APNs Key:** Upload your Apple Push Notification (`.p8`) Auth Key to Firebase Console → Project Settings → Cloud Messaging → Apple app configuration.

---

## 3. Known Edge Cases & Items to Verify on First Xcode Build
1. **Mac Verification Required (Windows Build Environment):** None of the Swift code or `XCTest` suites have been compiled or executed with `xcodebuild` yet. Run **Product → Test (`Cmd+U`)** first thing tomorrow to verify all `12` domain/Panchang/calendar unit tests pass.
2. **Firebase SDK Version APIs:** If you resolve `firebase-ios-sdk` v10.x instead of v11.x, double-check `OAuthProvider.appleCredential(withIDToken:rawNonce:fullName:)` vs `OAuthProvider.credential(providerID: .apple, idToken:rawNonce:)`. With v11+, `OAuthProvider.appleCredential` is standard.
3. **Bundle Asset Size:** Keep `Resources/Assets/*.json` checked only for `BhagwanBharose` (Main App), NOT `BhagwanBharoseWidgets`, so the WidgetKit Extension stays cleanly within Apple's ~30 MB extension memory limit.
4. **Crashlytics Run Script:** Add the Firebase Crashlytics dSYM upload Run Script phase (`"${BUILD_DIR%/Build/*}/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run"`) if you want symbolicated release crash reports.
