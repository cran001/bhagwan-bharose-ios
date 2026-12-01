import Foundation
import Observation

@MainActor
@Observable
public final class UserPreferencesStore {
    private let defaults: UserDefaults

    public var appTheme: String {
        didSet { defaults.set(appTheme, forKey: UserPreferencesKeys.appTheme) }
    }
    public var appLanguage: String {
        didSet { defaults.set(appLanguage, forKey: UserPreferencesKeys.appLanguage) }
    }
    public var onboardingCompleted: Bool {
        didSet { defaults.set(onboardingCompleted, forKey: UserPreferencesKeys.onboardingCompleted) }
    }
    public var permissionOnboardingComplete: Bool {
        didSet { defaults.set(permissionOnboardingComplete, forKey: UserPreferencesKeys.permissionOnboardingComplete) }
    }
    public var onboardingDisplayName: String {
        didSet { defaults.set(onboardingDisplayName, forKey: UserPreferencesKeys.onboardingDisplayName) }
    }
    public var guestModeEnabled: Bool {
        didSet { defaults.set(guestModeEnabled, forKey: UserPreferencesKeys.guestModeEnabled) }
    }
    public var locationConsentEnabled: Bool {
        didSet { defaults.set(locationConsentEnabled, forKey: UserPreferencesKeys.locationConsentEnabled) }
    }
    public var analyticsConsentEnabled: Bool {
        didSet { defaults.set(analyticsConsentEnabled, forKey: UserPreferencesKeys.analyticsConsentEnabled) }
    }
    public var ekadashiRemindersEnabled: Bool {
        didSet { defaults.set(ekadashiRemindersEnabled, forKey: UserPreferencesKeys.ekadashiRemindersEnabled) }
    }
    public var festivalRemindersEnabled: Bool {
        didSet { defaults.set(festivalRemindersEnabled, forKey: UserPreferencesKeys.festivalRemindersEnabled) }
    }
    public var paranaRemindersEnabled: Bool {
        didSet { defaults.set(paranaRemindersEnabled, forKey: UserPreferencesKeys.paranaRemindersEnabled) }
    }
    public var mangalAratiRemindersEnabled: Bool {
        didSet { defaults.set(mangalAratiRemindersEnabled, forKey: UserPreferencesKeys.mangalAratiRemindersEnabled) }
    }
    public var mangalAratiTime: String {
        didSet { defaults.set(mangalAratiTime, forKey: UserPreferencesKeys.mangalAratiTime) }
    }
    public var showQuoteOnLockScreen: Bool {
        didSet { defaults.set(showQuoteOnLockScreen, forKey: UserPreferencesKeys.showQuoteOnLockScreen) }
    }
    public var selectedWallpaperCategories: Set<String> {
        didSet { defaults.set(Array(selectedWallpaperCategories), forKey: UserPreferencesKeys.selectedWallpaperCategories) }
    }
    public var lockScreenImageUrl: String? {
        didSet { defaults.set(lockScreenImageUrl, forKey: UserPreferencesKeys.lockScreenImageUrl) }
    }
    public var homeScreenWallpaperUrl: String? {
        didSet { defaults.set(homeScreenWallpaperUrl, forKey: UserPreferencesKeys.homeScreenWallpaperUrl) }
    }
    public var japaTargetRounds: Int {
        didSet { defaults.set(japaTargetRounds, forKey: UserPreferencesKeys.japaTargetRounds) }
    }
    public var streakDays: Int {
        didSet { defaults.set(streakDays, forKey: UserPreferencesKeys.streakDays) }
    }
    public var lastStreakDate: String {
        didSet { defaults.set(lastStreakDate, forKey: UserPreferencesKeys.lastStreakDate) }
    }
    public var ekadashiGraceRemaining: Int {
        didSet { defaults.set(ekadashiGraceRemaining, forKey: UserPreferencesKeys.ekadashiGraceRemaining) }
    }
    public var currentPathId: String {
        didSet { defaults.set(currentPathId, forKey: UserPreferencesKeys.currentPathId) }
    }
    public var currentPathDay: Int {
        didSet { defaults.set(currentPathDay, forKey: UserPreferencesKeys.currentPathDay) }
    }
    public var pathStartDate: String {
        didSet { defaults.set(pathStartDate, forKey: UserPreferencesKeys.pathStartDate) }
    }
    public var appreciatedStoryIds: Set<Int64> {
        didSet {
            let stringIds = appreciatedStoryIds.map { String($0) }
            defaults.set(stringIds, forKey: UserPreferencesKeys.appreciatedStoryIds)
        }
    }
    public var readerFontScale: Double {
        didSet { defaults.set(readerFontScale, forKey: UserPreferencesKeys.readerFontScale) }
    }
    public var calendarLocationTitle: String? {
        didSet { defaults.set(calendarLocationTitle, forKey: UserPreferencesKeys.calendarUserLocationTitle) }
    }
    public var calendarUserTimeZone: String? {
        didSet { defaults.set(calendarUserTimeZone, forKey: UserPreferencesKeys.calendarUserTimeZone) }
    }

