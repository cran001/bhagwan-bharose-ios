import FirebaseAnalytics
import FirebaseAuth
import FirebaseCrashlytics
import FirebaseFirestore
import FirebaseFunctions
import FirebaseMessaging
import Foundation

public enum AuthRepositoryError: Error, LocalizedError, Sendable {
    case accountUnavailable
    case notAuthenticated
    case googleNotLinked
    case cannotUnlinkOnlyProvider
    case deletionServiceUnavailable
    case invalidDeletionResponse(String)

    public var errorDescription: String? {
        switch self {
        case .accountUnavailable:
            return "Sign-in succeeded but the user account is unavailable."
        case .notAuthenticated:
            return "No authenticated user found."
        case .googleNotLinked:
            return "Google account is not linked."
        case .cannotUnlinkOnlyProvider:
            return "Link another sign-in method before disconnecting Google."
        case .deletionServiceUnavailable:
            return "Account deletion service is not deployed for this Firebase project yet. Please use the delete-account web page or contact support."
        case .invalidDeletionResponse(let reason):
            return reason
        }
    }
}

public final class AuthRepository: @unchecked Sendable {
    private static let consentLogCollection = "consentLog"
    private static let deleteUserAccountFunction = "deleteUserAccount"
    private static let exportSubcollections = ["japaSessions", "consentLog", "devices"]

    private let deviceTokenRepository: DeviceTokenRepository

    public init(deviceTokenRepository: DeviceTokenRepository) {
        self.deviceTokenRepository = deviceTokenRepository
    }

    public func currentUser() -> User? {
        Auth.auth().currentUser
    }

    public func signOut() throws {
        Crashlytics.crashlytics().setUserID("")
        try Auth.auth().signOut()
    }

    public func signIn(email: String, password: String) async throws -> AuthDataResult {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        await handleSignedInUser(result.user)
        return result
    }

    public func signUp(email: String, password: String, consent: UserConsent) async throws -> AuthDataResult {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        let uid = result.user.uid
        try await saveConsentDocument(uid: uid, consent: consent)
        applyAnalyticsConsent(consent.analyticsConsent, uid: uid)
        await syncCurrentDeviceTokenNonFatal()
        return result
    }

    public func sendPasswordReset(email: String) async throws {
        try await Auth.auth().sendPasswordReset(withEmail: email)
    }

    public func signInWithCredential(_ credential: AuthCredential) async throws -> AuthDataResult {
        let result = try await Auth.auth().signIn(with: credential)
        await handleSignedInUser(result.user)
        return result
    }

    public func signInAnonymously() async throws -> AuthDataResult {
        let result = try await Auth.auth().signInAnonymously()
        await handleSignedInUser(result.user)
        return result
    }

    public func saveConsentForCurrentUser(_ consent: UserConsent) async throws {
        guard let user = Auth.auth().currentUser else {
            throw AuthRepositoryError.notAuthenticated
        }
        try await saveConsentDocument(uid: user.uid, consent: consent)
        applyAnalyticsConsent(consent.analyticsConsent, uid: user.uid)
    }

    public func updateLocationConsent(enabled: Bool) async throws {
        guard let user = Auth.auth().currentUser else {
            throw AuthRepositoryError.notAuthenticated
        }
        let userDoc = Firestore.firestore().collection("users").document(user.uid)
        try await userDoc.setData(["locationConsent": enabled], merge: true)
        if !enabled {
            try await userDoc.collection(Self.consentLogCollection)
                .addDocument(data: ConsentLog(type: ConsentLog.typeLocationWithdrawn).toFirestoreMap())
        }
    }

    public func updateAnalyticsConsent(enabled: Bool) async throws {
        guard let user = Auth.auth().currentUser else {
            throw AuthRepositoryError.notAuthenticated
        }
        let userDoc = Firestore.firestore().collection("users").document(user.uid)
        try await userDoc.setData(["analyticsConsent": enabled], merge: true)
        applyAnalyticsConsent(enabled, uid: user.uid)
        if !enabled {
            try await userDoc.collection(Self.consentLogCollection)
                .addDocument(data: ConsentLog(type: ConsentLog.typeAnalyticsWithdrawn).toFirestoreMap())
        }
    }

    public func logPrimaryConsentWithdrawalRequest() async throws {
        guard let user = Auth.auth().currentUser else {
            throw AuthRepositoryError.notAuthenticated
        }
        try await Firestore.firestore()
            .collection("users")
            .document(user.uid)
            .collection(Self.consentLogCollection)
            .addDocument(data: ConsentLog(type: ConsentLog.typePrimaryWithdrawalRequested).toFirestoreMap())
    }

