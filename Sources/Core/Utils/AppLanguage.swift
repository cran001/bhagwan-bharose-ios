import Foundation

public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case hindi = "hi"
    case marathi = "mr"
    case tamil = "ta"
    case telugu = "te"

    public var id: String { rawValue }
    public var tag: String { rawValue }

    public var endonym: String {
        switch self {
        case .english: return "English"
        case .hindi: return "हिन्दी"
        case .marathi: return "मराठी"
        case .tamil: return "தமிழ்"
        case .telugu: return "తెలుగు"
        }
    }

    public var englishName: String {
        switch self {
        case .english: return "English"
        case .hindi: return "Hindi"
        case .marathi: return "Marathi"
        case .tamil: return "Tamil"
        case .telugu: return "Telugu"
        }
    }

    public static func fromTag(_ tag: String?) -> AppLanguage? {
        guard let tag, !tag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return allCases.first { $0.tag == tag }
    }

    public static func matchingSystem() -> AppLanguage {
        for preferred in Locale.preferredLanguages {
            let subtag = Locale(identifier: preferred).language.languageCode?.identifier ?? ""
            if let match = allCases.first(where: { $0.tag == subtag }) {
                return match
            }
        }
        return .english
    }
}
