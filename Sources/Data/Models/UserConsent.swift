import FirebaseFirestore
import Foundation

public enum ConsentConstants {
    public static let currentConsentVersion = "1.0"
    public static let localeEn = "en"
    public static let localeHi = "hi"
}

public struct UserConsent: Sendable, Equatable {
    public let consentVersion: String
    public let locationConsent: Bool
    public let analyticsConsent: Bool
    public let consentLocale: String

    public init(
        consentVersion: String = ConsentConstants.currentConsentVersion,
        locationConsent: Bool = false,
        analyticsConsent: Bool = false,
        consentLocale: String = ConsentConstants.localeEn
    ) {
        self.consentVersion = consentVersion
        self.locationConsent = locationConsent
        self.analyticsConsent = analyticsConsent
        self.consentLocale = consentLocale
    }

    public func toUserDocument() -> [String: Any] {
        [
            "consentVersion": consentVersion,
            "consentTimestamp": FieldValue.serverTimestamp(),
            "termsAcceptedAt": FieldValue.serverTimestamp(),
            "privacyAcceptedAt": FieldValue.serverTimestamp(),
            "locationConsent": locationConsent,
            "analyticsConsent": analyticsConsent,
            "consentLocale": consentLocale
        ]
    }
}

public struct ConsentLog: Sendable {
    public static let typeLocationWithdrawn = "location_withdrawn"
    public static let typeAnalyticsWithdrawn = "analytics_withdrawn"
    public static let typePrimaryWithdrawalRequested = "primary_withdrawal_requested"

    public let type: String

    public init(type: String) {
        self.type = type
    }

    public func toFirestoreMap() -> [String: Any] {
        [
            "timestamp": FieldValue.serverTimestamp(),
            "type": type
        ]
    }
}
