import Foundation

public enum InputSanitizer {
    public static let maxPostLength = 2000
    public static let maxCommentLength = 1000
    public static let maxNoteLength = 500
    public static let maxDisplayNameLength = 50
    public static let maxCommunityNameLength = 100
    public static let maxCommunityDescLength = 500

    public static func sanitizePostContent(_ input: String) -> String {
        let noHtml = input.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
        let noXss = noHtml.replacingOccurrences(of: "[<>\"'&]", with: "", options: .regularExpression)
        return String(noXss.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxPostLength))
    }

    public static func sanitizeComment(_ input: String) -> String {
        let noHtml = input.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
        let noXss = noHtml.replacingOccurrences(of: "[<>\"'&]", with: "", options: .regularExpression)
        return String(noXss.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxCommentLength))
    }

    public static func sanitizeDisplayName(_ input: String) -> String {
        let noHtml = input.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
        let safe = noHtml.replacingOccurrences(of: "[^\\p{L}\\p{M}\\p{N}\\s._-]", with: "", options: .regularExpression)
        return String(safe.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxDisplayNameLength))
    }

    public static func sanitizeStickyNote(_ input: String) -> String {
        String(input.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxNoteLength))
    }

    public static func sanitizeCommunityName(_ input: String) -> String {
        let noHtml = input.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
        return String(noHtml.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxCommunityNameLength))
    }

    public static func sanitizeCommunityDescription(_ input: String) -> String {
        let noHtml = input.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
        return String(noHtml.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxCommunityDescLength))
    }

    public static func isValidPhoneNumber(_ phone: String) -> Bool {
        phone.range(of: "^[+]?[0-9]{10,13}$", options: .regularExpression) != nil
    }

    public static func sanitizeCoordinate(_ coord: Double) -> Double {
        Double(Int64(coord * 100.0)) / 100.0
    }

    public static func maskPhoneNumber(_ phone: String) -> String {
        guard phone.count > 4 else { return phone }
        let visible = phone.suffix(4)
        let masked = String(repeating: "•", count: phone.count - 4)
        return "\(masked)\(visible)"
    }
}
