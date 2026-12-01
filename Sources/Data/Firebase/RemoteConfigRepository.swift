import FirebaseCrashlytics
import FirebaseRemoteConfig
import Foundation
import Observation

public enum RemoteConfigSwitch: Sendable {
    case lockScreen
    case wallpaperRotation
    case community
}

@MainActor
@Observable
public final class RemoteConfigRepository {
    public static let keyLockScreenEnabled = "lock_screen_enabled"
    public static let keyWallpaperRotationEnabled = "wallpaper_rotation_enabled"
    public static let keyCommunityEnabled = "community_enabled"

    public private(set) var lockScreenEnabled: Bool = true
    public private(set) var wallpaperRotationEnabled: Bool = true
    public private(set) var communityEnabled: Bool = false

    private let remoteConfig: RemoteConfig
    private let defaults: UserDefaults
    private var isInitialized = false
    private var listenerRegistration: ConfigUpdateListenerRegistration?

    public init(userDefaults: UserDefaults? = nil) {
        self.defaults = userDefaults
            ?? UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier)
            ?? .standard
        let rc = RemoteConfig.remoteConfig()
        let settings = RemoteConfigSettings()
        #if DEBUG
        settings.minimumFetchInterval = 0
        #else
        settings.minimumFetchInterval = 3600
        #endif
        rc.configSettings = settings
        rc.setDefaults([
            Self.keyLockScreenEnabled: true as NSObject,
            Self.keyWallpaperRotationEnabled: true as NSObject,
            Self.keyCommunityEnabled: false as NSObject
        ])
        self.remoteConfig = rc
        applyEffectiveValues()
    }

    public func initialize() async {
        guard !isInitialized else { return }
        isInitialized = true
        syncFromRemoteConfig()
        startRealtimeUpdates()
        await refresh()
    }

    public func refresh(force: Bool = false) async {
        do {
            if force {
                _ = try await remoteConfig.fetch(withExpirationDuration: 0)
                _ = try await remoteConfig.activate()
            } else {
                _ = try await remoteConfig.fetchAndActivate()
            }
        } catch {
            // Retain defaults / cached values silently on failure
        }
        syncFromRemoteConfig()
    }

    public func setOverride(_ feature: RemoteConfigSwitch, value: Bool?) {
        let key: String
        switch feature {
        case .lockScreen: key = UserPreferencesKeys.overrideLockScreen
        case .wallpaperRotation: key = UserPreferencesKeys.overrideWallpaperRotation
        case .community: key = UserPreferencesKeys.overrideCommunity
        }
        if let value {
            defaults.set(value ? "true" : "false", forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
        applyEffectiveValues()
    }

    public func clearOverrides() {
        defaults.removeObject(forKey: UserPreferencesKeys.overrideLockScreen)
        defaults.removeObject(forKey: UserPreferencesKeys.overrideWallpaperRotation)
        defaults.removeObject(forKey: UserPreferencesKeys.overrideCommunity)
        applyEffectiveValues()
    }

    private func syncFromRemoteConfig() {
        applyEffectiveValues()
    }

    private func applyEffectiveValues() {
        let remoteLock = remoteConfig.configValue(forKey: Self.keyLockScreenEnabled).boolValue
        let remoteWallpaper = remoteConfig.configValue(forKey: Self.keyWallpaperRotationEnabled).boolValue
        let remoteCommunity = remoteConfig.configValue(forKey: Self.keyCommunityEnabled).boolValue

        let lockOverride = parseNullableBool(defaults.string(forKey: UserPreferencesKeys.overrideLockScreen))
        let wallpaperOverride = parseNullableBool(defaults.string(forKey: UserPreferencesKeys.overrideWallpaperRotation))
        let communityOverride = parseNullableBool(defaults.string(forKey: UserPreferencesKeys.overrideCommunity))

        lockScreenEnabled = lockOverride ?? remoteLock
        wallpaperRotationEnabled = wallpaperOverride ?? remoteWallpaper
        communityEnabled = communityOverride ?? remoteCommunity

        Crashlytics.crashlytics().setCustomValue(lockScreenEnabled, forKey: Self.keyLockScreenEnabled)
        Crashlytics.crashlytics().setCustomValue(wallpaperRotationEnabled, forKey: Self.keyWallpaperRotationEnabled)
        Crashlytics.crashlytics().setCustomValue(communityEnabled, forKey: Self.keyCommunityEnabled)
    }

    private func startRealtimeUpdates() {
        guard listenerRegistration == nil else { return }
        listenerRegistration = remoteConfig.addOnConfigUpdateListener { [weak self] update, error in
            guard error == nil, let update else { return }
            let relevantKeys: Set<String> = [
                Self.keyLockScreenEnabled,
                Self.keyWallpaperRotationEnabled,
                Self.keyCommunityEnabled
            ]
            guard !update.updatedKeys.intersection(relevantKeys).isEmpty else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                _ = try? await self.remoteConfig.activate()
                self.syncFromRemoteConfig()
            }
        }
    }

    private func parseNullableBool(_ raw: String?) -> Bool? {
        switch raw {
        case "true": return true
        case "false": return false
        default: return nil
        }
    }
}
