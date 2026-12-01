# Swift Package Manager (SPM) Dependencies

Add these Swift packages in Xcode (`File → Add Package Dependencies...`) after creating the iOS project:

| Package | GitHub SPM Repository URL | Minimum Version | Required Products | Target(s) |
|---|---|---|---|---|
| **Firebase iOS SDK** | `https://github.com/firebase/firebase-ios-sdk.git` | `11.0.0` (or latest `11.x`) | `FirebaseAuth`, `FirebaseFirestore`, `FirebaseStorage`, `FirebaseFunctions`, `FirebaseMessaging`, `FirebaseRemoteConfig`, `FirebaseAnalytics`, `FirebaseCrashlytics`, `FirebaseAppCheck` | Main App Target |
| **Google Sign-In for iOS** | `https://github.com/google/GoogleSignIn-iOS.git` | `8.0.0` (or latest `7.x/8.x`) | `GoogleSignIn`, `GoogleSignInSwift` | Main App Target |
| **Kingfisher** | `https://github.com/onevcat/Kingfisher.git` | `8.0.0` (or `7.12.0+`) | `Kingfisher` | Main App Target |

> **Apple Native Frameworks (No SPM required — link automatically via `import`):**
> - `SwiftUI`, `SwiftData`, `Observation`, `Foundation`, `Combine`
> - `AuthenticationServices` (Sign in with Apple)
> - `CryptoKit` (SHA-256 nonce for Apple Sign-In)
> - `DeviceCheck` (Apple App Attest)
> - `CoreLocation` (GPS + `CLGeocoder` reverse/forward geocoding)
> - `Network` (`NWPathMonitor` for offline/limited status)
> - `Photos` (`PHPhotoLibrary` for "Save to Photos")
> - `UserNotifications` (`UNUserNotificationCenter` for Ekadashi/Parana/Festival/Mangal Arati reminders)
> - `BackgroundTasks` (`BGTaskScheduler` for background calendar & quote refresh)
> - `StoreKit` (`AppStore.requestReview(in:)` for in-app review prompt)
> - `WebKit` (`WKWebView` for Privacy Policy & Terms of Service)
> - `WidgetKit` (Lock Screen & Home Screen Widgets extension)
