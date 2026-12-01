import Foundation

public enum AppStartDestination: Equatable, Sendable {
    case onboarding
    case auth
    case main
}

public enum StartRouteDecision {
    /// 1:1 parity with Android `StartRouteDecision.kt`:
    /// language selection is page 1 of Onboarding, so `!onboardingCompleted` always leads to `.onboarding`.
    public static func startDestination(
        appLanguageChosen: Bool,
        onboardingCompleted: Bool,
        hasAppSession: Bool
    ) -> AppStartDestination {
        if !onboardingCompleted {
            return .onboarding
        }
        if !hasAppSession {
            return .auth
        }
        return .main
    }
}