    public init(userDefaults: UserDefaults? = nil) {
        let resolvedDefaults = userDefaults
            ?? UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier)
            ?? .standard
        self.defaults = resolvedDefaults

        self.appTheme = resolvedDefaults.string(forKey: UserPreferencesKeys.appTheme) ?? PreferenceDefaults.appTheme
        self.appLanguage = resolvedDefaults.string(forKey: UserPreferencesKeys.appLanguage) ?? PreferenceDefaults.appLanguage
        self.onboardingCompleted = resolvedDefaults.bool(forKey: UserPreferencesKeys.onboardingCompleted)
        self.permissionOnboardingComplete = resolvedDefaults.bool(forKey: UserPreferencesKeys.permissionOnboardingComplete)
        self.onboardingDisplayName = resolvedDefaults.string(forKey: UserPreferencesKeys.onboardingDisplayName) ?? ""
        self.guestModeEnabled = resolvedDefaults.bool(forKey: UserPreferencesKeys.guestModeEnabled)
        self.locationConsentEnabled = resolvedDefaults.bool(forKey: UserPreferencesKeys.locationConsentEnabled)
        self.analyticsConsentEnabled = resolvedDefaults.bool(forKey: UserPreferencesKeys.analyticsConsentEnabled)

        self.ekadashiRemindersEnabled = resolvedDefaults.object(forKey: UserPreferencesKeys.ekadashiRemindersEnabled) as? Bool
            ?? PreferenceDefaults.ekadashiRemindersEnabled
        self.festivalRemindersEnabled = resolvedDefaults.object(forKey: UserPreferencesKeys.festivalRemindersEnabled) as? Bool
            ?? PreferenceDefaults.festivalRemindersEnabled
        self.paranaRemindersEnabled = resolvedDefaults.object(forKey: UserPreferencesKeys.paranaRemindersEnabled) as? Bool
            ?? PreferenceDefaults.paranaRemindersEnabled
        self.mangalAratiRemindersEnabled = resolvedDefaults.bool(forKey: UserPreferencesKeys.mangalAratiRemindersEnabled)
        self.mangalAratiTime = resolvedDefaults.string(forKey: UserPreferencesKeys.mangalAratiTime) ?? PreferenceDefaults.mangalAratiTime

        self.showQuoteOnLockScreen = resolvedDefaults.object(forKey: UserPreferencesKeys.showQuoteOnLockScreen) as? Bool
            ?? PreferenceDefaults.showQuoteOnLockScreen
        let storedCats = resolvedDefaults.stringArray(forKey: UserPreferencesKeys.selectedWallpaperCategories) ?? []
        self.selectedWallpaperCategories = Set(storedCats)
        self.lockScreenImageUrl = resolvedDefaults.string(forKey: UserPreferencesKeys.lockScreenImageUrl)
        self.homeScreenWallpaperUrl = resolvedDefaults.string(forKey: UserPreferencesKeys.homeScreenWallpaperUrl)

