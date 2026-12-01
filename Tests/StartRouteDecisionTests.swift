import XCTest
@testable import BhagwanBharose

final class StartRouteDecisionTests: XCTestCase {
    func testIncompleteOnboardingStartsAtOnboarding() {
        XCTAssertEqual(
            StartRouteDecision.startDestination(
                appLanguageChosen: false,
                onboardingCompleted: false,
                hasAppSession: false
            ),
            .onboarding
        )
    }

    func testCompletedOnboardingWithoutSessionStartsAuth() {
        XCTAssertEqual(
            StartRouteDecision.startDestination(
                appLanguageChosen: true,
                onboardingCompleted: true,
                hasAppSession: false
            ),
            .auth
        )
    }

    func testCompletedOnboardingWithSessionStartsMain() {
        XCTAssertEqual(
            StartRouteDecision.startDestination(
                appLanguageChosen: true,
                onboardingCompleted: true,
                hasAppSession: true
            ),
            .main
        )
    }
}
