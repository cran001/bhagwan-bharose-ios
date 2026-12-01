import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import Foundation

public final class ProfileRepository: @unchecked Sendable {
    private let preferencesStore: UserPreferencesStore

    public init(preferencesStore: UserPreferencesStore) {
        self.preferencesStore = preferencesStore
    }

    private func usersCollection() -> CollectionReference {
        Firestore.firestore().collection("users")
    }

    public func getUserProfile() async throws -> UserProfile? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        let snapshot = try await usersCollection().document(uid).getDocument()
        guard let data = snapshot.data() else { return nil }
        return UserProfile.from(documentId: snapshot.documentID, data: data)
    }

    public func saveUserProfile(_ profile: UserProfile) async throws {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        let resolvedProfile = await withChosenLanguage(profile)
        try await usersCollection()
            .document(uid)
            .setData(resolvedProfile.toFirestoreMap(), merge: true)
    }

    private func withChosenLanguage(_ profile: UserProfile) async -> UserProfile {
        let tag = await MainActor.run { preferencesStore.appLanguage }
        guard !tag.isEmpty else { return profile }
        var copy = profile
        copy.preferences.language = tag
        return copy
    }

    public func getProfileById(_ userId: String) async -> UserProfile? {
        do {
            let snapshot = try await usersCollection().document(userId).getDocument()
            guard let data = snapshot.data() else { return nil }
            return UserProfile.from(documentId: snapshot.documentID, data: data)
        } catch {
            return nil
        }
    }

    public func updateProfilePicture(userId: String, imageData: Data) async throws -> String {
        let ref = Storage.storage().reference().child("profile_pictures/\(userId).jpg")
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        _ = try await ref.putDataAsync(imageData, metadata: metadata)
        let url = try await ref.downloadURL().absoluteString
        try await usersCollection().document(userId).updateData(["profilePictureUrl": url])
        return url
    }

    public func updateCoverImage(userId: String, imageData: Data) async throws -> String {
        let ref = Storage.storage().reference().child("cover_images/\(userId).jpg")
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        _ = try await ref.putDataAsync(imageData, metadata: metadata)
        let url = try await ref.downloadURL().absoluteString
        try await usersCollection().document(userId).updateData(["coverImageUrl": url])
        return url
    }

    public func updateUserPreferences(userId: String, preferences: UserPreferences) async {
        try? await usersCollection().document(userId)
            .updateData(["preferences": preferences.toFirestoreMap()])
    }

    public func isProfileComplete(userId: String) async -> Bool {
        guard let profile = await getProfileById(userId) else { return false }
        return !profile.fullName.trimmingCharacters(in: .whitespaces).isEmpty
            && !profile.city.trimmingCharacters(in: .whitespaces).isEmpty
            && !profile.country.trimmingCharacters(in: .whitespaces).isEmpty
    }
}
