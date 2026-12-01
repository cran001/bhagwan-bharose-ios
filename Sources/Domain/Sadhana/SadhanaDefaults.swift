import Foundation

public enum SadhanaDefaults {
    public static let retiredTitles: Set<String> = [
        "Prasadam only — no onion/garlic",
        "Offer something to the deity"
    ]

    public static func tasks() -> [SadhanaTaskData] {
        [
            SadhanaTaskData(
                title: "Chant Japa",
                category: "Japa",
                iconEmoji: "📿",
                targetValue: 16,
                unit: "rounds",
                isDefault: true,
                sortOrder: 1,
                completionType: SadhanaCompletionType.measuredJapa
            ),
            SadhanaTaskData(
                title: "Read Bhagavad Gita",
                category: "Reading",
                iconEmoji: "📖",
                targetValue: 10,
                unit: "minutes",
                isDefault: true,
                sortOrder: 2,
                completionType: SadhanaCompletionType.measuredReading
            ),
            SadhanaTaskData(
                title: "Morning Prayers / Mangal Arati",
                category: "Service",
                iconEmoji: "🌅",
                targetValue: 1,
                unit: "time",
                isDefault: true,
                sortOrder: 3,
                completionType: SadhanaCompletionType.toggle
            ),
            SadhanaTaskData(
                title: "Evening Prayers",
                category: "Service",
                iconEmoji: "🙏",
                targetValue: 1,
                unit: "time",
                isDefault: true,
                sortOrder: 4,
                completionType: SadhanaCompletionType.toggle
            )
        ]
    }
}
