import AuthenticationServices
import FirebaseAuth
import SwiftUI

public struct AuthView: View {
    @Environment(\.vrajaPalette) private var palette
    @State private var viewModel: AuthViewModel
    @State private var showLegalSheet: (title: String, url: String)? = nil

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: AuthViewModel(container: container))
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    // Header
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(palette.primaryContainer.opacity(0.2))
                                .frame(width: 72, height: 72)
                            Image(systemName: "hands.and.sparkles.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(palette.primary)
                        }
                        Text("Bhagwan Bharose")
                            .font(VrajaTypography.headlineMedium)
                            .foregroundStyle(palette.onBackground)
                        Text(viewModel.isSignUpMode ? "Create your spiritual sanctuary" : "Sign in to sync your Japa & Sadhana")
                            .font(VrajaTypography.bodyMedium)
                            .foregroundStyle(palette.onSurfaceVariant)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 16)

                    // Sign in with Apple (Required alongside Google Sign-In on iOS)
                    SignInWithAppleButton(
                        viewModel.isSignUpMode ? .signUp : .signIn,
                        onRequest: { request in
                            viewModel.prepareAppleSignInRequest(request)
                        },
                        onCompletion: { result in
                            Task { await viewModel.handleAppleSignInCompletion(result) }
                        }
                    )
                    .signInWithAppleButtonStyle(palette.isDark ? .white : .black)
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Google Sign-In
                    Button {
                        Task { await viewModel.signInWithGoogle() }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "g.circle.fill")
                                .font(.title3)
                            Text("Continue with Google")
                                .font(VrajaTypography.labelLarge)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(palette.surfaceContainer)
                        .foregroundStyle(palette.onSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(palette.outlineVariant, lineWidth: 1)
                        )
                    }

                    HStack {
                        Rectangle().fill(palette.outlineVariant).frame(height: 1)
                        Text("OR")
                            .font(VrajaTypography.labelSmall)
                            .foregroundStyle(palette.onSurfaceVariant)
                        Rectangle().fill(palette.outlineVariant).frame(height: 1)
                    }

                    // Email & Password Card
                    VrajaCard {
                        VStack(spacing: 14) {
                            TextField("Email address", text: $viewModel.email)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(12)
                                .background(palette.background)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            SecureField("Password (min 6 characters)", text: $viewModel.password)
                                .padding(12)
                                .background(palette.background)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            if viewModel.isSignUpMode {
                                Toggle(isOn: $viewModel.acceptedTermsAndPrivacy) {
                                    Text("I accept the Terms of Service & Privacy Policy")
                                        .font(VrajaTypography.bodySmall)
                                        .foregroundStyle(palette.onSurface)
                                }
                                .tint(palette.primary)
                            }

                            Toggle(isOn: $viewModel.locationConsent) {
                                Text("Enable location for accurate local Panchang sunrise & Parana")
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            .tint(palette.tertiary)

                            Toggle(isOn: $viewModel.analyticsConsent) {
                                Text("Help improve the app with anonymous diagnostics")
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            .tint(palette.tertiary)

                            if let error = viewModel.errorMessage {
                                Text(error)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.error)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            if let status = viewModel.statusMessage {
                                Text(status)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.auspicious)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            Button {
                                Task { await viewModel.submitEmailAuth() }
                            } label: {
                                HStack {
                                    Spacer()
                                    if viewModel.isLoading {
                                        ProgressView().tint(palette.onPrimaryContainer)
                                    } else {
                                        Text(viewModel.isSignUpMode ? "Create Account" : "Sign In with Email")
                                            .fontWeight(.semibold)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 13)
                                .background(palette.primaryContainer)
                                .foregroundStyle(palette.onPrimaryContainer)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .disabled(viewModel.isLoading)

                            HStack {
                                Button(viewModel.isSignUpMode ? "Already have an account? Sign In" : "New user? Create Account") {
                                    viewModel.isSignUpMode.toggle()
                                    viewModel.errorMessage = nil
                                }
                                .font(VrajaTypography.labelMedium)
                                Spacer()
                                if !viewModel.isSignUpMode {
                                    Button("Forgot Password?") {
                                        Task { await viewModel.sendPasswordReset() }
                                    }
                                    .font(VrajaTypography.labelMedium)
                                }
                            }
                        }
                    }

                    // Guest Continue
                    Button {
                        Task { await viewModel.continueAsGuest() }
                    } label: {
                        Text("Continue as Guest (Local Device Storage Only)")
                            .font(VrajaTypography.labelLarge)
                            .foregroundStyle(palette.primary)
                            .padding(.vertical, 8)
                    }

                    // Legal Links
                    HStack(spacing: 16) {
                        Button("Privacy Policy") {
                            showLegalSheet = ("Privacy Policy", "https://bhagwanbharose.app/privacy.html")
                        }
                        Text("•").foregroundStyle(palette.onSurfaceVariant)
                        Button("Terms of Service") {
                            showLegalSheet = ("Terms of Service", "https://bhagwanbharose.app/terms.html")
                        }
                    }
                    .font(VrajaTypography.labelSmall)
                    .foregroundStyle(palette.onSurfaceVariant)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 20)
            }
            .background(palette.background.ignoresSafeArea())
            .sheet(item: Binding(
                get: { showLegalSheet.map { LegalSheetItem(title: $0.title, url: $0.url) } },
                set: { showLegalSheet = $0.map { ($0.title, $0.url) } }
            )) { item in
                NavigationStack {
                    LegalWebView(title: item.title, urlString: item.url)
                }
            }
        }
    }
}

