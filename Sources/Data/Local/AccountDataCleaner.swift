import Foundation
import UserNotifications

/// Coordinates complete local cleanup on sign-out or account deletion:
/// clears SwiftData user activity tables, preferences, cached images, and pending notifications.
public actor AccountDataCleaner {

    private let persistence: PersistenceController
    private let preferencesStore: UserPreferencesStore
    private let imageCacheManager: ImageCacheManager

    public init(
        persistence: PersistenceController,
        preferencesStore: UserPreferencesStore,
        imageCacheManager: ImageCacheManager
    ) {
        self.persistence = persistence
        self.preferencesStore = preferencesStore
        self.imageCacheManager = imageCacheManager
    }

    public func clearAllLocalUserData() async {
        try? await persistence.database.clearUserActivityTables()
        try? await persistence.database.clearImagesLocalPaths()
        await imageCacheManager.clearAllCaches()

        await MainActor.run {
            preferencesStore.clearAll()
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        }
    }
}
