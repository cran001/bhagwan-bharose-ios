import Foundation

public enum UserPreferencesKeys {
    public static let appGroupIdentifier = "group.com.app.bhagwanbharose"

    public static let lockScreenImageUrl = "lock_screen_image_url"
    public static let homeScreenWallpaperUrl = "home_screen_wallpaper_url"
    public static let appTheme = "app_theme"
    public static let appLanguage = "app_language"
    public static let dynamicThemeEnabled = "dynamic_theme_enabled"

    public static let ekadashiRemindersEnabled = "ekadashi_reminders_enabled"
    public static let festivalRemindersEnabled = "festival_reminders_enabled"
    public static let paranaRemindersEnabled = "parana_reminders_enabled"
    public static let mangalAratiRemindersEnabled = "mangal_arati_reminders_enabled"
    public static let mangalAratiTime = "mangal_arati_time"

    public static let customLockScreenEnabled = "custom_lock_screen_enabled"
    public static let showQuoteOnLockScreen = "show_quote_on_lock_screen"
    public static let locationConsentEnabled = "location_consent_enabled"
    public static let analyticsConsentEnabled = "analytics_consent_enabled"
    public static let guestModeEnabled = "guest_mode_enabled"

    public static let homeScreenWallpaperEnabled = "home_screen_wallpaper_enabled"
    public static let autoWallpaperRotationEnabled = "auto_wallpaper_rotation_enabled"
    public static let wallpaperRotationInterval = "wallpaper_rotation_interval"
    public static let selectedWallpaperCategories = "selected_wallpaper_categories"

    public static let lastAppliedLockWallpaper = "last_applied_lock_wallpaper"
    public static let lastAppliedLockWallpaperMillis = "last_applied_lock_wallpaper_millis"

    public static let onboardingCompleted = "onboarding_completed"
    public static let permissionOnboardingComplete = "permission_onboarding_complete"
    public static let onboardingDisplayName = "onboarding_display_name"

    public static let rahuKaalAlertEnabled = "rahu_kaal_alert_enabled"
    public static let dailyPanchangAtSunriseEnabled = "daily_panchang_at_sunrise_enabled"
    public static let locationBasedTimingEnabled = "location_based_timing_enabled"
    public static let lockScreenPermissionRequested = "lock_screen_permission_requested"

    public static let wallpaperRotationCount = "wallpaper_rotation_count"
    public static let japaTargetRounds = "japa_target_rounds"

    public static let hasSeenReminderPrompt = "has_seen_reminder_prompt"
    public static let japaReminderHour = "japa_reminder_hour"
    public static let japaReminderMinute = "japa_reminder_minute"

    public static let streakDays = "streak_days"
    public static let lastStreakDate = "last_streak_date"
    public static let ekadashiGraceRemaining = "ekadashi_grace_remaining"

    public static let currentPathId = "current_path_id"
    public static let currentPathDay = "current_path_day"
    public static let pathStartDate = "path_start_date"

    public static let appreciatedStoryIds = "appreciated_story_ids"
    public static let exactAlarmBannerDismissedAt = "exact_alarm_banner_dismissed_at"
    public static let readerFontScale = "reader_font_scale"

    // Calendar Sync Preferences (parity with CalendarSyncPrefs)
    public static let calendarLastSyncEpochDay = "calendar_last_sync_date_epoch_day"
    public static let calendarUserTimeZone = "calendar_user_timezone"
    public static let calendarUserLocationTitle = "calendar_user_location_title"
    public static let calendarUserLatitude = "calendar_user_latitude"
    public static let calendarUserLongitude = "calendar_user_longitude"
    public static let hasSavedCoordinates = "calendar_has_saved_coordinates"

    // Cached profile JSON
    public static let cachedProfilePayload = "cached_profile_payload"

    // Device identity & push token
    public static let deviceId = "bhagwan_bharose_device_id"
    public static let pendingFcmToken = "pending_fcm_token"

    // Remote Config Debug Overrides
    public static let overrideLockScreen = "debug_override_lock_screen_enabled"
    public static let overrideWallpaperRotation = "debug_override_wallpaper_rotation_enabled"
    public static let overrideCommunity = "debug_override_community_enabled"

    // Widget state keys
    public static let quoteWidgetText = "quote_widget_text"
    public static let quoteWidgetSource = "quote_widget_source"
    public static let widgetDarshanWallpaperUrl = "widget_darshan_wallpaper_url"
    public static let widgetDarshanWallpaperTitle = "widget_darshan_wallpaper_title"
    public static let widgetDarshanLocalFilename = "widget_darshan_local_filename"
}

public enum PreferenceDefaults {
    public static let appTheme = "System"
    public static let appLanguage = ""
    public static let dynamicThemeEnabled = false
    public static let ekadashiRemindersEnabled = true
    public static let festivalRemindersEnabled = true
    public static let paranaRemindersEnabled = true
    public static let mangalAratiRemindersEnabled = false
    public static let mangalAratiTime = "04:30"
    public static let customLockScreenEnabled = false
    public static let showQuoteOnLockScreen = true
    public static let locationConsentEnabled = false
    public static let analyticsConsentEnabled = false
    public static let guestModeEnabled = false
    public static let homeScreenWallpaperEnabled = false
    public static let autoWallpaperRotationEnabled = false
    public static let wallpaperRotationInterval = "Every Hour"
    public static let onboardingCompleted = false
    public static let permissionOnboardingComplete = false
    public static let japaTargetRounds = 16
    public static let ekadashiGraceRemaining = 2
    public static let readerFontScale: Double = 1.0
}
