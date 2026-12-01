import AuthenticationServices
import CryptoKit
import FirebaseAuth
import Foundation
import GoogleSignIn
import Observation
import UIKit

@MainActor
@Observable
public final class AuthViewModel {
    public var email: String = ""
    public var password: String = ""
    public var isSignUpMode: Bool = false
    public var acceptedTermsAndPrivacy: Bool = false
    public var locationConsent: Bool = false
    public var analyticsConsent: Bool = false

    public var isLoading: Bool = false
    public var errorMessage: String? = nil
    public var statusMessage: String? = nil

    private var currentAppleNonce: String?
    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
        self.locationConsent = container.preferencesStore.locationConsentEnabled
        self.analyticsConsent = container.preferencesStore.analyticsConsentEnabled
    }

    // MARK: - Email / Password

    public func submitEmailAuth() async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, password.count >= 6 else {
            errorMessage = "Please enter a valid email and a password of at least 6 characters."
            return
        }
        if isSignUpMode && !acceptedTermsAndPrivacy {
            errorMessage = "Please accept the Privacy Policy and Terms of Service to create an account."
            return
        }

        isLoading = true
        errorMessage = nil
        statusMessage = nil

        do {
            if isSignUpMode {
                let consent = buildConsent()
                _ = try await container.authRepository.signUp(
                    email: trimmedEmail,
                    password: password,
                    consent: consent
                )
                persistConsentLocally(consent)
            } else {
                _ = try await container.authRepository.signIn(email: trimmedEmail, password: password)
            }
            await postSignInSync()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    public func sendPasswordReset() async {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty else {
            errorMessage = "Enter your email address first so we can send a reset link."
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            try await container.authRepository.sendPasswordReset(email: trimmedEmail)
            statusMessage = "Password reset link sent to \(trimmedEmail)."
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Sign in with Apple

    public func prepareAppleSignInRequest(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Self.randomNonceString()
        currentAppleNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(nonce)
    }

    public func handleAppleSignInCompletion(_ result: Result<ASAuthorization, Error>) async {
        switch result {
        case .failure(let error):
            let nsError = error as NSError
            if nsError.code != ASAuthorizationError.canceled.rawValue {
                errorMessage = error.localizedDescription
            }
        case .success(let authorization):
            guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let nonce = currentAppleNonce,
                  let idTokenData = appleIDCredential.identityToken,
                  let idTokenString = String(data: idTokenData, encoding: .utf8) else {
                errorMessage = "Unable to retrieve Apple identity token."
                return
            }

            isLoading = true
            errorMessage = nil
            do {
                let credential = OAuthProvider.appleCredential(
                    withIDToken: idTokenString,
                    rawNonce: nonce,
                    fullName: appleIDCredential.fullName
                )
                let authResult = try await container.authRepository.signInWithCredential(credential)
                let consent = buildConsent()
                try? await container.authRepository.saveConsentForCurrentUser(consent)
                persistConsentLocally(consent)

                if let given = appleIDCredential.fullName?.givenName {
                    let family = appleIDCredential.fullName?.familyName ?? ""
                    let combined = "\(given) \(family)".trimmingCharacters(in: .whitespaces)
                    if !combined.isEmpty {
                        container.preferencesStore.onboardingDisplayName = combined
                    }
                }
                _ = authResult
                await postSignInSync()
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    // MARK: - Google Sign-In

    public func signInWithGoogle() async {
        guard let rootVC = Self.topViewController() else {
            errorMessage = "Unable to present Google Sign-In from current window."
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootVC)
            guard let idToken = result.user.idToken?.tokenString else {
                errorMessage = "Missing Google ID token."
                isLoading = false
                return
            }
            let accessToken = result.user.accessToken.tokenString
            let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
            _ = try await container.authRepository.signInWithCredential(credential)

            let consent = buildConsent()
            try? await container.authRepository.saveConsentForCurrentUser(consent)
            persistConsentLocally(consent)
            await postSignInSync()
        } catch let error as NSError {
            if error.code != GIDSignInError.canceled.rawValue {
                errorMessage = error.localizedDescription
            }
        }
        isLoading = false
    }

    // MARK: - Guest Mode

    public func continueAsGuest() async {
        isLoading = true
        errorMessage = nil
        container.preferencesStore.guestModeEnabled = true
        let consent = buildConsent()
        persistConsentLocally(consent)
        container.authRepository.applyAnalyticsConsent(false, uid: nil)
        await container.databaseSeeder.seedIfNeeded()
        isLoading = false
    }

    // MARK: - Helpers

    private func buildConsent() -> UserConsent {
        let locale = container.preferencesStore.appLanguage == "hi"
            ? ConsentConstants.localeHi
            : ConsentConstants.localeEn
        return UserConsent(
            consentVersion: ConsentConstants.currentConsentVersion,
            locationConsent: locationConsent,
            analyticsConsent: analyticsConsent,
            consentLocale: locale
        )
    }

    private func persistConsentLocally(_ consent: UserConsent) {
        container.preferencesStore.locationConsentEnabled = consent.locationConsent
        container.preferencesStore.analyticsConsentEnabled = consent.analyticsConsent
    }

    private func postSignInSync() async {
        container.preferencesStore.guestModeEnabled = false
        _ = await container.japaCloudSyncRepository.pullAndMerge()
        await container.calendarSyncRepository.syncCalendarData(forceRefresh: false)
    }

    private static func topViewController() -> UIViewController? {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: \.isKeyWindow)?.rootViewController ?? scene.windows.first?.rootViewController
        else { return nil }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }

    private static func randomNonceString(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length
        while remaining > 0 {
            var randomBytes = [UInt8](repeating: 0, count: 16)
            let status = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)
            if status != errSecSuccess {
                fatalError("Unable to generate random nonce bytes.")
            }
            for byte in randomBytes {
                if remaining == 0 { break }
                if Int(byte) < charset.count {
                    result.append(charset[Int(byte)])
                    remaining -= 1
                }
            }
        }
        return result
    }

    private static func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.map { String(format: "%02x", $0) }.joined()
    }
}
