import FirebaseFirestore
import Foundation

public struct PrivacySettings: Sendable, Equatable, Codable {
    public var showPhoneNumber: Bool
    public var showEmail: Bool
    public var showLocation: Bool
    public var allowDirectMessages: Bool

    public init(
        showPhoneNumber: Bool = false,
        showEmail: Bool = false,
        showLocation: Bool = true,
        allowDirectMessages: Bool = true
    ) {
        self.showPhoneNumber = showPhoneNumber
        self.showEmail = showEmail
        self.showLocation = showLocation
        self.allowDirectMessages = allowDirectMessages
    }

    public func toFirestoreMap() -> [String: Any] {
        [
            "showPhoneNumber": showPhoneNumber,
            "showEmail": showEmail,
            "showLocation": showLocation,
            "allowDirectMessages": allowDirectMessages
        ]
    }

    public static func from(_ dict: [String: Any]?) -> PrivacySettings {
        guard let dict else { return PrivacySettings() }
        return PrivacySettings(
            showPhoneNumber: dict["showPhoneNumber"] as? Bool ?? false,
            showEmail: dict["showEmail"] as? Bool ?? false,
            showLocation: dict["showLocation"] as? Bool ?? true,
            allowDirectMessages: dict["allowDirectMessages"] as? Bool ?? true
        )
    }
}

public struct UserPreferences: Sendable, Equatable, Codable {
    public var dailyQuoteNotifications: Bool
    public var festivalReminders: Bool
    public var communityUpdates: Bool
    public var language: String
    public var timeZone: String
    public var privacySettings: PrivacySettings

    public init(
        dailyQuoteNotifications: Bool = true,
        festivalReminders: Bool = true,
        communityUpdates: Bool = true,
        language: String = "en",
        timeZone: String = "UTC",
        privacySettings: PrivacySettings = PrivacySettings()
    ) {
        self.dailyQuoteNotifications = dailyQuoteNotifications
        self.festivalReminders = festivalReminders
        self.communityUpdates = communityUpdates
        self.language = language
        self.timeZone = timeZone
        self.privacySettings = privacySettings
    }

    public func toFirestoreMap() -> [String: Any] {
        [
            "dailyQuoteNotifications": dailyQuoteNotifications,
            "festivalReminders": festivalReminders,
            "communityUpdates": communityUpdates,
            "language": language,
            "timeZone": timeZone,
            "privacySettings": privacySettings.toFirestoreMap()
        ]
    }

    public static func from(_ dict: [String: Any]?) -> UserPreferences {
        guard let dict else { return UserPreferences() }
        return UserPreferences(
            dailyQuoteNotifications: dict["dailyQuoteNotifications"] as? Bool ?? true,
            festivalReminders: dict["festivalReminders"] as? Bool ?? true,
            communityUpdates: dict["communityUpdates"] as? Bool ?? true,
            language: dict["language"] as? String ?? "en",
            timeZone: dict["timeZone"] as? String ?? "UTC",
            privacySettings: PrivacySettings.from(dict["privacySettings"] as? [String: Any])
        )
    }
}

public struct UserProfile: Sendable, Equatable {
    public var uid: String
    public var fullName: String
    public var spiritualName: String
    public var phoneNumber: String
    public var email: String
    public var dob: String
    public var location: String
    public var city: String
    public var country: String
    public var profilePictureUrl: String?
    public var coverImageUrl: String?
    public var bio: String
    public var initiationStatus: String
    public var favoriteVerse: String
    public var joinedAt: Date?
    public var isPublic: Bool
    public var preferences: UserPreferences
    public var canCreateCommunity: Bool
    public var managedCommunityIds: [String]

    public init(
        uid: String = "",
        fullName: String = "",
        spiritualName: String = "",
        phoneNumber: String = "",
        email: String = "",
        dob: String = "",
        location: String = "",
        city: String = "",
        country: String = "",
        profilePictureUrl: String? = nil,
        coverImageUrl: String? = nil,
        bio: String = "",
        initiationStatus: String = "",
        favoriteVerse: String = "",
        joinedAt: Date? = nil,
        isPublic: Bool = true,
        preferences: UserPreferences = UserPreferences(),
        canCreateCommunity: Bool = false,
        managedCommunityIds: [String] = []
    ) {
        self.uid = uid
        self.fullName = fullName
        self.spiritualName = spiritualName
        self.phoneNumber = phoneNumber
        self.email = email
        self.dob = dob
        self.location = location
        self.city = city
        self.country = country
        self.profilePictureUrl = profilePictureUrl
        self.coverImageUrl = coverImageUrl
        self.bio = bio
        self.initiationStatus = initiationStatus
        self.favoriteVerse = favoriteVerse
        self.joinedAt = joinedAt
        self.isPublic = isPublic
        self.preferences = preferences
        self.canCreateCommunity = canCreateCommunity
        self.managedCommunityIds = managedCommunityIds
    }

    public func toFirestoreMap() -> [String: Any] {
        var map: [String: Any] = [
            "uid": uid,
            "fullName": fullName,
            "spiritualName": spiritualName,
            "phoneNumber": phoneNumber,
            "email": email,
            "dob": dob,
            "location": location,
            "city": city,
            "country": country,
            "bio": bio,
            "initiationStatus": initiationStatus,
            "favoriteVerse": favoriteVerse,
            "joinedAt": Timestamp(date: joinedAt ?? Date()),
            "isPublic": isPublic,
            "preferences": preferences.toFirestoreMap(),
            "canCreateCommunity": canCreateCommunity,
            "managedCommunityIds": managedCommunityIds
        ]
        if let profilePictureUrl { map["profilePictureUrl"] = profilePictureUrl }
        if let coverImageUrl { map["coverImageUrl"] = coverImageUrl }
        return map
    }

    public static func from(documentId: String, data: [String: Any]) -> UserProfile? {
        let profileDataKeys: Set<String> = [
            "fullName", "spiritualName", "phoneNumber", "email", "dob", "location",
            "city", "country", "profilePictureUrl", "coverImageUrl", "bio",
            "initiationStatus", "favoriteVerse", "joinedAt", "createdAt", "updatedAt",
            "isPublic", "preferences", "canCreateCommunity", "managedCommunityIds",
            "japaSessionCount", "japaRoundCount", "totalJapaRounds"
        ]
        guard data.keys.contains(where: { profileDataKeys.contains($0) }) else {
            return nil
        }

        let resolvedUid = (data["uid"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? documentId
        let joinedDate = (data["joinedAt"] as? Timestamp)?.dateValue()

        return UserProfile(
            uid: resolvedUid,
            fullName: data["fullName"] as? String ?? "",
            spiritualName: data["spiritualName"] as? String ?? "",
            phoneNumber: data["phoneNumber"] as? String ?? "",
            email: data["email"] as? String ?? "",
            dob: data["dob"] as? String ?? "",
            location: data["location"] as? String ?? "",
            city: data["city"] as? String ?? "",
            country: data["country"] as? String ?? "",
            profilePictureUrl: data["profilePictureUrl"] as? String,
            coverImageUrl: data["coverImageUrl"] as? String,
            bio: data["bio"] as? String ?? "",
            initiationStatus: data["initiationStatus"] as? String ?? "",
            favoriteVerse: data["favoriteVerse"] as? String ?? "",
            joinedAt: joinedDate,
            isPublic: data["isPublic"] as? Bool ?? true,
            preferences: UserPreferences.from(data["preferences"] as? [String: Any]),
            canCreateCommunity: data["canCreateCommunity"] as? Bool ?? false,
            managedCommunityIds: data["managedCommunityIds"] as? [String] ?? []
        )
    }
}