    public func disconnectGoogleProvider() async throws {
        guard let user = Auth.auth().currentUser else {
            throw AuthRepositoryError.notAuthenticated
        }
        let providers = Set(user.providerData.map(\.providerID))
        guard providers.contains(GoogleAuthProviderID) else {
            throw AuthRepositoryError.googleNotLinked
        }
        let hasAlternative = providers.contains { $0 != GoogleAuthProviderID && $0 != "firebase" }
        guard hasAlternative else {
            throw AuthRepositoryError.cannotUnlinkOnlyProvider
        }
        _ = try await user.unlink(fromProvider: GoogleAuthProviderID)
    }

    public func updatePhoneNumber(credential: PhoneAuthCredential) async throws {
        guard let user = Auth.auth().currentUser else {
            throw AuthRepositoryError.notAuthenticated
        }
        try await user.updatePhoneNumber(credential)
    }

    public func exportMyData() async throws -> String {
        guard let user = Auth.auth().currentUser else {
            throw AuthRepositoryError.notAuthenticated
        }
        let db = Firestore.firestore()
        let profileSnapshot = try await db.collection("users").document(user.uid).getDocument()
        var rootDict = sanitizeForJSON(profileSnapshot.data() ?? [:]) as? [String: Any] ?? [:]
        rootDict["uid"] = user.uid
        rootDict["email"] = user.email ?? NSNull()
        rootDict["phoneNumber"] = user.phoneNumber ?? NSNull()

        for subcollection in Self.exportSubcollections {
            let docs = try await db.collection("users")
                .document(user.uid)
                .collection(subcollection)
                .getDocuments()
            let items: [[String: Any]] = docs.documents.map { doc in
                var item = sanitizeForJSON(doc.data()) as? [String: Any] ?? [:]
                item["id"] = doc.documentID
                return item
            }
            rootDict[subcollection] = items
        }

        let jsonData = try JSONSerialization.data(withJSONObject: rootDict, options: [.prettyPrinted, .sortedKeys])
        return String(data: jsonData, encoding: .utf8) ?? "{}"
    }

    public func deleteAccount() async throws {
        guard let user = Auth.auth().currentUser else {
            throw AuthRepositoryError.notAuthenticated
        }
        try await requestAccountDeletionCascade(uid: user.uid)
        await deviceTokenRepository.deleteCurrentDeviceForCurrentUser()
        try? await Messaging.messaging().deleteToken()
        try? signOut()
    }

    private func requestAccountDeletionCascade(uid: String) async throws {
        let result: HTTPSCallableResult
        do {
            result = try await Functions.functions()
                .httpsCallable(Self.deleteUserAccountFunction)
                .call(["uid": uid])
        } catch let error as NSError {
            if error.domain == FunctionsErrorDomain,
               error.code == FunctionsErrorCode.notFound.rawValue {
                throw AuthRepositoryError.deletionServiceUnavailable
            }
            throw error
        }

        guard let data = result.data as? [String: Any] else {
            throw AuthRepositoryError.invalidDeletionResponse("Account deletion function returned an invalid response.")
        }
        let success = data["success"] as? Bool ?? false
        if !success {
            let reason = data["error"] as? String ?? "Account deletion cascade failed."
            throw AuthRepositoryError.invalidDeletionResponse(reason)
        }
    }

    private func saveConsentDocument(uid: String, consent: UserConsent) async throws {
        try await Firestore.firestore()
            .collection("users")
            .document(uid)
            .setData(consent.toUserDocument(), merge: true)
    }

    private func handleSignedInUser(_ user: User?) async {
        guard let user else {
            applyAnalyticsConsent(false, uid: nil)
            return
        }
        await applyStoredObservabilityConsent(uid: user.uid)
        await syncCurrentDeviceTokenNonFatal()
    }

    private func applyStoredObservabilityConsent(uid: String) async {
        let analyticsConsent = (try? await Firestore.firestore()
            .collection("users")
            .document(uid)
            .getDocument()
            .data()?["analyticsConsent"] as? Bool) ?? false
        applyAnalyticsConsent(analyticsConsent, uid: uid)
    }

    public func applyAnalyticsConsent(_ enabled: Bool, uid: String? = Auth.auth().currentUser?.uid) {
        Analytics.setAnalyticsCollectionEnabled(enabled)
        let crashlytics = Crashlytics.crashlytics()
        crashlytics.setCrashlyticsCollectionEnabled(enabled)
        if enabled, let uid, !uid.isEmpty {
            crashlytics.setUserID(uid)
        } else {
            crashlytics.setUserID("")
        }
    }

    private func syncCurrentDeviceTokenNonFatal() async {
        await deviceTokenRepository.syncCurrentTokenForCurrentUser()
    }

    private func sanitizeForJSON(_ value: Any) -> Any {
        if let ts = value as? Timestamp {
            return ISO8601DateFormatter().string(from: ts.dateValue())
        }
        if let date = value as? Date {
            return ISO8601DateFormatter().string(from: date)
        }
        if let dict = value as? [String: Any] {
            return dict.mapValues { sanitizeForJSON($0) }
        }
        if let array = value as? [Any] {
            return array.map { sanitizeForJSON($0) }
        }
        return value
    }
}
