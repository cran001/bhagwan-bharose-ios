import FirebaseAuth
import FirebaseFirestore
import FirebaseMessaging
import Foundation
import UIKit

public struct DeviceMetadata: Sendable {
    public let platform: String
    public let appVersion: String
    public let versionCode: Int
    public let sdkInt: Int
    public let manufacturer: String
    public let model: String
}

public final class DeviceTokenRepository: @unchecked Sendable {
    private let defaults: UserDefaults

    public init(userDefaults: UserDefaults? = nil) {
        self.defaults = userDefaults
            ?? UserDefaults(suiteName: UserPreferencesKeys.appGroupIdentifier)
            ?? .standard
    }

    public func getOrCreateDeviceId() -> String {
        if let existing = defaults.string(forKey: UserPreferencesKeys.deviceId), !existing.isEmpty {
            return existing
        }
        let created = UUID().uuidString
        defaults.set(created, forKey: UserPreferencesKeys.deviceId)
        return created
    }

    public func savePendingFcmToken(_ token: String) {
        defaults.set(token, forKey: UserPreferencesKeys.pendingFcmToken)
    }

    public func getPendingFcmToken() -> String? {
        let token = defaults.string(forKey: UserPreferencesKeys.pendingFcmToken)
        return (token?.isEmpty == false) ? token : nil
    }

    public func clearPendingFcmToken() {
        defaults.removeObject(forKey: UserPreferencesKeys.pendingFcmToken)
    }

    @MainActor
    private func currentDeviceMetadata() -> DeviceMetadata {
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.7.3"
        let buildStr = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "20"
        let versionCode = Int(buildStr) ?? 20
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion
        let sdkInt = osVersion.majorVersion * 100 + osVersion.minorVersion
        let model = UIDevice.current.model
        return DeviceMetadata(
            platform: "ios",
            appVersion: appVersion,
            versionCode: versionCode,
            sdkInt: max(21, sdkInt),
            manufacturer: "Apple",
            model: model
        )
    }

    public func saveTokenForCurrentUser(_ token: String) async {
        guard !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard let uid = Auth.auth().currentUser?.uid, !uid.isEmpty else {
            savePendingFcmToken(token)
            return
        }
        try? await saveToken(uid: uid, token: token)
        clearPendingFcmToken()
    }

    public func syncCurrentTokenForCurrentUser() async {
        guard let uid = Auth.auth().currentUser?.uid, !uid.isEmpty else { return }
        let token: String?
        if let pending = getPendingFcmToken() {
            token = pending
        } else {
            token = try? await Messaging.messaging().token()
        }
        guard let resolvedToken = token, !resolvedToken.isEmpty else { return }
        try? await saveToken(uid: uid, token: resolvedToken)
        clearPendingFcmToken()
    }

    public func deleteCurrentDeviceForCurrentUser() async {
        guard let uid = Auth.auth().currentUser?.uid, !uid.isEmpty else { return }
        let deviceId = getOrCreateDeviceId()
        try? await Firestore.firestore()
            .collection("users")
            .document(uid)
            .collection("devices")
            .document(deviceId)
            .delete()
        clearPendingFcmToken()
    }

    private func saveToken(uid: String, token: String) async throws {
        let deviceId = getOrCreateDeviceId()
        let metadata = await currentDeviceMetadata()
        let payload: [String: Any] = [
            "token": token,
            "deviceId": deviceId,
            "platform": metadata.platform,
            "appVersion": metadata.appVersion,
            "versionCode": metadata.versionCode,
            "sdkInt": metadata.sdkInt,
            "manufacturer": metadata.manufacturer,
            "model": metadata.model,
            "updatedAt": FieldValue.serverTimestamp(),
            "lastSeenAt": FieldValue.serverTimestamp()
        ]
        try await Firestore.firestore()
            .collection("users")
            .document(uid)
            .collection("devices")
            .document(deviceId)
            .setData(payload, merge: true)
    }
}
