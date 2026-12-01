import BackgroundTasks
import FirebaseCore
import FirebaseMessaging
import GoogleSignIn
import UIKit
import UserNotifications

public final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
    public static let calendarRefreshTaskIdentifier = "com.app.bhagwanbharose.calendarRefresh"
    public static let quoteRefreshTaskIdentifier = "com.app.bhagwanbharose.quoteRefresh"

    public weak var container: AppContainer?

    public func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // App Attest MUST be configured before FirebaseApp.configure()
        AppAttestService.configure()
        FirebaseApp.configure()

        UNUserNotificationCenter.current().delegate = self
        Messaging.messaging().delegate = self
        application.registerForRemoteNotifications()

        registerBackgroundTasks()
        return true
    }

    public func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        if GIDSignIn.sharedInstance.handle(url) {
            return true
        }
        return false
    }

    public func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
    }

    // MARK: - MessagingDelegate

    nonisolated public func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let fcmToken, !fcmToken.isEmpty else { return }
        Task { @MainActor [weak self] in
            await self?.container?.deviceTokenRepository.saveTokenForCurrentUser(fcmToken)
        }
    }

    // MARK: - UNUserNotificationCenterDelegate

    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }

    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let destination = userInfo["navigation_destination"] as? String
        let detail = (userInfo["type"] as? String) ?? LaunchSource.detailUnknown
        Task { @MainActor [weak self] in
            AnalyticsHelper.trackAppOpenedFromNotification(detail: detail)
            if let destination {
                self?.container?.router.handleDeepLink(destination)
            }
        }
    }

    // MARK: - BGTaskScheduler

    private func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.calendarRefreshTaskIdentifier, using: nil) { [weak self] task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self?.handleCalendarRefreshTask(refreshTask)
        }

        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.quoteRefreshTaskIdentifier, using: nil) { [weak self] task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self?.handleQuoteRefreshTask(refreshTask)
        }
    }

    private func handleCalendarRefreshTask(_ task: BGAppRefreshTask) {
        scheduleNextCalendarRefresh()
        let workTask = Task { @MainActor [weak self] in
            guard let container = self?.container else {
                task.setTaskCompleted(success: false)
                return
            }
            if container.preferencesStore.locationConsentEnabled {
                _ = await container.calendarSyncRepository.syncCalendarData(forceRefresh: false)
                await container.calendarRepository.refreshCalendarDataFromRemote()
            }
            await container.scheduleLocalReminders()
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            workTask.cancel()
        }
    }

    private func handleQuoteRefreshTask(_ task: BGAppRefreshTask) {
        scheduleNextQuoteRefresh()
        let workTask = Task { @MainActor [weak self] in
            guard let container = self?.container else {
                task.setTaskCompleted(success: false)
                return
            }
            if let quote = await container.quoteRepository.getRandomQuote() {
                container.preferencesStore.saveWidgetQuote(text: quote.text, source: quote.source)
            }
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            workTask.cancel()
        }
    }

    public func scheduleNextCalendarRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.calendarRefreshTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 12 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }

    public func scheduleNextQuoteRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.quoteRefreshTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 24 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }
}