        let storedTarget = resolvedDefaults.integer(forKey: UserPreferencesKeys.japaTargetRounds)
        self.japaTargetRounds = storedTarget > 0 ? storedTarget : PreferenceDefaults.japaTargetRounds
        self.streakDays = resolvedDefaults.integer(forKey: UserPreferencesKeys.streakDays)
        self.lastStreakDate = resolvedDefaults.string(forKey: UserPreferencesKeys.lastStreakDate) ?? ""
        self.ekadashiGraceRemaining = resolvedDefaults.object(forKey: UserPreferencesKeys.ekadashiGraceRemaining) as? Int
            ?? PreferenceDefaults.ekadashiGraceRemaining

        self.currentPathId = resolvedDefaults.string(forKey: UserPreferencesKeys.currentPathId) ?? ""
        self.currentPathDay = resolvedDefaults.integer(forKey: UserPreferencesKeys.currentPathDay)
        self.pathStartDate = resolvedDefaults.string(forKey: UserPreferencesKeys.pathStartDate) ?? ""

        let storedAppreciated = resolvedDefaults.stringArray(forKey: UserPreferencesKeys.appreciatedStoryIds) ?? []
        self.appreciatedStoryIds = Set(storedAppreciated.compactMap { Int64($0) })

        let storedScale = resolvedDefaults.double(forKey: UserPreferencesKeys.readerFontScale)
        self.readerFontScale = storedScale > 0 ? storedScale : PreferenceDefaults.readerFontScale

