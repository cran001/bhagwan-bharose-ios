import FirebaseAnalytics
import Foundation

public enum LaunchSource {
    public static let sourceNotification = "notification"
    public static let sourceWidget = "widget"
    public static let widgetCalendar = "calendar_widget"
    public static let widgetQuote = "quote_widget"
    public static let detailUnknown = "unknown"
}

public enum AnalyticsHelper {
    public static func trackScreenView(_ screenName: String) {
        Analytics.logEvent(AnalyticsEventScreenView, parameters: [
            AnalyticsParameterScreenName: screenName
        ])
    }

    public static func trackScreenOfflineShown(_ screenName: String) {
        Analytics.logEvent("screen_offline_shown", parameters: [
            "screen": screenName
        ])
    }

    public static func trackAppOpenedFromNotification(detail: String) {
        Analytics.logEvent("app_opened_from_notification", parameters: [
            "detail": detail
        ])
    }

    public static func trackAppOpenedFromWidget(detail: String) {
        Analytics.logEvent("app_opened_from_widget", parameters: [
            "detail": detail
        ])
    }

    public static func trackOnboardingStarted() {
        Analytics.logEvent("onboarding_started", parameters: nil)
    }

    public static func trackOnboardingCompleted(locationResolved: Bool) {
        Analytics.logEvent("onboarding_completed", parameters: [
            "location_resolved": locationResolved
        ])
    }

    public static func trackSettingsChanged(setting: String, value: String) {
        Analytics.logEvent("setting_changed", parameters: [
            "setting": setting,
            "value": value
        ])
    }

    public static func trackLockScreenEnabled() {
        Analytics.logEvent("lock_screen_enabled", parameters: nil)
    }

    public static func trackJapaSessionCompleted(rounds: Int) {
        Analytics.logEvent("japa_session_completed", parameters: [
            "rounds": rounds
        ])
    }

    public static func trackFirstJapaCompleted() {
        Analytics.logEvent("first_japa_completed", parameters: nil)
    }

    public static func trackManualJapaAdded(rounds: Int) {
        Analytics.logEvent("manual_japa_added", parameters: [
            "rounds": rounds
        ])
    }

    public static func trackFeedBookmarkToggled(title: String, bookmarked: Bool) {
        Analytics.logEvent("feed_bookmark_toggled", parameters: [
            "title": String(title.prefix(64)),
            "bookmarked": bookmarked
        ])
    }

    public static func trackFeedStoryOpened(title: String) {
        Analytics.logEvent("feed_story_opened", parameters: [
            "title": String(title.prefix(64))
        ])
    }

    public static func trackShareCardGenerated(kind: String) {
        Analytics.logEvent("share_card_generated", parameters: [
            "kind": kind
        ])
    }

    public static func trackReviewPromptShown() {
        Analytics.logEvent("review_prompt_shown", parameters: nil)
    }

    public static func trackReviewFlowCompleted() {
        Analytics.logEvent("review_flow_completed", parameters: nil)
    }

    public static func trackAccountDeletionInitiated() {
        Analytics.logEvent("account_deletion_initiated", parameters: nil)
    }

    public static func trackAccountDeleted() {
        Analytics.logEvent("account_deleted", parameters: nil)
    }
}
