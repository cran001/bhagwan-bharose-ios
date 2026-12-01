import FirebaseAuth
import Foundation
import Observation

@MainActor
@Observable
public final class ProfileViewModel {
    public var profile: UserProfile = UserProfile()
    public var stats: SadhanaStats = SadhanaStats()
    public var isGuest: Bool = true
    public var isLoading: Bool = true
    public var isSaving: Bool = false
    public var statusMessage: String? = nil

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public func load() async {
        isLoading = true
        let uid = Auth.auth().currentUser?.uid
        isGuest = (uid == nil) || container.preferencesStore.guestModeEnabled

        async let statsTask = container.sadhanaStatsUseCase.computeStats()
        if !isGuest, let loaded = try? await container.profileRepository.getUserProfile() {
            profile = loaded
        } else {
            profile = UserProfile(
                uid: uid ?? "guest",
                fullName: container.preferencesStore.onboardingDisplayName.isEmpty
                    ? "Guest Seeker"
                    : container.preferencesStore.onboardingDisplayName,
                city: container.preferencesStore.calendarLocationTitle ?? ""
            )
        }
        stats = await statsTask
        isLoading = false
    }

    public func saveProfileEdits() async {
        guard !isGuest else {
            container.preferencesStore.onboardingDisplayName = InputSanitizer.sanitizeDisplayName(profile.fullName)
            statusMessage = "Updated local guest name."
            return
        }
        isSaving = true
        profile.fullName = InputSanitizer.sanitizeDisplayName(profile.fullName)
        profile.spiritualName = InputSanitizer.sanitizeDisplayName(profile.spiritualName)
        profile.bio = InputSanitizer.sanitizePostContent(profile.bio)
        do {
            try await container.profileRepository.saveUserProfile(profile)
            statusMessage = "Profile saved to your sanctuary."
        } catch {
            statusMessage = error.localizedDescription
        }
        isSaving = false
    }

    public func uploadProfilePhoto(_ data: Data) async {
        guard let uid = Auth.auth().currentUser?.uid, !isGuest else { return }
        if let url = try? await container.profileRepository.updateProfilePicture(userId: uid, imageData: data) {
            profile.profilePictureUrl = url
            statusMessage = "Profile photo updated."
        }
    }
}