        self.calendarLocationTitle = resolvedDefaults.string(forKey: UserPreferencesKeys.calendarUserLocationTitle)
        self.calendarUserTimeZone = resolvedDefaults.string(forKey: UserPreferencesKeys.calendarUserTimeZone)
    }

    public func toggleAppreciatedStory(_ storyId: Int64) {
        var next = appreciatedStoryIds
        if next.contains(storyId) {
            next.remove(storyId)
        } else {
            next.insert(storyId)
        }
        appreciatedStoryIds = next
    }

    public func updateStreakData(days: Int, lastDate: String, graceRemaining: Int) {
        streakDays = days
        lastStreakDate = lastDate
        ekadashiGraceRemaining = graceRemaining
    }

    public func updateSadhanaPath(pathId: String, day: Int, startDate: String) {
        currentPathId = pathId
        currentPathDay = day
        pathStartDate = startDate
    }

    public func saveCalendarCoordinates(latitude: Double, longitude: Double) {
        defaults.set(latitude, forKey: UserPreferencesKeys.calendarUserLatitude)
        defaults.set(longitude, forKey: UserPreferencesKeys.calendarUserLongitude)
        defaults.set(true, forKey: UserPreferencesKeys.hasSavedCoordinates)
    }

    public func getSavedCoordinates() -> (latitude: Double, longitude: Double)? {
        guard defaults.bool(forKey: UserPreferencesKeys.hasSavedCoordinates) else { return nil }
        let lat = defaults.double(forKey: UserPreferencesKeys.calendarUserLatitude)
        let lon = defaults.double(forKey: UserPreferencesKeys.calendarUserLongitude)
        guard (-90.0...90.0).contains(lat), (-180.0...180.0).contains(lon) else { return nil }
        return (lat, lon)
    }

    public func clearLocationConsentData() {
        defaults.removeObject(forKey: UserPreferencesKeys.calendarUserTimeZone)
        defaults.removeObject(forKey: UserPreferencesKeys.calendarUserLocationTitle)
        defaults.removeObject(forKey: UserPreferencesKeys.calendarLastSyncEpochDay)
        defaults.removeObject(forKey: UserPreferencesKeys.calendarUserLatitude)
        defaults.removeObject(forKey: UserPreferencesKeys.calendarUserLongitude)
        defaults.set(false, forKey: UserPreferencesKeys.hasSavedCoordinates)
        calendarLocationTitle = nil
        calendarUserTimeZone = nil
    }

    public func saveWidgetQuote(text: String, source: String) {
        defaults.set(text, forKey: UserPreferencesKeys.quoteWidgetText)
        defaults.set(source, forKey: UserPreferencesKeys.quoteWidgetSource)
    }

    public func saveWidgetDarshanWallpaper(url: String, title: String, localFilename: String?) {
        defaults.set(url, forKey: UserPreferencesKeys.widgetDarshanWallpaperUrl)
        defaults.set(title, forKey: UserPreferencesKeys.widgetDarshanWallpaperTitle)
        if let localFilename {
            defaults.set(localFilename, forKey: UserPreferencesKeys.widgetDarshanLocalFilename)
        }
    }

    public func clearAll() {
        let keys = [
            UserPreferencesKeys.lockScreenImageUrl,
            UserPreferencesKeys.homeScreenWallpaperUrl,
            UserPreferencesKeys.appTheme,
            UserPreferencesKeys.appLanguage,
            UserPreferencesKeys.ekadashiRemindersEnabled,
            UserPreferencesKeys.festivalRemindersEnabled,
            UserPreferencesKeys.paranaRemindersEnabled,
            UserPreferencesKeys.mangalAratiRemindersEnabled,
            UserPreferencesKeys.mangalAratiTime,
            UserPreferencesKeys.showQuoteOnLockScreen,
            UserPreferencesKeys.locationConsentEnabled,
            UserPreferencesKeys.analyticsConsentEnabled,
            UserPreferencesKeys.guestModeEnabled,
            UserPreferencesKeys.selectedWallpaperCategories,
            UserPreferencesKeys.onboardingCompleted,
            UserPreferencesKeys.permissionOnboardingComplete,
            UserPreferencesKeys.onboardingDisplayName,
            UserPreferencesKeys.japaTargetRounds,
            UserPreferencesKeys.streakDays,
            UserPreferencesKeys.lastStreakDate,
            UserPreferencesKeys.ekadashiGraceRemaining,
            UserPreferencesKeys.currentPathId,
            UserPreferencesKeys.currentPathDay,
            UserPreferencesKeys.pathStartDate,
            UserPreferencesKeys.appreciatedStoryIds,
            UserPreferencesKeys.readerFontScale,
            UserPreferencesKeys.cachedProfilePayload
        ]
        for key in keys {
            defaults.removeObject(forKey: key)
        }
        clearLocationConsentData()

        appTheme = PreferenceDefaults.appTheme
        appLanguage = PreferenceDefaults.appLanguage
        onboardingCompleted = false
        permissionOnboardingComplete = false
        onboardingDisplayName = ""
        guestModeEnabled = false
        locationConsentEnabled = false
        analyticsConsentEnabled = false
        ekadashiRemindersEnabled = PreferenceDefaults.ekadashiRemindersEnabled
        festivalRemindersEnabled = PreferenceDefaults.festivalRemindersEnabled
        paranaRemindersEnabled = PreferenceDefaults.paranaRemindersEnabled
        mangalAratiRemindersEnabled = PreferenceDefaults.mangalAratiRemindersEnabled
        mangalAratiTime = PreferenceDefaults.mangalAratiTime
        showQuoteOnLockScreen = PreferenceDefaults.showQuoteOnLockScreen
        selectedWallpaperCategories = []
        lockScreenImageUrl = nil
        homeScreenWallpaperUrl = nil
        japaTargetRounds = PreferenceDefaults.japaTargetRounds
        streakDays = 0
        lastStreakDate = ""
        ekadashiGraceRemaining = PreferenceDefaults.ekadashiGraceRemaining
        currentPathId = ""
        currentPathDay = 0
        pathStartDate = ""
        appreciatedStoryIds = []
        readerFontScale = PreferenceDefaults.readerFontScale
    }
}