private struct LegalSheetItem: Identifiable {
    let id = UUID()
    let title: String
    let url: String
}

/// Guided Profile Setup sheet/screen after sign-in if profile details are incomplete.
public struct ProfileSetupView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer

    @State private var fullName: String = ""
    @State private var spiritualName: String = ""
    @State private var city: String = ""
    @State private var country: String = ""
    @State private var bio: String = ""
    @State private var isSaving: Bool = false
    @State private var errorMessage: String? = nil

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        Form {
            Section("Identity") {
                TextField("Full Name *", text: $fullName)
                TextField("Spiritual / Initiated Name (optional)", text: $spiritualName)
            }
            Section("Location") {
                TextField("City *", text: $city)
                TextField("Country *", text: $country)
            }
            Section("About Your Practice") {
                TextField("Short bio or favorite verse", text: $bio, axis: .vertical)
                    .lineLimit(3...5)
            }
            if let errorMessage {
                Section {
                    Text(errorMessage).foregroundStyle(palette.error)
                }
            }
        }
        .navigationTitle("Complete Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isSaving ? "Saving..." : "Save") {
                    Task { await saveProfile() }
                }
                .disabled(isSaving)
            }
        }
        .task {
            fullName = container.preferencesStore.onboardingDisplayName
            if let existing = try? await container.profileRepository.getUserProfile() {
                if !existing.fullName.isEmpty { fullName = existing.fullName }
                spiritualName = existing.spiritualName
                city = existing.city
                country = existing.country
                bio = existing.bio
            }
        }
    }

    private func saveProfile() async {
        let name = InputSanitizer.sanitizeDisplayName(fullName)
        let c = InputSanitizer.sanitizeDisplayName(city)
        let co = InputSanitizer.sanitizeDisplayName(country)
        guard !name.isEmpty, !c.isEmpty, !co.isEmpty else {
            errorMessage = "Please fill in your name, city, and country."
            return
        }
        isSaving = true
        errorMessage = nil
        do {
            var profile = (try? await container.profileRepository.getUserProfile()) ?? UserProfile(
                uid: Auth.auth().currentUser?.uid ?? "",
                email: Auth.auth().currentUser?.email ?? ""
            )
            profile.fullName = name
            profile.spiritualName = InputSanitizer.sanitizeDisplayName(spiritualName)
            profile.city = c
            profile.country = co
            profile.location = "\(c), \(co)"
            profile.bio = InputSanitizer.sanitizePostContent(bio)
            try await container.profileRepository.saveUserProfile(profile)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSaving = false
    }
}
