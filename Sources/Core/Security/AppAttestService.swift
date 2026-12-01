import DeviceCheck
import FirebaseAppCheck
import Foundation

/// Replaces Android Play Integrity with Apple App Attest (DeviceCheck) in release builds
/// and Firebase AppCheckDebugProviderFactory in debug/simulator builds.
public final class BhagwanAppCheckProviderFactory: NSObject, AppCheckProviderFactory {
    public func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
        #if DEBUG
        return AppCheckDebugProvider(app: app)
        #else
        if #available(iOS 14.0, *), DCAppAttestService.shared.isSupported {
            return AppAttestProvider(app: app)
        }
        return DeviceCheckProvider(app: app)
        #endif
    }
}

public enum AppAttestService {
    /// Must be called BEFORE `FirebaseApp.configure()`.
    public static func configure() {
        AppCheck.setAppCheckProviderFactory(BhagwanAppCheckProviderFactory())
    }

    public static var isAppAttestSupported: Bool {
        if #available(iOS 14.0, *) {
            return DCAppAttestService.shared.isSupported
        }
        return false
    }
}
